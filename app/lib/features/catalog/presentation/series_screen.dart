import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/refresh.dart';
import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/error/failure.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/progress_format.dart';
import '../../series_progress/domain/series_progress.dart';
import '../../series_progress/presentation/series_progress_section.dart';
import '../domain/catalog_models.dart';
import '../domain/series_titles.dart';
import 'book_detail_screen.dart' show formatPublishedDate;
import 'catalog_detail_providers.dart';
import 'catalog_error.dart';
import 'cover_palette.dart';
import 'rich_text_view.dart';

/// A series at a glance: its covers, author and facts (books, complete or
/// ongoing, years, length, readers' rating), where the reader stands and
/// what to read next, what it's about, then every book in reading order
/// with its year, length, rating and blurb. Novellas and extras come last.
/// The page takes its colours from book 1's cover.
class SeriesScreen extends ConsumerWidget {
  const SeriesScreen({required this.seriesId, super.key});

  final String seriesId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final series = ref.watch(seriesDetailProvider(seriesId));
    // Book 1's cover (the one on top of the header) sets the colours of the
    // whole page, as a book's cover does on its page.
    final covers = watchLibraryCovers(ref);
    final shelf = watchShelfIds(ref);
    final first = switch (series.value) {
      final s? => SeriesFacts.of(
        s,
        year: ref.watch(clockProvider).now().year,
        shelf: shelf,
        aliases: ref.watch(shelfAliasesProvider),
      ).main.firstOrNull?.shown(shelf).first,
      null => null,
    };
    return CoverThemed(
      coverUrl: first == null ? null : coverOf(first.work, covers),
      child: Scaffold(
        appBar: AppBar(),
        body: RefreshEverything(
          reload: () => ref.read(seriesDetailProvider(seriesId).future),
          child: series.when(
            data: (s) => _SeriesView(series: s),
            loading: () => const _SeriesSkeleton(),
            error: (error, _) => error is NotFoundFailure
                ? EmptyState(
                    icon: Icons.collections_bookmark_outlined,
                    title: l10n.seriesReadingOrder,
                    body: l10n.seriesUnavailable,
                  )
                : ErrorState(
                    message: catalogErrorMessage(l10n, error),
                    retryLabel: l10n.retry,
                    onRetry: () => ref.invalidate(seriesDetailProvider(seriesId)),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The facts the header shows, worked out from the series' main books.
class SeriesFacts {
  SeriesFacts._({
    required this.main,
    required this.order,
    required this.extras,
    required this.count,
    this.author,
    this.firstYear,
    this.lastYear,
    this.totalPages,
    this.rating,
  });

  /// [shelf]: the ids of the reader's books; [aliases]: the shelf's id for
  /// a book it has under another than Chapter's.
  factory SeriesFacts.of(
    CatalogSeries series, {
    required int year,
    Set<String> shelf = const {},
    Map<String, String> aliases = const {},
  }) {
    final titles = seriesTitles(series.entries, shelf: shelf, aliases: aliases);
    final main = titles.where((t) => t.single.isPrimary).toList();
    final extras = titles.where((t) => !t.single.isPrimary).toList();
    final books = main.isEmpty ? titles : main;
    // The catalog's author, else the one most of the books are by.
    final tally = <String, int>{};
    for (final e in books) {
      if (e.single.work.authors.firstOrNull case final a?) tally[a] = (tally[a] ?? 0) + 1;
    }
    final author =
        _nonEmpty(series.author) ??
        (tally.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).firstOrNull?.key;
    // Years of the books already out.
    final years = [
      for (final e in books)
        if (e.firstPublishedYear case final y? when y <= year) y,
    ]..sort();
    // Length only when every book's is known; a partial sum would mislead.
    final pages = [for (final e in books) e.pageCount];
    final allPages = pages.isNotEmpty && pages.every((p) => p != null && p > 0);
    // Readers' average across the books, weighted by how many rated each.
    var weighted = 0.0, votes = 0;
    for (final e in books) {
      final r = e.single.work.rating, n = e.single.work.ratingsCount;
      if (r == null || r <= 0) continue;
      final w = (n == null || n <= 0) ? 1 : n;
      weighted += r * w;
      votes += w;
    }
    // Novellas and extras with a number go in the reading order at it: a 4.5
    // between 4 and 5. Sorted stably, so books at one number keep their order.
    final numbered = main.isEmpty ? const <SeriesTitle>[] : extras.where(_numbered).toList();
    final order = [...books, ...numbered];
    if (numbered.isNotEmpty) {
      final at = {for (final (i, t) in order.indexed) t: i};
      order.sort((a, b) {
        final pa = a.single.position, pb = b.single.position;
        final c = pa != null && pb != null ? pa.compareTo(pb) : 0;
        return c != 0 ? c : at[a]!.compareTo(at[b]!);
      });
    }
    return SeriesFacts._(
      main: books,
      order: order,
      extras: main.isEmpty ? const [] : extras.where((t) => !_numbered(t)).toList(),
      // Novellas and extras with a number count as books of the series.
      count: (series.primaryCount > 0 ? series.primaryCount : books.length) + numbered.length,
      author: author,
      firstYear: years.firstOrNull,
      lastYear: years.lastOrNull,
      totalPages: allPages ? pages.fold<int>(0, (a, p) => a + p!) : null,
      rating: votes == 0 ? null : weighted / votes,
    );
  }

  /// The numbered books, in reading order (every book when none is marked),
  /// each with its parts.
  final List<SeriesTitle> main;

  /// The reading order: [main] with the novellas and extras that have a
  /// number, each at its place.
  final List<SeriesTitle> order;

  static bool _numbered(SeriesTitle t) => (t.single.position ?? -1) >= 0;

  /// Novellas, short stories and other extras without a number.
  final List<SeriesTitle> extras;
  final int count;
  final String? author;
  final int? firstYear;
  final int? lastYear;
  final int? totalPages;
  final double? rating;
}

String? _nonEmpty(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

String _stars(double rating) => '★ ${rating.toStringAsFixed(1)}';

class _SeriesView extends ConsumerStatefulWidget {
  const _SeriesView({required this.series});

  final CatalogSeries series;

  @override
  ConsumerState<_SeriesView> createState() => _SeriesViewState();
}

class _SeriesViewState extends ConsumerState<_SeriesView> {
  /// The books the reader switched to their parts, or back, by Chapter id.
  final _inParts = <String, bool>{};

  @override
  Widget build(BuildContext context) {
    final series = widget.series;
    final l10n = AppLocalizations.of(context);
    final marks = watchLibraryMarks(ref, l10n);
    final covers = watchLibraryCovers(ref);
    final year = ref.watch(clockProvider).now().year;
    final shelf = watchShelfIds(ref);
    final facts = SeriesFacts.of(
      series,
      year: year,
      shelf: shelf,
      aliases: ref.watch(shelfAliasesProvider),
    );
    final items = watchShelf(ref).value ?? const <ShelfItem>[];
    final progress = SeriesProgress.from(
      series,
      [for (final i in items) SeriesShelfBook.of(i.entry, progress: i.progress?.fraction)],
      asOfYear: year,
      aliases: ref.watch(shelfAliasesProvider),
    );
    final description = _nonEmpty(series.description);

    // A book the reader has only inside a collection (Shadow Me in Find Me)
    // shows how far the collection has got through it, as the progress does.
    (BookMark, String)? markOf(SeriesEntry entry) {
      if (marks[entry.work.id] case final own?) return own;
      if (entry.collectedIn.isEmpty || progress == null) return null;
      final state = progress.books.where((b) => b.position == entry.position).firstOrNull?.state;
      return switch (state) {
        SeriesBookState.read => (BookMark.read, l10n.statusRead),
        SeriesBookState.reading => (BookMark.reading, l10n.statusReading),
        _ => null,
      };
    }

    Widget section(Widget child) => Padding(
      padding: const EdgeInsets.fromLTRB(
        ChapterSpacing.gutter,
        0,
        ChapterSpacing.gutter,
        ChapterSpacing.lg,
      ),
      child: child,
    );

    Iterable<Widget> books(SeriesTitle title) sync* {
      final id = title.single.chapterId;
      final shown = title.shown(shelf, inParts: _inParts[id]);
      for (final entry in shown) {
        yield section(
          _SeriesBookCard(
            entry: entry,
            mark: markOf(entry),
            cover: coverOf(entry.work, covers),
            year: year,
          ),
        );
      }
      // With both on the shelf, both are shown already.
      if (id != null && title.hasBoth && title.onlyOne(shelf)) {
        final inParts = !identical(shown.first, title.single);
        yield Padding(
          padding: const EdgeInsets.only(left: ChapterSpacing.gutter, bottom: ChapterSpacing.lg),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: ValueKey('series-switch-$id'),
              onPressed: () => setState(() => _inParts[id] = !inParts),
              icon: const Icon(Icons.swap_horiz_rounded),
              label: Text(inParts ? l10n.bookAlsoSingle : l10n.bookAlsoInParts(title.parts.length)),
            ),
          ),
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: ChapterSpacing.xxxl),
      children: [
        section(_Header(series: series, facts: facts, covers: covers, shelf: shelf)),
        if (facts.main.isNotEmpty)
          section(_ProgressCard(facts: facts, progress: progress, year: year, shelf: shelf)),
        if (description != null) section(_About(text: description, rich: series.descriptionRich)),
        section(
          ChapterSectionHeader(
            title: l10n.seriesReadingOrder,
            subtitle: l10n.seriesBooks(facts.count),
          ),
        ),
        for (final title in facts.order) ...books(title),
        if (facts.extras.isNotEmpty) ...[
          section(ChapterSectionHeader(title: l10n.seriesExtras)),
          for (final title in facts.extras) ...books(title),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.series,
    required this.facts,
    required this.covers,
    required this.shelf,
  });

  static const _cover = 120.0;
  static const _shrink = 14.0;

  final CatalogSeries series;
  final SeriesFacts facts;

  /// The reader's own covers, by work id.
  final Map<String, String> covers;
  final Set<String> shelf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.chapterColors;
    final fanned = [for (final t in facts.main.take(4)) t.shown(shelf).first];
    final years = switch ((facts.firstYear, facts.lastYear)) {
      (final a?, final b?) when a != b => '$a–$b',
      (final a?, _) => '$a',
      _ => null,
    };
    return ChapterCard(
      color: colors.highlightSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (fanned.isNotEmpty)
            SizedBox(
              height: _cover / ChapterSizes.coverAspectRatio,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Fan the covers across the whole card, the last one at the
                  // right edge; never apart. A single cover sits centred.
                  final last = fanned.length - 1;
                  final fan = last == 0
                      ? 0.0
                      : ((constraints.maxWidth - (_cover - _shrink * last)) / last).clamp(
                          0.0,
                          _cover - _shrink * last,
                        );
                  final span = _cover + fan * last;
                  final inset = ((constraints.maxWidth - span) / 2).clamp(0.0, double.infinity);
                  return Stack(
                    children: [
                      // Back to front, so book 1 sits on top.
                      for (var i = last; i >= 0; i--)
                        Positioned(
                          left: inset + fan * i,
                          top: 8.0 * i,
                          child: BookCover(
                            title: fanned[i].work.title,
                            author: fanned[i].work.authors.firstOrNull,
                            imageUrl: coverOf(fanned[i].work, covers),
                            width: _cover - _shrink * i,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          const SizedBox(height: ChapterSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              series.name,
              style: context.textTheme.displayMedium?.copyWith(color: colors.ink),
            ),
          ),
          if (facts.author case final author?) ...[
            const SizedBox(height: ChapterSpacing.xs),
            Text(
              l10n.seriesBy(author),
              style: context.textTheme.titleMedium?.copyWith(color: colors.ink),
            ),
          ],
          const SizedBox(height: ChapterSpacing.md),
          Wrap(
            spacing: ChapterSpacing.sm,
            runSpacing: ChapterSpacing.sm,
            children: [
              ChapterPill(
                icon: Icons.collections_bookmark_outlined,
                label: l10n.seriesBooks(facts.count),
              ),
              if (series.isCompleted case final done?)
                ChapterPill(
                  icon: done ? Icons.check_circle_outline : Icons.autorenew,
                  label: done ? l10n.seriesComplete : l10n.seriesOngoing,
                ),
              if (years != null) ChapterPill(icon: Icons.calendar_today_outlined, label: years),
              if (facts.totalPages case final pages?)
                ChapterPill(icon: Icons.menu_book_outlined, label: l10n.seriesTotalPages(pages)),
              if (facts.rating case final rating?)
                ChapterPill(label: l10n.seriesAverageRating(_stars(rating))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Where the reader stands, and the one book to open next.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.facts,
    required this.progress,
    required this.year,
    required this.shelf,
  });

  final SeriesFacts facts;
  final SeriesProgress? progress;
  final int year;
  final Set<String> shelf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.chapterColors;
    final p = progress;
    void open(String key) => unawaited(context.push(AppRoutes.book(key)));

    // Not started: the first book, with a word on where to begin.
    if (p == null) {
      final first = facts.main.first.shown(shelf).first;
      return ChapterCard(
        key: const ValueKey('series-progress'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.seriesStartHint, style: context.textTheme.bodyMedium),
            const SizedBox(height: ChapterSpacing.md),
            ChapterButton(
              expand: true,
              icon: const Icon(Icons.auto_stories_outlined),
              label: l10n.seriesStartWith(first.work.title),
              onPressed: () => open(workKeyOf(first.work)),
            ),
          ],
        ),
      );
    }

    final current = p.current;
    final next = current ?? p.upcoming(year);
    final String? note = switch (p) {
      _ when p.read == p.total => l10n.seriesAllRead,
      _ when next == null && p.caughtUp => l10n.seriesCaughtUp,
      _ => null,
    };
    return ChapterCard(
      key: const ValueKey('series-progress'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.seriesYourProgress, style: context.textTheme.titleMedium)),
              Text(
                l10n.seriesReadCount(p.read, p.released),
                style: context.textTheme.labelMedium?.copyWith(color: colors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: ChapterSpacing.sm),
          // A segment per book, as on Home: novellas and books read inside a
          // collection (Shadow Me in Find Me) show in their own places.
          SeriesProgressBar(series: p),
          if (note != null) ...[
            const SizedBox(height: ChapterSpacing.md),
            Text(note, style: context.textTheme.bodyMedium),
          ],
          if (next != null && next.workKey != null) ...[
            const SizedBox(height: ChapterSpacing.md),
            ChapterButton(
              expand: true,
              icon: const Icon(Icons.auto_stories_outlined),
              label: current != null
                  ? l10n.seriesKeepReading(next.title)
                  : l10n.seriesContinueWith(next.title),
              onPressed: () => open(next.workKey!),
            ),
          ],
        ],
      ),
    );
  }
}

class _About extends StatefulWidget {
  const _About({required this.text, this.rich});

  final String text;
  final List<Map<String, dynamic>>? rich;

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  static const _lines = 5;
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = context.textTheme.bodyLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChapterSectionHeader(title: l10n.seriesAbout),
        const SizedBox(height: ChapterSpacing.sm),
        if (widget.rich?.isNotEmpty ?? false)
          ExpandableText(text: widget.text, rich: widget.rich)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final painter = TextPainter(
                text: TextSpan(text: widget.text, style: style),
                maxLines: _lines,
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout(maxWidth: constraints.maxWidth);
              final long = painter.didExceedMaxLines;
              painter.dispose();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.text,
                    style: style,
                    maxLines: _open ? null : _lines,
                    overflow: _open ? null : TextOverflow.ellipsis,
                  ),
                  if (long)
                    TextButton(
                      onPressed: () => setState(() => _open = !_open),
                      child: Text(_open ? l10n.bookShowLess : l10n.bookShowMore),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// One book of the series: cover, number, title, year, length, rating,
/// a short blurb and the reader's status. Opens the book page.
class _SeriesBookCard extends StatelessWidget {
  const _SeriesBookCard({
    required this.entry,
    required this.mark,
    required this.cover,
    required this.year,
  });

  final SeriesEntry entry;
  final (BookMark, String)? mark;

  /// The reader's cover when the book is in their library, else the catalog's.
  final String? cover;
  final int year;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.chapterColors;
    final work = entry.work;
    final released = work.firstPublishedYear;
    final coming = released != null && released > year;
    final facts = [
      if (released != null && !coming) '$released',
      if (work.pageCount case final pages? when pages > 0) l10n.bookPages(pages),
      if (work.rating case final r? when r > 0) _stars(r),
    ];
    final label = entry.positionLabel;
    final muted = context.textTheme.bodySmall?.copyWith(color: colors.inkMuted);
    return ChapterCard(
      key: ValueKey('series-book-${work.id ?? work.ref.externalId}'),
      padding: const EdgeInsets.all(ChapterSpacing.md),
      onTap: () => unawaited(context.push(AppRoutes.book(workKeyOf(work)))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MarkedCover(
            data: BookCardData(title: work.title, mark: mark?.$1),
            width: 76,
            cover: BookCover(
              title: work.title,
              author: work.authors.firstOrNull,
              imageUrl: cover,
              width: 76,
            ),
          ),
          const SizedBox(width: ChapterSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null)
                  Text(
                    // A novella in the reading order says so beside its number.
                    entry.isPrimary || entry.partNumber != null
                        ? l10n.seriesBookNumber(label)
                        : '${l10n.seriesBookNumber(label)} · ${l10n.seriesNovella}',
                    style: context.textTheme.labelMedium?.copyWith(color: colors.highlight),
                  ),
                Text(
                  work.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleMedium,
                ),
                if (facts.isNotEmpty) Text(facts.join(' · '), style: muted),
                // A novella held in a collection says which (Shadow Me in Find Me).
                if (entry.collectedInTitles.isNotEmpty)
                  Text(
                    l10n.seriesCollectedIn(entry.collectedInTitles.join(', ')),
                    key: ValueKey('series-collected-${work.id}'),
                    style: muted,
                  ),
                if (entry.editions.isNotEmpty) ...[
                  const SizedBox(height: ChapterSpacing.xs),
                  Semantics(
                    label: l10n.seriesEditions,
                    container: true,
                    child: Wrap(
                      key: ValueKey('series-editions-${work.id}'),
                      spacing: ChapterSpacing.xs,
                      runSpacing: ChapterSpacing.xs,
                      children: [for (final e in entry.editions) _EditionChip(edition: e)],
                    ),
                  ),
                ],
                if (_nonEmpty(work.description) case final blurb?) ...[
                  const SizedBox(height: ChapterSpacing.xs),
                  Text(
                    blurb,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodySmall,
                  ),
                ],
                if (coming || mark != null) ...[
                  const SizedBox(height: ChapterSpacing.sm),
                  Wrap(
                    spacing: ChapterSpacing.xs,
                    runSpacing: ChapterSpacing.xs,
                    children: [
                      if (coming)
                        ChapterPill(
                          icon: Icons.schedule,
                          tone: ChapterPillTone.highlight,
                          label: l10n.seriesComing(released),
                        ),
                      if (mark case (_, final status))
                        ChapterPill(tone: ChapterPillTone.accent, label: status),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.inkMuted),
        ],
      ),
    );
  }
}

/// An edition of a series' book as a pill; tapping it shows its cover,
/// title, ISBN or ASIN and format.
class _EditionChip extends StatelessWidget {
  const _EditionChip({required this.edition});

  final SeriesEdition edition;

  @override
  Widget build(BuildContext context) {
    final year = edition.publishedDate != null && edition.publishedDate!.length >= 4
        ? edition.publishedDate!.substring(0, 4)
        : null;
    final label = [editionFormatName(edition.format), ?year].join(' · ');
    return Semantics(
      button: true,
      child: InkWell(
        key: ValueKey('series-edition-${edition.id}'),
        borderRadius: BorderRadius.circular(ChapterRadius.pill),
        onTap: () => unawaited(
          showChapterSheet<void>(
            context: context,
            builder: (_) => SeriesEditionDetails(edition: edition),
          ),
        ),
        child: ChapterPill(label: label),
      ),
    );
  }
}

/// An edition's cover, title, format, ISBN or ASIN and date.
class SeriesEditionDetails extends StatelessWidget {
  const SeriesEditionDetails({required this.edition, super.key});

  final SeriesEdition edition;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.chapterColors;
    final muted = context.textTheme.bodyMedium?.copyWith(color: colors.inkMuted);
    final isbn = edition.isbn13 ?? edition.isbn10;
    final published = formatPublishedDate(
      edition.publishedDate,
      Localizations.localeOf(context).toLanguageTag(),
    );
    return Row(
      key: const ValueKey('series-edition-details'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookCover(
          title: edition.title,
          imageUrl: edition.coverUrl,
          width: 72,
          // Audiobook art is square: not cropped to a book's shape.
          square: isAudioFormat(edition.format),
        ),
        const SizedBox(width: ChapterSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(edition.title, style: context.textTheme.titleMedium),
              Text(editionFormatName(edition.format), style: muted),
              const SizedBox(height: ChapterSpacing.xs),
              if (isbn != null) SelectableText(l10n.seriesEditionIsbn(isbn)),
              if (edition.asin case final asin?) SelectableText(l10n.seriesEditionAsin(asin)),
              if (published != null) Text(published, style: muted),
            ],
          ),
        ),
      ],
    );
  }
}

/// The series page while it loads: the header card with its fanned covers,
/// progress, then the reading order.
class _SeriesSkeleton extends StatelessWidget {
  const _SeriesSkeleton();

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    final colors = context.chapterColors;
    const gap = SizedBox(height: ChapterSpacing.lg);
    return SkeletonScreen(
      label: AppLocalizations.of(context).loading,
      padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
      children: [
        ChapterCard(
          color: colors.highlightSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                height: _Header._cover / ChapterSizes.coverAspectRatio,
                child: Center(child: LoadingSkeleton.cover(width: _Header._cover)),
              ),
              const SizedBox(height: ChapterSpacing.lg),
              SkeletonText(style: text.displayMedium, widthFactor: 0.7),
              const SizedBox(height: ChapterSpacing.xs),
              SkeletonText(style: text.titleMedium, widthFactor: 0.4),
              const SizedBox(height: ChapterSpacing.md),
              const Wrap(
                spacing: ChapterSpacing.sm,
                runSpacing: ChapterSpacing.sm,
                children: [SkeletonPill(), SkeletonPill(width: 88), SkeletonPill(width: 96)],
              ),
            ],
          ),
        ),
        gap,
        ChapterCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonText(style: text.titleMedium, widthFactor: 0.4),
              const SizedBox(height: ChapterSpacing.sm),
              const LoadingSkeleton(height: 6, radius: ChapterRadius.pill),
              const SizedBox(height: ChapterSpacing.md),
              const SkeletonButton(),
            ],
          ),
        ),
        gap,
        const SkeletonSectionHeader(width: 160, subtitle: true),
        for (var i = 0; i < 3; i++) ...[
          gap,
          ChapterCard(
            padding: const EdgeInsets.all(ChapterSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LoadingSkeleton.cover(width: 76),
                const SizedBox(width: ChapterSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonText(style: text.labelMedium, width: 48),
                      SkeletonText(style: text.titleMedium, widthFactor: 0.8),
                      SkeletonText(style: text.bodySmall, widthFactor: 0.5),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
