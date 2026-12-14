import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/refresh.dart';
import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_screen.dart' show seriesNumberLabel;
import '../domain/series_progress.dart';

/// The catalog series for a set of ids, and the ids that couldn't be loaded.
@immutable
class SeriesFetch {
  const SeriesFetch({this.series = const {}, this.failed = const {}, this.done = true});

  final Map<String, CatalogSeries> series;

  /// Busy, offline or failing: worth another try. A series the catalog
  /// doesn't know isn't listed here.
  final Set<String> failed;

  /// Every series has been asked for; until then [series] mixes fresh copies
  /// with the ones shown before.
  final bool done;
}

/// Pauses before each retry of the series that failed. Tests override it.
final seriesRetryDelaysProvider = Provider<List<Duration>>(
  (_) => const [Duration(seconds: 3), Duration(seconds: 10)],
);

/// The last copy of each series fetched, for the app's life, so a refresh
/// keeps showing a series until its new copy arrives.
final _lastSeriesProvider = Provider<Map<String, CatalogSeries>>((_) => {});

/// The catalog series for a set of ids (newline-joined, so the fetch reruns
/// only when the set changes). Fetched one at a time: Hardcover allows only
/// a few lookups a second, and most are cached after the first. Each series
/// shows as soon as it arrives; the copy shown before stays until then. A
/// series that fails is retried after each of [seriesRetryDelaysProvider]'s
/// pauses; one with no earlier copy is then reported in [SeriesFetch.failed]
/// rather than silently left out.
final seriesCatalogProvider = StreamProvider.autoDispose.family<SeriesFetch, String>((
  ref,
  key,
) async* {
  if (key.isEmpty) {
    yield const SeriesFetch();
    return;
  }
  final repo = ref.watch(catalogRepositoryProvider);
  final delays = ref.watch(seriesRetryDelaysProvider);
  final last = ref.read(_lastSeriesProvider);
  final ids = key.split('\n');
  final out = <String, CatalogSeries>{for (final id in ids) id: ?last[id]};
  if (out.isNotEmpty) yield SeriesFetch(series: {...out}, done: false);
  var pending = ids;
  for (var attempt = 0; ; attempt++) {
    final failed = <String>[];
    for (final id in pending) {
      final result = await repo.getSeries(id);
      switch (result) {
        case Ok(:final value):
          out[id] = last[id] = value;
          yield SeriesFetch(series: {...out}, done: false);
        case Err(:final failure) when failure is NotFoundFailure:
          out.remove(id);
          last.remove(id);
        case Err():
          failed.add(id);
      }
    }
    if (failed.isEmpty || attempt >= delays.length) {
      // A series that still fails keeps the copy shown before, if any.
      yield SeriesFetch(
        series: out,
        failed: {
          for (final id in failed)
            if (!out.containsKey(id)) id,
        },
      );
      return;
    }
    await Future<void>.delayed(delays[attempt]);
    pending = failed;
  }
});

/// Every series with a book in the library, sorted into its list.
@immutable
class SeriesOverview {
  const SeriesOverview({
    this.inProgress = const [],
    this.completed = const [],
    this.notStarted = const [],
    this.outOfOrder = const [],
    this.loading = false,
    this.unavailable = 0,
    this.retry,
    this.reloaded,
  });

  /// Series are still being fetched and none have arrived yet.
  final bool loading;

  /// Series in the library that couldn't be loaded, even after retrying.
  final int unavailable;

  /// Fetches the series again.
  final VoidCallback? retry;

  /// Completes once a fetch started after it's called has asked for every
  /// series (or after a minute and a half): what pull to refresh waits for.
  final Future<void> Function()? reloaded;

  final List<SeriesProgress> inProgress;
  final List<SeriesProgress> completed;
  final List<SeriesProgress> notStarted;

  /// Read out of order: kept off Home, listed under View all.
  final List<SeriesProgress> outOfOrder;

