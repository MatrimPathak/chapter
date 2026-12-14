import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/refresh.dart';
import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../insights/domain/stats_engine.dart';
import '../../insights/presentation/insights_providers.dart';
import '../domain/goal.dart';

String goalValueText(AppLocalizations l10n, Goal goal, GoalProgress p) =>
    switch ((goal.period == GoalPeriod.daily, goal.metric)) {
      (true, GoalMetric.pages) => l10n.goalPagesToday(p.value, p.target),
      (true, GoalMetric.minutes) => l10n.goalMinutesToday(p.value, p.target),
      (_, GoalMetric.books) => l10n.goalBooksOf(p.value, p.target),
      (_, GoalMetric.pages) => l10n.goalPagesOf(p.value, p.target),
      (_, GoalMetric.minutes) => l10n.goalMinutesOf(p.value, p.target),
    };

String goalPeriodText(BuildContext context, Goal goal, {GoalProgress? progress}) =>
    goalPeriodTextIn(
      AppLocalizations.of(context),
      Localizations.localeOf(context).toString(),
      goal,
      progress: progress,
    );

/// [goalPeriodText] in [l10n] and [locale], for the home screen widgets.
String goalPeriodTextIn(AppLocalizations l10n, String locale, Goal goal, {GoalProgress? progress}) {
  final start = DateTime.parse(goal.start);
  final streak = progress?.streak ?? 0;
  return switch (goal.period) {
    GoalPeriod.daily =>
      streak > 0 ? '${l10n.goalEveryDay} · ${l10n.goalStreak(streak)}' : l10n.goalEveryDay,
    GoalPeriod.year => '${start.year}',
    GoalPeriod.month => DateFormat.yMMMM(locale).format(start),
    GoalPeriod.custom =>
      '${DateFormat.yMMMd(locale).format(start)} – '
          '${DateFormat.yMMMd(locale).format(DateTime.parse(goal.end))}',
  };
}

/// Daily goals first: they're the ones that change every day.
int dailyFirst(Goal a, Goal b) =>
    (a.period == GoalPeriod.daily ? 0 : 1).compareTo(b.period == GoalPeriod.daily ? 0 : 1);

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The date may have changed while the app was in the background.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final goals = ref.watch(goalsProvider).value;
    final stats = watchStats(ref);
    final loaded = goals != null && stats != null;
    final today = stats?.dayOf(ref.watch(clockProvider).now()) ?? '';
    final current = loaded
        ? (goals.where((g) => !g.isEnded(today)).toList()..sort(dailyFirst))
        : const <Goal>[];
    final history = loaded ? goals.where((g) => g.isEnded(today)).toList() : const <Goal>[];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-goal'),
        icon: const Icon(Icons.add),
        label: Text(l10n.goalAdd),
        onPressed: () => unawaited(_showGoalSheet(context, ref)),
      ),
      body: RefreshEverything(
        child: !loaded
            ? SkeletonScreen(
                label: l10n.loading,
                padding: const EdgeInsets.fromLTRB(
                  ChapterSpacing.gutter,
                  ChapterSpacing.sm,
                  ChapterSpacing.gutter,
                  0,
                ),
                children: const [GoalCardSkeleton(), GoalCardSkeleton(), GoalCardSkeleton()],
              )
            : goals.isEmpty
            ? EmptyState(
                icon: Icons.flag_outlined,
                title: l10n.goalsEmptyTitle,
                body: l10n.goalsEmptyBody,
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  ChapterSpacing.gutter,
                  ChapterSpacing.sm,
                  ChapterSpacing.gutter,
                  96,
                ),
                children: [
                  for (final g in current)
                    GoalCard(
                      goal: g,
                      progress: stats.goalProgress(g, today: today),
                    ),
                  if (history.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(
                        top: ChapterSpacing.xl,
                        bottom: ChapterSpacing.sm,
                      ),
                      child: ChapterSectionHeader(title: l10n.goalsHistory),
                    ),
                    for (final g in history) GoalCard(goal: g, progress: stats.goalProgress(g)),
                  ],
                ],
              ),
      ),
    );
  }
}

/// A goal and where it stands: numbers only, no judgement.
class GoalCard extends ConsumerWidget {
  const GoalCard({required this.goal, required this.progress, this.compact = false, super.key});

  final Goal goal;
  final GoalProgress progress;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = goalValueText(l10n, goal, progress);
    final period = goalPeriodText(context, goal, progress: progress);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: context.textTheme.headlineSmall),
        Text(period, style: context.textTheme.bodySmall),
      ],
    );
    final card = ChapterCard(
      onTap: compact
          ? () => context.push(AppRoutes.goals)
          : () => unawaited(_showGoalSheet(context, ref, goal: goal)),
      child: compact
          ? Row(
              children: [
                ChapterProgressRing(
                  fraction: progress.fraction,
                  size: 56,
                  semanticLabel: '$value, $period',
                  center: Text(
                    '${(progress.fraction * 100).round()}%',
                    style: context.textTheme.labelMedium,
                  ),
                ),
                const SizedBox(width: ChapterSpacing.lg),
                Expanded(child: details),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                details,
                const SizedBox(height: ChapterSpacing.sm),
                ChapterProgressBar(fraction: progress.fraction, semanticLabel: '$value, $period'),
              ],
            ),
    );
    return compact
        ? card
        : Padding(
            padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
            child: card,
          );
  }
}

