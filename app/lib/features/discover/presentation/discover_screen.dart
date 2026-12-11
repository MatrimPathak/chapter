import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/refresh.dart';
import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/domain/series_titles.dart';
import '../../catalog/presentation/catalog_detail_providers.dart';
import '../../catalog/presentation/search_controller.dart';
import '../../home/domain/recommendation.dart';
import '../../library/domain/library_models.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_screen.dart' show seriesBadge;
import '../../series_progress/domain/series_progress.dart';
import '../../series_progress/presentation/series_progress_section.dart';
import '../../wishlist/presentation/wishlist_providers.dart';
import '../../wishlist/presentation/wishlist_widgets.dart';
import '../domain/discover_taste.dart';
import 'discover_providers.dart';

/// Discover tab, built from the reader's own reading: find a book (search,
/// scan), the wishlist, whole series to start, the next books of series they're reading that they
/// don't have yet, books like the ones they're reading and loved, more of
/// the tropes and genres they keep coming back to, and what's trending. No
/// book shows twice, and rows with nothing new to show are left out.
class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final shelf = watchShelf(ref).value ?? const <ShelfItem>[];
    final entries = [for (final i in shelf) i.entry];
    final owned = {for (final e in entries) e.workId};
    final wishlistAsync = ref.watch(wishlistProvider);
    final wishlist = wishlistAsync.value ?? const <LibraryEntry>[];
    final wished = {for (final e in wishlist) e.workId};
    final marks = watchLibraryMarks(ref, l10n);
    final covers = watchLibraryCovers(ref);

    final now = ref.watch(clockProvider).now();
    final year = now.year;
    final series = watchSeriesOverview(ref);
    final missing = [
      for (final (s, b) in continueYourSeries(series.inProgress, year: year, limit: 12))
        if (b.state == SeriesBookState.notInLibrary && b.workKey != null) (s, b),
    ];
    final day = dayNumber(now);
    final seeds = discoverSeeds(entries, now: now, day: day, limit: 4);
    final similar = {
      for (final s in seeds) s.entry.workId: ref.watch(similarBooksProvider(s.entry.workId)),
    };
    final similarSettled = similar.values.every((a) => !a.isLoading || a.hasValue);
    final themes = discoverThemes(
      entries,
      themesByWork: {
        for (final MapEntry(:key, :value) in similar.entries)
          if (value.value case final books?) key: books.themes,
      },
      day: day,
      limit: 3,
    );
    final trendingAsync = ref.watch(trendingProvider);
    final trending = trendingAsync.value?.results ?? const <WorkSummary>[];

    // Each catalog book once on the page, and none already on the shelves.
    final shown = <String>{for (final (_, b) in missing) ?b.workKey};
    // Series the reader already has books of are "Next in your series"' job.
    final mySeries = {
      for (final e in entries)
        if (e.book.seriesName case final name? when name.trim().isNotEmpty)
          name.trim().toLowerCase(),
    };
    List<WorkSummary> fresh(Iterable<WorkSummary> books) {
      final out = <WorkSummary>[];
      for (final b in books) {
        if (b.id != null && owned.contains(b.id)) continue;
        if (mySeries.contains(b.seriesName?.trim().toLowerCase())) continue;
        if (!shown.add(workKeyOf(b))) continue;
        out.add(b);
      }
      return out;
    }

    // Rows, in order, each taking only books no earlier row showed.
    final rows = <Widget>[];
    for (final seed in seeds) {
      final book = seed.entry.book;
      final title = switch (seed.reason) {
        SeedReason.reading => l10n.discoverBecauseReading(book.title),
        SeedReason.loved => l10n.discoverBecauseLoved(book.title),
        SeedReason.read => l10n.discoverBecauseRead(book.title),
      };
      final key = ValueKey('discover-like-${seed.entry.workId}');
      final async = similar[seed.entry.workId]!;
      if (async.isLoading && !async.hasValue) {
        rows.add(_Section(key: key, title: title, child: const _LoadingRow()));
        continue;
      }
      var books = fresh(async.value?.results ?? const []);
      // No similar books to show (none known, none new, or unreachable):
      // their author's books.
      final author = book.authorNames.firstOrNull;
      if (books.isEmpty && author != null) {
        final byAuthor = ref.watch(discoverSearchProvider((SearchField.author, author)));
        if (byAuthor.isLoading && !byAuthor.hasValue) {
          rows.add(_Section(key: key, title: title, child: const _LoadingRow()));
          continue;
        }
        books = fresh(byAuthor.value ?? const []);
      }
      if (books.isEmpty) continue;
      rows.add(
        _Section(
          key: key,
          title: title,
          child: _BookRow(
            books: [for (final b in books.take(12)) _rowOf(b, wished, marks, covers)],
          ),
        ),
      );
    }
    // Series to start, under the wishlist: whole series, as series, among the books
    // like the reader's that they have no book of yet (up to 5, first seen
    // first). Held as a placeholder while the books like theirs load, so it
    // doesn't push the page down when it arrives.
    const seriesKey = Key('discover-series-start');
    final seriesLoading = _Section(
      key: seriesKey,
      title: l10n.discoverSeriesToStart,
      child: const _SeriesRowSkeleton(),
    );
    Widget? seriesToStart = !similarSettled && seeds.isNotEmpty ? seriesLoading : null;
    final seriesWorks = <WorkSummary>[];
    if (similarSettled) {
      final names = <String>{};
      for (final a in similar.values) {
        for (final b in a.value?.results ?? const <WorkSummary>[]) {
          final name = b.seriesName?.trim().toLowerCase();
          if (name == null || name.isEmpty || mySeries.contains(name)) continue;
          if (b.id != null && owned.contains(b.id)) continue;
          if (names.add(name)) seriesWorks.add(b);
        }
      }
    }
    if (seriesWorks.isNotEmpty) {
      final found = [
        for (final b in seriesWorks.take(5)) ref.watch(discoverSeriesProvider(workKeyOf(b))),
      ];
      final ids = <String>{};
      final series = [
        for (final f in found)
          if (f.value case final s?)
            if (s.entries.length >= 2 && ids.add(s.id)) s,
      ];
      if (found.any((f) => f.isLoading && !f.hasValue)) {
        seriesToStart = seriesLoading;
      } else if (series.isNotEmpty) {
        seriesToStart = _Section(
          key: seriesKey,
          title: l10n.discoverSeriesToStart,
          child: _SeriesRow(series: series),
        );
      }
    }
    // Themes come partly from the similar-books answers: wait for them, so
    // the rows don't change under the reader's thumb.
    if (similarSettled) {
      for (final theme in themes) {
        final key = ValueKey('discover-theme-${theme.toLowerCase()}');
        final title = l10n.discoverMoreOf(theme);
        final found = ref.watch(discoverSearchProvider((SearchField.subject, theme)));
        if (found.isLoading && !found.hasValue) {
          rows.add(_Section(key: key, title: title, child: const _LoadingRow()));
          continue;
        }
        final books = fresh(found.value ?? const []);
        if (books.isEmpty) continue;
        rows.add(
          _Section(
            key: key,
            title: title,
            child: _BookRow(
              books: [for (final b in books.take(12)) _rowOf(b, wished, marks, covers)],
            ),
          ),
        );
      }
    }
    // More from the authors the reader rates highest.
    for (final author in topTastes(entries, limit: 2).authors) {
      final key = ValueKey('discover-author-$author');
      final title = l10n.discoverMoreFrom(author);
      final found = ref.watch(discoverSearchProvider((SearchField.author, author)));
      if (found.isLoading && !found.hasValue) {
        rows.add(_Section(key: key, title: title, child: const _LoadingRow()));
        continue;
      }
      final books = fresh(found.value ?? const []);
      if (books.isEmpty) continue;
      rows.add(
        _Section(
          key: key,
          title: title,
          child: _BookRow(
            books: [for (final b in books.take(12)) _rowOf(b, wished, marks, covers)],
          ),
        ),
      );
    }
    final trendingFresh = fresh(trending);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navDiscover),
        actions: [
          IconButton(
            key: const Key('discover-scan'),
            tooltip: l10n.searchScan,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () => context.push(AppRoutes.scan),
          ),
        ],
      ),
      body: RefreshEverything(
        child: ListView(
          key: const Key('discover'),
          padding: const EdgeInsets.only(bottom: ChapterSpacing.xxxl),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
              child: _SearchEntry(onTap: () => context.push(AppRoutes.search)),
            ),
            _Section(
              key: const Key('discover-wishlist'),
              title: l10n.wishlistTitle,
              actionLabel: wishlist.isEmpty ? null : l10n.homeViewAll,
              onAction: () => context.push(AppRoutes.wishlist),
              child: !wishlistAsync.hasValue
                  ? const _LoadingRow()
                  : wishlist.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
                      child: ChapterCard(
                        key: const Key('wishlist-empty'),
                        child: Row(
                          children: [
                            Icon(
                              Icons.shopping_bag_outlined,
                              color: context.chapterColors.inkMuted,
                            ),
                            const SizedBox(width: ChapterSpacing.md),
                            Expanded(
                              child: Text(l10n.wishlistEmpty, style: context.textTheme.bodyMedium),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _BookRow(
                      books: [
                        for (final e in wishlist)
                          _RowBook(
                            key: 'id:${e.workId}',
                            data: BookCardData(
                              title: e.book.title,
                              author: e.book.authorNames.firstOrNull,
                              coverUrl: e.book.coverUrl,
                              seriesBadge: seriesBadge(e.book.seriesPosition),
                            ),
                          ),
                      ],
                    ),
            ),
            ?seriesToStart,
            if (series.loading)
              _Section(
                key: const Key('discover-series-loading'),
                title: l10n.discoverNextInSeries,
                child: const _LoadingRow(),
              )
            else if (missing.isNotEmpty)
              _Section(
                key: const Key('discover-series'),
                title: l10n.discoverNextInSeries,
                child: _BookRow(
                  books: [
                    for (final (s, b) in missing)
                      _RowBook(
                        key: b.workKey!,
                        data: BookCardData(
                          title: b.title,
                          author: s.name,
                          coverUrl: b.coverUrl,
                          seriesBadge: seriesBadge(b.position.toDouble()),
                        ),
                        wished: wished.contains(b.workId),
                      ),
                  ],
                ),
              ),
            ...rows,
            if (trendingAsync.isLoading && trending.isEmpty)
              _Section(
                key: const Key('discover-trending-loading'),
                title: l10n.searchTrending,
                child: const _LoadingRow(),
              )
            else if (trendingFresh.isNotEmpty)
              _Section(
                key: const Key('discover-trending'),
                title: l10n.searchTrending,
                child: _BookRow(
                  books: [for (final b in trendingFresh) _rowOf(b, wished, marks, covers)],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

_RowBook _rowOf(
  WorkSummary b,
  Set<String> wished,
  Map<String, (BookMark, String)> marks,
  Map<String, String> covers,
) => _RowBook(
  key: workKeyOf(b),
  editionId: b.matchedEditionId,
  data: BookCardData(
    title: b.title,
    author: b.authors.firstOrNull,
    coverUrl: coverOf(b, covers),
    mark: marks[b.id]?.$1,
    markLabel: marks[b.id]?.$2,
    seriesBadge: seriesBadge(b.seriesPosition),
  ),
  wished: wished.contains(b.id),
);

/// A tappable look-alike of the search field that opens Search.
class _SearchEntry extends StatelessWidget {
  const _SearchEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.chapterColors;
    return Semantics(
      button: true,
      label: l10n.searchHint,
      excludeSemantics: true,
      child: Material(
        key: const Key('discover-search'),
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(ChapterRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(ChapterRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ChapterSpacing.lg,
              vertical: ChapterSpacing.md + 2,
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: colors.inkMuted),
                const SizedBox(width: ChapterSpacing.md),
                Expanded(
                  child: Text(
                    l10n.searchHint,
                    style: context.textTheme.bodyLarge?.copyWith(color: colors.inkMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: ChapterSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
          child: ChapterSectionHeader(title: title, actionLabel: actionLabel, onAction: onAction),
        ),
        child,
      ],
    ),
  );
}

@immutable
class _RowBook {
  const _RowBook({required this.key, required this.data, this.editionId, this.wished = false});

  /// Route key for the book page.
  final String key;
  final String? editionId;
  final BookCardData data;
  final bool wished;
}

/// A row of cover skeletons, the size of a [_BookRow], while it loads.
class _LoadingRow extends StatelessWidget {
  const _LoadingRow();

  @override
  Widget build(BuildContext context) => const SkeletonPulse(
    child: SkeletonGridRow(padding: EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter)),
  );
}

/// Two [_SeriesCard]s while they load: the fanned covers, the name, author,
/// book to start with and count.
class _SeriesRowSkeleton extends StatelessWidget {
  const _SeriesRowSkeleton();

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    final card = ChapterCard(
      color: context.chapterColors.highlightSoft,
      padding: const EdgeInsets.all(ChapterSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            height: _SeriesCard._cover / ChapterSizes.coverAspectRatio,
            child: LoadingSkeleton.cover(width: _SeriesCard._cover),
          ),
          const SizedBox(height: ChapterSpacing.md),
          SkeletonText(style: text.titleMedium, widthFactor: 0.8),
          SkeletonText(style: text.bodySmall, widthFactor: 0.5),
          const SizedBox(height: ChapterSpacing.sm),
          SkeletonText(style: text.bodySmall, widthFactor: 0.9),
          const SizedBox(height: ChapterSpacing.xxs),
          SkeletonText(style: text.labelMedium, widthFactor: 0.35),
        ],
      ),
    );
    return SkeletonPulse(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
        child: Row(
          children: [
            SizedBox(width: _SeriesCard.width, child: card),
            const SizedBox(width: ChapterSpacing.md),
            SizedBox(width: _SeriesCard.width, child: card),
          ],
        ),
      ),
    );
  }
}

/// Covers side by side, built on demand.
class _BookRow extends StatelessWidget {
  const _BookRow({required this.books});

  final List<_RowBook> books;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: bookRowHeight(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
        itemCount: books.length,
        separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.lg),
        itemBuilder: (context, i) {
          final b = books[i];
          final card = BookGridCard(
            data: b.data,
            onTap: () => unawaited(context.push(AppRoutes.book(b.key, editionId: b.editionId))),
          );
          if (!b.wished) return card;
          return Stack(
            children: [
              card,
              PositionedDirectional(
                top: 4,
                end: 4,
                child: Tooltip(
                  message: l10n.wishlistLabel,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: context.chapterColors.highlight,
                    child: Icon(
                      Icons.shopping_bag_rounded,
                      size: 14,
                      color: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Series side by side, each a card that opens the series page.
class _SeriesRow extends StatelessWidget {
  const _SeriesRow({required this.series});

  final List<CatalogSeries> series;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < series.length; i++) ...[
            if (i > 0) const SizedBox(width: ChapterSpacing.md),
            SizedBox(
              width: _SeriesCard.width,
              child: _SeriesCard(series: series[i]),
            ),
          ],
        ],
      ),
    ),
  );
}

/// One series, standing out from the book rows around it: a tinted card,
/// book 1's cover large with the next two fanned behind it, then the series
/// name, the author, and the book to start with, then how many books.
class _SeriesCard extends ConsumerWidget {
  const _SeriesCard({required this.series});

  static const width = 212.0;
  static const _cover = 132.0;
  static const _shrink = 12.0;

  final CatalogSeries series;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.chapterColors;
    // The reader's own covers, for books they have.
    final mine = watchLibraryCovers(ref);
    final titles = seriesTitles(series.entries);
    final main = titles.where((t) => t.single.isPrimary).toList();
    final books = [for (final t in main.isEmpty ? titles : main) t.shown(const {}).first];
    final count = series.primaryCount > 0 ? series.primaryCount : books.length;
    // The author most of the books are by.
    final tally = <String, int>{};
    for (final e in books) {
      final a = e.work.authors.firstOrNull;
      if (a != null) tally[a] = (tally[a] ?? 0) + 1;
    }
    final author =
        (tally.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).firstOrNull?.key;
    final first = books.first;
    final covers = books.take(3).toList();
    final ink = context.textTheme.bodySmall?.copyWith(color: colors.ink);
    return MergeSemantics(
      child: ChapterCard(
        key: ValueKey('discover-series-${series.id}'),
        color: colors.highlightSoft,
        padding: const EdgeInsets.all(ChapterSpacing.md),
        onTap: () => unawaited(context.push(AppRoutes.series(series.id))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: _cover / ChapterSizes.coverAspectRatio,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Spread the covers across the whole card: the last one
                  // ends at the right edge.
                  final last = covers.length - 1;
                  final fan = last == 0
                      ? 0.0
                      : ((constraints.maxWidth - (_cover - _shrink * last)) / last).clamp(
                          0.0,
                          _cover,
                        );
                  return Stack(
                    children: [
                      // Back to front, so book 1 sits on top.
                      for (var i = last; i >= 0; i--)
                        Positioned(
                          left: fan * i,
                          top: 6.0 * i,
                          child: BookCover(
                            title: covers[i].work.title,
                            author: covers[i].work.authors.firstOrNull,
                            imageUrl: coverOf(covers[i].work, mine),
                            width: _cover - _shrink * i,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: ChapterSpacing.md),
            Text(
              series.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.titleMedium?.copyWith(color: colors.ink),
            ),
            if (author != null)
              Text(author, maxLines: 1, overflow: TextOverflow.ellipsis, style: ink),
            const Spacer(),
            const SizedBox(height: ChapterSpacing.sm),
            Text(
              l10n.discoverSeriesStartWith(first.work.title),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ink,
            ),
            const SizedBox(height: ChapterSpacing.xxs),
            Text(
              l10n.discoverSeriesBooks(count),
              style: context.textTheme.labelMedium?.copyWith(color: colors.ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// Every book on the wishlist, each with Buy.
class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wishlistAsync = ref.watch(wishlistProvider);
    final wishlist = wishlistAsync.value ?? const <LibraryEntry>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.wishlistTitle),
        actions: [
          IconButton(
            tooltip: l10n.wishlistStoreCountry,
            icon: const Icon(Icons.public_rounded),
            onPressed: () => unawaited(showStoreCountryPicker(context, ref)),
          ),
        ],
      ),
      body: RefreshEverything(
        child: !wishlistAsync.hasValue
            ? SkeletonScreen(
                label: l10n.loading,
                padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.md),
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) const SizedBox(height: ChapterSpacing.xs),
                    SkeletonListTile(
                      meta: true,
                      trailing: SizedBox(
                        width: 64,
                        height: ChapterSizes.minTouchTarget,
                        child: Center(
                          child: SkeletonText(style: context.textTheme.labelLarge, width: 36),
                        ),
                      ),
                    ),
                  ],
                ],
              )
            : wishlist.isEmpty
            ? EmptyState(
                icon: Icons.shopping_bag_outlined,
                title: l10n.wishlistTitle,
                body: l10n.wishlistEmpty,
              )
            : ListView.separated(
                key: const Key('wishlist-list'),
                padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.md),
                itemCount: wishlist.length,
                separatorBuilder: (_, _) => const SizedBox(height: ChapterSpacing.xs),
                itemBuilder: (context, i) {
                  final e = wishlist[i];
                  return BookListTile(
                    key: ValueKey('wish-${e.workId}'),
                    data: BookCardData(
                      title: e.book.title,
                      author: e.book.authorLine.isEmpty ? null : e.book.authorLine,
                      coverUrl: e.book.coverUrl,
                      caption: e.inLibrary ? l10n.libraryInLibrary : null,
                      seriesBadge: seriesBadge(e.book.seriesPosition),
                    ),
                    onTap: () => unawaited(context.push(AppRoutes.book('id:${e.workId}'))),
                    trailing: TextButton(
                      key: ValueKey('wish-buy-${e.workId}'),
                      onPressed: () => unawaited(
                        showBuySheet(
                          context,
                          ref,
                          title: e.book.title,
                          authors: e.book.authorNames,
                        ),
                      ),
                      child: Text(l10n.wishlistBuy),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