  bool get isEmpty =>
      inProgress.isEmpty &&
      completed.isEmpty &&
      notStarted.isEmpty &&
      outOfOrder.isEmpty &&
      unavailable == 0;

  /// What Home shows: in progress first, then not started, then completed.
  List<SeriesProgress> top(int n) => [...inProgress, ...notStarted, ...completed].take(n).toList();

  List<SeriesProgress> of(SeriesKind kind) => switch (kind) {
    SeriesKind.inProgress => inProgress,
    SeriesKind.completed => completed,
    SeriesKind.notStarted => notStarted,
    SeriesKind.outOfOrder => outOfOrder,
  };
}

SeriesOverview watchSeriesOverview(WidgetRef ref) {
  final items = watchShelf(ref).value ?? const <ShelfItem>[];
  final ids = {for (final i in items) ?i.entry.book.seriesId}.toList()..sort();
  final key = ids.join('\n');
  final fetch = ref.watch(seriesCatalogProvider(key));
  final catalog = fetch.value?.series ?? const {};
  final mine = [for (final i in items) SeriesShelfBook.of(i.entry, progress: i.progress?.fraction)];
  // Only a series with a book collected in another (Find Me) needs the
  // shelf's other ids, so Home watches them only then.
  final collects = catalog.values.any((s) => s.entries.any((e) => e.collectedIn.isNotEmpty));
  final aliases = collects ? ref.watch(shelfAliasesProvider) : const <String, String>{};
  // Books not out yet stay on the bars but don't count toward completion.
  final year = ref.watch(clockProvider).now().year;
  final all = [
    for (final id in ids)
      if (catalog[id] case final series?)
        ?SeriesProgress.from(series, mine, asOfYear: year, aliases: aliases),
  ];
  // Most recently added or touched first, so the series on your mind lead.
  final latest = <String, DateTime>{};
  for (final i in items) {
    final id = i.entry.book.seriesId;
    if (id == null) continue;
    final at = i.lastActivity;
    if (latest[id] == null || at.isAfter(latest[id]!)) latest[id] = at;
  }
  int byLatest(SeriesProgress a, SeriesProgress b) {
    final at = latest[a.seriesId], bt = latest[b.seriesId];
    if (at == null || bt == null) return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return bt.compareTo(at);
  }

  List<SeriesProgress> pick(SeriesKind kind) =>
      all.where((s) => s.kind == kind).toList()..sort(byLatest);
  return SeriesOverview(
    // Furthest through first; ties go to the most recently touched. Series
    // waiting for their next release go below those still partway through.
    inProgress: pick(SeriesKind.inProgress)
      ..sort((a, b) {
        final waiting = (a.caughtUp ? 1 : 0).compareTo(b.caughtUp ? 1 : 0);
        if (waiting != 0) return waiting;
        final c = b.completion.compareTo(a.completion);
        return c != 0 ? c : byLatest(a, b);
      }),
    completed: pick(SeriesKind.completed),
    notStarted: pick(SeriesKind.notStarted),
    outOfOrder: pick(SeriesKind.outOfOrder),
    loading: ids.isNotEmpty && !fetch.hasValue,
    unavailable: fetch.value?.failed.length ?? 0,
    retry: () => ref.invalidate(seriesCatalogProvider(key)),
    reloaded: () => _whenFetched(ref, key),
  );
}

Future<void> _whenFetched(WidgetRef ref, String key) async {
  final fetched = Completer<void>();
  // A fetch still loading shows the last result, already done: wait for
  // the new one's own last result.
  final sub = ref.listenManual(seriesCatalogProvider(key), (_, next) {
    if (next is AsyncData<SeriesFetch> &&
        !next.isLoading &&
        next.value.done &&
        !fetched.isCompleted) {
      fetched.complete();
    }
  });
  try {
    await fetched.future.timeout(const Duration(seconds: 90));
  } on TimeoutException {
    // The page shows whatever has arrived.
  } finally {
    sub.close();
  }
}