/// A [GoalCard] while it loads.
class GoalCardSkeleton extends StatelessWidget {
  const GoalCardSkeleton({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonText(style: context.textTheme.headlineSmall, widthFactor: 0.6),
        SkeletonText(style: context.textTheme.bodySmall, widthFactor: 0.4),
      ],
    );
    final card = ChapterCard(
      child: compact
          ? Row(
              children: [
                const LoadingSkeleton(width: 56, height: 56, radius: 28),
                const SizedBox(width: ChapterSpacing.lg),
                Expanded(child: details),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                details,
                const SizedBox(height: ChapterSpacing.sm),
                const LoadingSkeleton(height: 6, radius: ChapterRadius.pill),
              ],
            ),
    );
    return compact
        ? card
        : Padding(
            padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
            child: card,
          );
  }
}

Future<void> _showGoalSheet(BuildContext context, WidgetRef ref, {Goal? goal}) {
  final l10n = AppLocalizations.of(context);
  return showChapterSheet<void>(
    context: context,
    title: goal == null ? l10n.goalAdd : l10n.goalEdit,
    builder: (_) => _GoalForm(goal: goal),
  );
}

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({this.goal});

  final Goal? goal;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  late GoalMetric _metric = widget.goal?.metric ?? GoalMetric.books;
  late GoalPeriod _period = widget.goal?.period ?? GoalPeriod.year;
  late final _target = TextEditingController(text: widget.goal?.target.toString() ?? '');
  DateTimeRange? _custom;
  String? _error;

  bool get _editing => widget.goal != null;

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  (String, String)? _range() {
    final now = ref.read(clockProvider).now();
    String date(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
    return switch (_period) {
      GoalPeriod.daily => (date(now), Goal.dailyEnd),
      GoalPeriod.year => Goal.yearRange(now.year),
      GoalPeriod.month => Goal.monthRange(now.year, now.month),
      GoalPeriod.custom => _custom == null ? null : (date(_custom!.start), date(_custom!.end)),
    };
  }

  Future<void> _pickRange() async {
    final now = ref.read(clockProvider).now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _custom,
    );
    if (picked != null && mounted) setState(() => _custom = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final target = int.tryParse(_target.text.trim());
    if (target == null || target <= 0 || target > 1000000) {
      setState(() => _error = l10n.goalInvalidTarget);
      return;
    }
    final repo = ref.read(goalRepositoryProvider);
    final goal = widget.goal;
    if (goal != null) {
      await repo.update(goal, target: target);
    } else {
      final range = _range();
      if (range == null) {
        setState(() => _error = l10n.goalPickDates);
        return;
      }
      await repo.create(
        metric: _metric,
        period: _period,
        start: range.$1,
        end: range.$2,
        target: target,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(goalRepositoryProvider);
    final navigator = Navigator.of(context);
    final ok = await showChapterConfirmDialog(
      context: context,
      title: l10n.goalDeleteTitle,
      body: l10n.goalDeleteBody,
      confirmLabel: l10n.goalDelete,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!ok) return;
    await repo.delete(widget.goal!.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_editing) ...[
          Text(l10n.goalWhat, style: context.textTheme.titleSmall),
          const SizedBox(height: ChapterSpacing.sm),
          Wrap(
            spacing: ChapterSpacing.sm,
            children: [
              for (final m in GoalMetric.values)
                if (_period != GoalPeriod.daily || m != GoalMetric.books)
                  ChoiceChip(
                    label: Text(switch (m) {
                      GoalMetric.books => l10n.insightsBooks,
                      GoalMetric.pages => l10n.insightsPages,
                      GoalMetric.minutes => l10n.goalMinutes,
                    }),
                    selected: _metric == m,
                    onSelected: (_) => setState(() => _metric = m),
                  ),
            ],
          ),
          const SizedBox(height: ChapterSpacing.lg),
          Text(l10n.goalWhen, style: context.textTheme.titleSmall),
          const SizedBox(height: ChapterSpacing.sm),
          Wrap(
            spacing: ChapterSpacing.sm,
            children: [
              for (final p in GoalPeriod.values)
                ChoiceChip(
                  key: ValueKey('goal-period-${p.name}'),
                  label: Text(switch (p) {
                    GoalPeriod.daily => l10n.goalEveryDay,
                    GoalPeriod.year => l10n.goalThisYear,
                    GoalPeriod.month => l10n.goalThisMonth,
                    GoalPeriod.custom => l10n.readCustom,
                  }),
                  selected: _period == p,
                  onSelected: (_) {
                    setState(() {
                      _period = p;
                      // A book a day isn't a goal anyone sets: count pages instead.
                      if (p == GoalPeriod.daily && _metric == GoalMetric.books) {
                        _metric = GoalMetric.pages;
                      }
                    });
                    if (p == GoalPeriod.custom) unawaited(_pickRange());
                  },
                ),
            ],
          ),
          if (_period == GoalPeriod.custom && _custom != null) ...[
            const SizedBox(height: ChapterSpacing.sm),
            Text(
              '${DateFormat.yMMMd(locale).format(_custom!.start)} – '
              '${DateFormat.yMMMd(locale).format(_custom!.end)}',
              style: context.textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: ChapterSpacing.lg),
        ],
        TextField(
          key: const Key('goal-target'),
          controller: _target,
          autofocus: _editing,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.goalTarget, errorText: _error),
        ),
        const SizedBox(height: ChapterSpacing.lg),
        ChapterButton(
          key: const Key('goal-save'),
          label: l10n.progressSave,
          expand: true,
          onPressed: _save,
        ),
        if (_editing) ...[
          const SizedBox(height: ChapterSpacing.sm),
          ChapterButton(
            label: l10n.goalDelete,
            expand: true,
            variant: ChapterButtonVariant.text,
            onPressed: _delete,
          ),
        ],
      ],
    );
  }
}
