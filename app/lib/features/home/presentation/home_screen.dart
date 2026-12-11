import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/refresh.dart';
import '../../../app/router/routes.dart';
import '../../../app/router/search_action.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/cover_palette.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goals_screen.dart';
import '../../insights/domain/stats_engine.dart';
import '../../insights/presentation/insights_providers.dart';
import '../../library/domain/library_models.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_screen.dart' show cardData, shelfCoverIsSquare;
import '../../library/presentation/library_sheets.dart';
import '../../library/presentation/progress_format.dart' show editionProgressData;
import '../../notes/domain/note.dart';
import '../../reading/presentation/session_flow.dart';
import '../../series_progress/domain/series_progress.dart';
import '../../series_progress/presentation/series_progress_section.dart';
import '../domain/recommendation.dart';
import 'continue_series_section.dart';
import 'home_book_card.dart';
import 'recommendation_section.dart';

/// Home: what you're reading now, the next book in each series,
/// recommendations, series progress, goals, this week and your latest note. Every section comes from the reader's own data and is left out
/// when there is nothing to show.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The date may have changed while the app was away: today's goal, the
    // greeting and the week card all follow it.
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
    final user = ref.watch(authStateProvider).value;
    final now = ref.watch(clockProvider).now();
    final name = user?.firstName;
    final greeting = name == null
        ? l10n.greetingNoName
        : now.hour < 12
        ? l10n.greetingMorning(name)
        : now.hour < 18
        ? l10n.greetingAfternoon(name)
        : l10n.greetingEvening(name);
    final shelfAsync = watchShelf(ref);
    // Until the library has loaded, skeletons stand in for the sections.
    final shelfLoading = !shelfAsync.hasValue;
    final shelf = shelfAsync.value ?? const <ShelfItem>[];
    final reading = continueReading(shelf);
    final featured = reading.firstOrNull;
    // Lengths an admin corrected reach the books in progress.
    for (final item in reading) {
      ref.watch(editionLengthRefreshProvider(item.entry.workId));
    }
    final featuredUserEditions = featured == null
        ? const <UserEdition>[]
        : ref.watch(userEditionsProvider(featured.entry.workId)).value ?? const <UserEdition>[];
    final featuredEditions = featured == null
        ? const <EditionProgressData>[]
        : editionProgressData(l10n, featured.editions, featuredUserEditions);
    // An audiobook's cover art is square.
    final featuredSquare =
        featured != null && shelfCoverIsSquare(featured.entry, featuredUserEditions);
    final stats = watchStats(ref);
    final today = stats?.dayOf(now);
    final allGoals = ref.watch(goalsProvider).value ?? const <Goal>[];
    // Goals wait on the stats for their numbers: hold their place meanwhile.
    final goalsLoading = stats == null && allGoals.isNotEmpty;
    final goals = [
      for (final g in allGoals)
        if (today != null && !g.isEnded(today) && !g.isUpcoming(today)) g,
    ]..sort(dailyFirst);
    // A swipeable row, like the suggestions above it.
    final shownGoals = goals.take(5).toList();
    final sync = ref.watch(syncStatusProvider).value;
    final note = ref.watch(allNotesProvider).value?.firstOrNull;
    final hasActivity = stats != null && !stats.totals().isEmpty;

    void openBook(String workId) => context.push(AppRoutes.book('id:$workId'));

    final series = watchSeriesOverview(ref);
    // Books not out yet aren't offered as the next read.
    final nextInSeries = continueYourSeries(series.inProgress, year: now.year, limit: 5);
    // From the reader's own Want to Read books, never one already shown above.
    // A few picks, in an order that changes each day.
    final recommendations = recommendFromLibrary(
      [for (final i in shelf) i.entry],
      year: now.year,
      exclude: {for (final (_, b) in nextInSeries) b.workId},
      day: dayNumber(now),
    );
    final sections = <Widget>[
      if (reading.isNotEmpty) ...[
        ChapterSectionHeader(title: l10n.homeContinueReading),
        // The featured book wears its cover's colours.
        CoverThemed(
          key: const Key('featured-cover-theme'),
          coverUrl: reading.first.entry.book.coverUrl,
          tinted: true,
          child: ContinueReadingCard(
            // The overall bar is the furthest edition; each edition read
            // gets its own row beneath it once there's more than one.
            data: cardData(
              l10n,
              reading.first,
              percentOnly: featuredEditions.length > 1,
              squareCover: featuredSquare,
            ),
            editions: featuredEditions.length > 1 ? featuredEditions : const [],
            editionsTitle: l10n.homeEditions,
            resumeLabel: l10n.homeRead,
            secondaryLabel: l10n.homeUpdate,
            onSecondary: () => showProgressSheet(context, ref, reading.first.entry.workId),
            onTap: () => openBook(reading.first.entry.workId),
            onResume: () => startReadingSession(context, ref, reading.first.entry.workId),
            blurredBackdrop: true,
          ),
        ),
      ],
      if (reading.length > 1) ...[
        ChapterSectionHeader(title: l10n.homeAlsoReading),
        // Sideways and built on demand: there can be hundreds.
        SizedBox(
          height: bookRowHeight(context),
          child: ListView.separated(
            key: const Key('also-reading'),
            scrollDirection: Axis.horizontal,
            itemCount: reading.length - 1,
            separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.lg),
            itemBuilder: (context, i) {
              final item = reading[i + 1];
              return BookGridCard(
                data: cardData(l10n, item),
                onTap: () => openBook(item.entry.workId),
              );
            },
          ),
        ),
      ],
      // What to read next, straight after what's being read.
      if (shelfLoading) ...[
        const SkeletonPulse(
          key: Key('home-loading'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonSectionHeader(),
              SizedBox(height: ChapterSpacing.md),
              SkeletonContinueReadingCard(),
            ],
          ),
        ),
        const SkeletonPulse(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonSectionHeader(width: 140),
              SizedBox(height: ChapterSpacing.md),
              SkeletonGridRow(),
            ],
          ),
        ),
      ],
      // Series come from the catalog: hold their place while they load.
      if (series.loading)
        const SkeletonPulse(
          key: Key('continue-your-series-loading'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonSectionHeader(),
              SkeletonCardRowOf(card: SkeletonHomeBookCard()),
            ],
          ),
        )
      else if (nextInSeries.isNotEmpty)
        ContinueSeriesSection(next: nextInSeries),
      if (recommendations.isNotEmpty) RecommendationSection(recommendations: recommendations),
      if (series.loading)
        const SeriesProgressSectionSkeleton(key: Key('series-progress-loading'))
      else if (!series.isEmpty)
        SeriesProgressSection(overview: series),
      // Goals sit at the bottom, just above the week's stats.
      if (goalsLoading && !shelfLoading)
        SkeletonPulse(
          key: const Key('home-goals-loading'),
          child: SkeletonCardRowOf(
            count: allGoals.length.clamp(1, 2),
            card: const GoalCardSkeleton(compact: true),
          ),
        )
      else if (shownGoals.isNotEmpty && stats != null)
        HomeCardRow(
          key: const Key('home-goals'),
          cards: [
            for (final g in shownGoals)
              GoalCard(
                key: ValueKey('home-goal-${g.id}'),
                goal: g,
                progress: stats.goalProgress(g, today: today),
                compact: true,
              ),
          ],
        ),
      if (hasActivity) _WeekCard(stats: stats, now: now),
      if (note != null) ...[
        ChapterSectionHeader(
          title: l10n.homeRecentNote,
          actionLabel: l10n.homeViewAll,
          onAction: () => context.push(AppRoutes.notes),
        ),
        _RecentNote(note: note, shelf: shelf, onTap: () => openBook(note.workId)),
      ],
    ];

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          // Pulling down sends waiting changes and fetches everything shown again.
          // The spinner stays until the books' details and lengths have
          // loaded again. Series (one fetch each, a minute for many) keep
          // showing what they had and update in place when they arrive.
          onRefresh: () => refreshEverything(
            ref,
            reload: () => Future.wait([
              ref.read(shelfDetailsProvider.future),
              for (final item in reading)
                ref.read(editionLengthRefreshProvider(item.entry.workId).future),
            ]),
          ),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),

            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  ChapterSpacing.gutter,
                  ChapterSpacing.xl,
                  ChapterSpacing.gutter,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(greeting, style: context.textTheme.displayMedium),
                            ),
                          ),
                          const SearchAction(),
                        ],
                      ),
                      if (sync != null) ...[
                        const SizedBox(height: ChapterSpacing.xs),
                        SyncBadge(status: sync),
                      ],
                      const SizedBox(height: ChapterSpacing.xl),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
                sliver: SliverList.separated(
                  itemCount: sections.length,
                  separatorBuilder: (_, _) => const SizedBox(height: ChapterSpacing.md),
                  itemBuilder: (_, i) => sections[i],
                ),
              ),
              if (reading.isEmpty && !shelfLoading)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.auto_stories_outlined,
                    title: l10n.homeEmptyTitle,
                    body: l10n.homeEmptyBody,
                    actionLabel: l10n.navSearch,
                    onAction: () => context.push(AppRoutes.search),
                    extraActions: [
                      ChapterButton(
                        label: l10n.scanTitle,
                        variant: ChapterButtonVariant.secondary,
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        onPressed: () => context.push(AppRoutes.scan),
                      ),
                      ChapterButton(
                        label: l10n.homeImportLibrary,
                        variant: ChapterButtonVariant.text,
                        onPressed: () => context.push(AppRoutes.integrations),
                      ),
                    ],
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: ChapterSpacing.xxxl)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pages read this week, Monday first, with the current streak. Pages count
/// with or without a timed session; minutes only exist with one.
class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.stats, required this.now});

  final StatsEngine stats;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.chapterColors;
    final locale = Localizations.localeOf(context).toString();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - DateTime.monday));
    final days = [
      for (var i = 0; i < DateTime.daysPerWeek; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
    final pages = [for (final d in days) stats.day(stats.dayOf(d)).pages];
    final most = pages.fold(0, (a, b) => a > b ? a : b);
    final total = pages.fold(0, (a, b) => a + b);
    final streak = stats.streaks(stats.dayOf(now)).current;
    final letter = DateFormat('EEEEE', locale);
    const barArea = 72.0;

    return ChapterCard(
      key: const Key('week-card'),
      onTap: () => context.push(AppRoutes.insights),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.homeThisWeek, style: context.textTheme.headlineSmall)),
              if (streak > 0)
                ChapterPill(
                  label: l10n.homeStreak(streak),
                  icon: Icons.local_fire_department_outlined,
                  tone: ChapterPillTone.highlight,
                ),
            ],
          ),
          Text(
            l10n.homeWeekPages(total),
            style: context.textTheme.bodySmall?.copyWith(color: colors.inkMuted),
          ),
          const SizedBox(height: ChapterSpacing.lg),
          // The numbers above say it all for screen readers.
          ExcludeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.xs),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: most == 0 || pages[i] == 0
                                ? ChapterSpacing.xs
                                : ChapterSpacing.xs +
                                      (barArea - ChapterSpacing.xs) * pages[i] / most,
                            decoration: BoxDecoration(
                              color: days[i] == today
                                  ? colors.highlight
                                  : pages[i] == 0
                                  ? colors.surfaceMuted
                                  : colors.accent,
                              borderRadius: BorderRadius.circular(ChapterRadius.cover),
                            ),
                          ),
                          const SizedBox(height: ChapterSpacing.xs),
                          Text(letter.format(days[i]), style: context.textTheme.labelSmall),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: ChapterSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ChapterButton(
              key: const Key('see-stats'),
              label: l10n.homeSeeStats,
              variant: ChapterButtonVariant.text,
              icon: const Icon(Icons.insights_rounded),
              onPressed: () => context.push(AppRoutes.insights),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentNote extends StatelessWidget {
  const _RecentNote({required this.note, required this.shelf, required this.onTap});

  final Note note;
  final List<ShelfItem> shelf;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = shelf.where((i) => i.entry.workId == note.workId).firstOrNull?.entry.book.title;
    final source = [?title, if (note.page != null) l10n.homeNotePage(note.page!)].join(' · ');
    return ChapterCard(
      onTap: onTap,
      child: ChapterQuote(text: note.text, source: source.isEmpty ? null : source),
    );
  }
}