/// Home's Series progress: series read in order so far, then counts of
/// completed and not-started series.
class SeriesProgressSection extends StatelessWidget {
  const SeriesProgressSection({required this.overview, super.key});

  static const shown = 3;

  final SeriesOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget count(String label) => Padding(
      padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.xs),
      child: Text(label, style: context.textTheme.bodyLarge),
    );
    return Column(
      key: const Key('series-progress'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapterSectionHeader(
          title: l10n.seriesProgressTitle,
          actionLabel: l10n.seriesProgressViewAll,
          onAction: () => unawaited(context.push(AppRoutes.seriesProgress('all'))),
        ),
        for (final s in overview.top(shown))
          Padding(
            padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
            child: SeriesProgressCard(series: s),
          ),
        if (overview.unavailable > 0) SeriesUnavailableNote(overview: overview),
        const Divider(),
        if (overview.inProgress.length > shown)
          count(l10n.seriesProgressInProgress(overview.inProgress.length)),
        if (overview.completed.isNotEmpty)
          count(l10n.seriesProgressCompleted(overview.completed.length)),
        if (overview.notStarted.isNotEmpty)
          count(l10n.seriesProgressNotStarted(overview.notStarted.length)),
        // Ends in text rows, not a card edge: give the next section room.
        const SizedBox(height: ChapterSpacing.xl),
      ],
    );
  }
}

/// "3", or "3, Part 1" for a part.
String seriesPlace(AppLocalizations l10n, SeriesBook book) =>
    seriesNumberLabel(l10n, book.position.toDouble(), book.part)!;

/// One series: its name, a segment per book, and where the reader is.
class SeriesProgressCard extends StatelessWidget {
  const SeriesProgressCard({required this.series, super.key});

  final SeriesProgress series;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final summary = l10n.seriesProgressSummary(series.read, series.total, series.inLibrary);
    final current = series.current;
    final next = series.next;
    final where = current != null
        ? l10n.seriesProgressReading(seriesPlace(l10n, current), current.title)
        : next == null
        ? null
        : series.isUnreleased(next)
        ? l10n.seriesProgressComesOut(next.releaseYear!, seriesPlace(l10n, next), next.title)
        : l10n.seriesProgressNext(seriesPlace(l10n, next), next.title);
    return ChapterCard(
      key: ValueKey('series-${series.seriesId}'),
      onTap: () => unawaited(context.push(AppRoutes.series(series.seriesId))),
      child: Semantics(
        label: [series.name, summary, ?where].join('. '),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(series.name, style: context.textTheme.titleLarge),
            const SizedBox(height: ChapterSpacing.sm),
            SeriesProgressBar(series: series),
            const SizedBox(height: ChapterSpacing.sm),
            Text(summary, style: context.textTheme.bodySmall),
            if (where != null)
              Text(
                where,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.bodyMedium,
              ),
          ],
        ),
      ),
    );
  }
}

/// One segment per book, numbered underneath. Read is solid, reading is the
/// accent colour filled to its progress, in the library is outlined, not in
/// the library is faint, and not out yet is an empty slot. The next book to
/// read has a bold number.
/// Home's [SeriesProgressSection] while the series load: the header with
/// View all, three cards, the divider and the counts under it.
class SeriesProgressSectionSkeleton extends StatelessWidget {
  const SeriesProgressSectionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    Widget count(double factor) => Padding(
      padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.xs),
      child: SkeletonText(style: text.bodyLarge, widthFactor: factor),
    );
    return SkeletonPulse(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ChapterSectionHeader with an action: as tall as its TextButton.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: ChapterSizes.minTouchTarget),
            child: Row(
              children: [
                Expanded(child: SkeletonText(style: text.headlineMedium, widthFactor: 0.55)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.md),
                  child: SkeletonText(style: text.labelLarge, width: 56),
                ),
              ],
            ),
          ),
          for (var i = 0; i < SeriesProgressSection.shown; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: ChapterSpacing.md),
              child: SeriesProgressCardSkeleton(),
            ),
          const Divider(),
          count(0.4),
          count(0.35),
          const SizedBox(height: ChapterSpacing.xl),
        ],
      ),
    );
  }
}

/// A [SeriesProgressCard] while it loads: name, the segmented bar and its
/// numbers, and the summary.
class SeriesProgressCardSkeleton extends StatelessWidget {
  const SeriesProgressCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    return ChapterCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonText(style: text.titleLarge, widthFactor: 0.6),
          const SizedBox(height: ChapterSpacing.sm),
          const LoadingSkeleton(height: 10, radius: 5),
          const SizedBox(height: ChapterSpacing.xs),
          SkeletonText(style: text.labelSmall, widthFactor: 0.15),
          const SizedBox(height: ChapterSpacing.sm),
          SkeletonText(style: text.bodySmall, widthFactor: 0.5),
        ],
      ),
    );
  }
}

class SeriesProgressBar extends StatelessWidget {
  const SeriesProgressBar({required this.series, super.key});

  final SeriesProgress series;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 3.0;
        final n = series.books.length;
        final width = (constraints.maxWidth - gap * (n - 1)) / n;
        // Every number when they fit; otherwise the ends and where you are.
        final showAll = width >= 16;
        final marked = {
          series.books.first.position,
          series.books.last.position,
          ?series.frontier?.position,
        };
        return Column(
          children: [
            Row(
              children: [
                for (final (i, b) in series.books.indexed) ...[
                  if (i > 0) const SizedBox(width: gap),
                  Expanded(
                    child: _Segment(book: b, unreleased: series.isUnreleased(b), scheme: scheme),
                  ),
                ],
              ],
            ),
            const SizedBox(height: ChapterSpacing.xs),
            Row(
              children: [
                for (final (i, b) in series.books.indexed) ...[
                  if (i > 0) const SizedBox(width: gap),
                  Expanded(
                    child: Text(
                      showAll || marked.contains(b.position) ? '${b.position}' : '',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.visible,
                      softWrap: false,
                      style: context.textTheme.labelSmall?.copyWith(
                        fontWeight: identical(b, series.frontier) ? FontWeight.w700 : null,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }
}

/// One book's segment. Only a book being read is in the accent colour; the
/// next book to read is marked by its bold number, not its colour.
class _Segment extends StatelessWidget {
  const _Segment({required this.book, required this.unreleased, required this.scheme});

  final SeriesBook book;

  /// Not out yet: an empty slot.
  final bool unreleased;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    const height = 10.0;
    final radius = BorderRadius.circular(height / 2);
    final accent = scheme.tertiary;
    final style = unreleased ? 'unreleased' : book.state.name;
    return KeyedSubtree(
      key: ValueKey('segment-${book.position}-$style'),
      child: unreleased
          ? Container(
              height: height,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: scheme.outlineVariant),
              ),
            )
          : book.pieces.isEmpty
          ? _byState(book.state, book.progress, height, radius, accent)
          // A book in parts: one segment, split into them.
          : Row(
              children: [
                for (final (i, p) in book.pieces.indexed) ...[
                  if (i > 0) const SizedBox(width: 1.5),
                  Expanded(
                    child: KeyedSubtree(
                      key: ValueKey('segment-${book.position}-part${i + 1}-${p.state.name}'),
                      child: _byState(
                        p.state,
                        p.progress,
                        height,
                        _pieceRadius(i, book.pieces.length, height / 2),
                        accent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  /// Rounded only on the segment's outer ends.
  static BorderRadius _pieceRadius(int i, int count, double r) =>
      BorderRadiusDirectional.horizontal(
        start: Radius.circular(i == 0 ? r : 2),
        end: Radius.circular(i == count - 1 ? r : 2),
      ).resolve(TextDirection.ltr);

  Widget _byState(
    SeriesBookState state,
    double? progress,
    double height,
    BorderRadius radius,
    Color accent,
  ) => switch (state) {
    SeriesBookState.read => Container(
      height: height,
      decoration: BoxDecoration(color: scheme.primary, borderRadius: radius),
    ),
    SeriesBookState.reading => ClipRRect(
      borderRadius: radius,
      child: Container(
        height: height,
        color: accent.withValues(alpha: 0.3),
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: (progress ?? 0).clamp(0.08, 1.0),
          child: Container(color: accent),
        ),
      ),
    ),
    SeriesBookState.inLibrary => Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: scheme.primary, width: 1.5),
      ),
    ),
    SeriesBookState.notInLibrary => Container(
      height: height,
      decoration: BoxDecoration(
        color: scheme.outlineVariant.withValues(alpha: 0.5),
        borderRadius: radius,
      ),
    ),
  };
}

/// Series that couldn't be loaded, with a way to try again, so none of them
/// silently disappear.
class SeriesUnavailableNote extends StatelessWidget {
  const SeriesUnavailableNote({required this.overview, super.key});

  final SeriesOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      key: const Key('series-unavailable'),
      padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.seriesProgressCouldNotLoad(overview.unavailable),
              style: context.textTheme.bodyMedium,
            ),
          ),
          TextButton(onPressed: overview.retry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}

/// View all: every series in the library, grouped. With [kind], just that
/// group.
class SeriesProgressListScreen extends ConsumerWidget {
  const SeriesProgressListScreen({this.kind, super.key});

  final SeriesKind? kind;

  /// Did not start and Completed are listed by name; the others keep the
  /// overview's order (furthest through, most recently touched).
  @visibleForTesting
  static List<SeriesProgress> listOrder(SeriesKind kind, List<SeriesProgress> list) =>
      kind == SeriesKind.notStarted || kind == SeriesKind.completed
      ? ([...list]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())))
      : list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = watchSeriesOverview(ref);
    String title(SeriesKind k) => switch (k) {
      SeriesKind.inProgress => l10n.seriesProgressInProgressTitle,
      SeriesKind.completed => l10n.seriesProgressCompletedTitle,
      SeriesKind.notStarted => l10n.seriesProgressNotStartedTitle,
      SeriesKind.outOfOrder => l10n.seriesProgressOutOfOrderTitle,
    };
    final groups = [
      for (final k
          in kind == null
              ? const [
                  SeriesKind.inProgress,
                  SeriesKind.notStarted,
                  SeriesKind.completed,
                  SeriesKind.outOfOrder,
                ]
              : [kind!])
        if (overview.of(k).isNotEmpty) (k, listOrder(k, overview.of(k))),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(kind == null ? l10n.seriesProgressAllTitle : title(kind!))),
      body: overview.loading
          ? SkeletonScreen(
              label: l10n.loading,
              padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
              children: [
                if (kind == null) const SkeletonSectionHeader(),
                for (var i = 0; i < 4; i++)
                  const Padding(
                    padding: EdgeInsets.only(bottom: ChapterSpacing.md),
                    child: SeriesProgressCardSkeleton(),
                  ),
              ],
            )
          : groups.isEmpty && overview.unavailable == 0
          ? RefreshEverything.fill(
              reload: overview.reloaded,
              child: Center(child: Text(l10n.seriesProgressEmpty)),
            )
          : RefreshEverything(
              reload: overview.reloaded,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  ChapterSpacing.gutter,
                  0,
                  ChapterSpacing.gutter,
                  ChapterSpacing.xxxl,
                ),
                children: [
                  if (overview.unavailable > 0) SeriesUnavailableNote(overview: overview),
                  for (final (k, list) in groups) ...[
                    if (kind == null)
                      ChapterSectionHeader(
                        key: ValueKey('series-group-${k.name}'),
                        title: '${title(k)} (${list.length})',
                      ),
                    for (final s in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
                        child: SeriesProgressCard(series: s),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}
