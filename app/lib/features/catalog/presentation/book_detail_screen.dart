import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/refresh.dart';
import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/error/failure.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../admin/presentation/admin_providers.dart';
import '../../admin/presentation/admin_screens.dart';
import '../../admin/presentation/chapter_widgets.dart' show AuthorPhoto;
import '../../library/domain/isbn_editions.dart';
import '../../library/domain/library_models.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_sheets.dart';
import '../../library/presentation/progress_format.dart';
import '../../notes/presentation/book_notes_section.dart';
import '../../shelves/presentation/shelf_sheets.dart';
import '../../wishlist/presentation/wishlist_widgets.dart';
import '../domain/book_language.dart';
import '../domain/catalog_models.dart';
import '../domain/series_titles.dart';
import 'catalog_detail_providers.dart';
import 'catalog_error.dart';
import 'cover_palette.dart';
import 'rich_text_view.dart';
import 'search_controller.dart';

/// Book (work) detail: cover, titles, clickable authors and series,
/// description, publication details and editions (brief §4).
/// [LibrarySection] adds the user's shelf, edition and progress (Phase 4);
/// rating and notes come last.
class BookDetailScreen extends ConsumerWidget {
  const BookDetailScreen({required this.workKey, this.editionId, this.isbn, super.key});

  /// `id:<uuid>` or `ref:<provider>:<externalId>`.
  final String workKey;

  /// The edition to show, when the reader arrived at a specific one.
  final String? editionId;

  /// The ISBN the reader scanned or searched for.
  final String? isbn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final work = ref.watch(workDetailProvider(workKey));
    // The catalogue may have corrected an edition's length since the reader
    // added it: their copies follow, so progress uses the new total.
    ref.listen(workDetailProvider(workKey), (_, next) {
      final w = next.value;
      final id = w?.id;
      if (w == null || id == null || w.chapter == ChapterMatch.missing) return;
      unawaited(ref.read(libraryRepositoryProvider).refreshEditionLengths(id, editionLengths(w)));
    });
    return work.when(
      data: (w) => _WorkPage(work: w, workKey: workKey, editionId: editionId, isbn: isbn),
      loading: () => Scaffold(appBar: AppBar(), body: const _DetailSkeleton()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(
          message: catalogErrorMessage(l10n, error),
          retryLabel: error is NotFoundFailure ? null : l10n.retry,
          onRetry: () => ref.invalidate(workDetailProvider(workKey)),
        ),
      ),
    );
  }
}

/// The book page and its app bar, which picks up the title once the big one
/// has scrolled out of sight.
class _WorkPage extends ConsumerStatefulWidget {
  const _WorkPage({required this.work, required this.workKey, this.editionId, this.isbn});

  final CatalogWork work;

  /// Its key in [workDetailProvider], for pull to refresh.
  final String workKey;
  final String? editionId;
  final String? isbn;

  @override
  ConsumerState<_WorkPage> createState() => _WorkPageState();
}

class _WorkPageState extends ConsumerState<_WorkPage> {
  final _scroll = ScrollController();
  final _titleKey = GlobalKey();
  bool _titleOffScreen = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_update);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // After the frame: scrolling back rebuilds the title only once it's laid out.
  void _update() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final box = _titleKey.currentContext?.findRenderObject() as RenderBox?;
    final barBottom = MediaQuery.paddingOf(context).top + kToolbarHeight;
    // The list drops rows far off screen, so no title here means it's gone.
    final offScreen = box == null || box.localToGlobal(Offset(0, box.size.height)).dy <= barBottom;
    if (offScreen != _titleOffScreen) setState(() => _titleOffScreen = offScreen);
  });

  @override
  Widget build(BuildContext context) {
    final edition = _chosenEdition(
      ref,
      widget.work,
      editionId: widget.editionId,
      isbn: widget.isbn,
    ).chosen;
    final shown = edition?.coverUrl;
    final work = widget.work.inEdition(edition ?? _editionAtFirst(widget.work));
    return CoverThemed(
      // The cover shown at the top of the page sets the colours of all of it.
      coverUrl: shown ?? widget.work.coverUrl,
      child: Scaffold(
        appBar: AppBar(
          title: _titleOffScreen
              ? Text(work.title, maxLines: 1, overflow: TextOverflow.ellipsis)
              : null,
          actions: [_BookActions(work: work, coverUrl: shown)],
        ),
        body: RefreshEverything(
          reload: () => ref.read(workDetailProvider(widget.workKey).future),
          child: _WorkView(
            work: work,
            editionId: widget.editionId,
            isbn: widget.isbn,
            scrollController: _scroll,
            titleKey: _titleKey,
          ),
        ),
      ),
    );
  }
}

/// The edition the page shows: the copy the reader has, then the ISBN they
/// scanned or searched for, then the edition they tapped. `null` leaves it to
/// a sensible default. Also returns the reader's own editions.
({CatalogEdition? chosen, List<UserEdition> mine}) _chosenEdition(
  WidgetRef ref,
  CatalogWork work, {
  String? editionId,
  String? isbn,
}) {
  CatalogEdition? edition(String? id) => work.editions.where((e) => e.id == id).firstOrNull;
  final entry = ref.watch(libraryEntryProvider(work.id)).value;
  // A removed book keeps its record, but isn't one the reader has any more.
  final mine = entry == null
      ? const <UserEdition>[]
      : (ref.watch(userEditionsProvider(work.id)).value ?? const <UserEdition>[]);
  final active = mine.where((e) => e.editionId == entry?.activeEditionId).firstOrNull;
  final chosen =
      (active == null
          ? null
          : work.chapterId != null
          ? editionFromChapter(active, work)
          : editionFromUser(active, catalog: edition(active.editionId))) ??
      (isbn == null ? null : editionForIsbn(work, isbn)) ??
      edition(editionId);
  return (chosen: chosen, mine: mine);
}

/// The edition described when none was chosen: the one with the cover the
/// reader tapped, else the default.
CatalogEdition? _editionAtFirst(CatalogWork work) {
  final fallback = work.defaultEdition;
  return fallback?.coverUrl == work.coverUrl
      ? fallback
      : work.editions.where((e) => e.coverUrl == work.coverUrl).firstOrNull ?? fallback;
}

/// The width of a square (audiobook) cover in the header: about the area of
/// the 176-wide portrait cover.
const double _squareCoverWidth = 216;

/// [BookGridCard]'s default cover width, as Your editions shows them.
const double _editionCoverWidth = 104;

class _WorkView extends ConsumerWidget {
  const _WorkView({
    required this.work,
    required this.scrollController,
    required this.titleKey,
    this.editionId,
    this.isbn,
  });

  final CatalogWork work;
  final String? editionId;
  final String? isbn;
  final ScrollController scrollController;
  final GlobalKey titleKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (:chosen, :mine) = _chosenEdition(ref, work, editionId: editionId, isbn: isbn);
    final entry = ref.watch(libraryEntryProvider(work.id)).value;
    final readOnly = work.chapter == ChapterMatch.missing;
    final edition = chosen ?? _editionAtFirst(work);
    final owned = mine.where((e) => e.owned).toList();
    // An audiobook has a length, not the pages of another edition.
    final isAudio = edition != null && isAudioFormat(edition.format);
    final pages = isAudio ? null : edition?.pageCount ?? work.pageCount;
    final length = isAudio ? edition.audioDurationSec : null;
    final series = work.series.firstOrNull;
    final author = work.authors.where((a) => a.id != null).firstOrNull;
    // The edition the page describes, so the badge and Published always agree.
    // A date the catalog got wrong (year 0027) counts as no date at all.
    final published = [
      edition?.publishedDate,
      work.firstPublishedDate,
    ].where(isUsablePublishedDate).firstOrNull;
    final year = [
      work.firstPublishedDate,
      published,
    ].map(publishedStart).nonNulls.firstOrNull?.year;
    final releaseStart = publishedStart(published);
    // Only in the book's language: providers sometimes store a translation's.
    final subtitle = work.subtitle?.trim();
    final showSubtitle =
        subtitle != null &&
        subtitle.isNotEmpty &&
        subtitleMatchesLanguage(subtitle, edition?.language ?? work.language);
    final unreleased = releaseStart != null && releaseStart.isAfter(ref.watch(clockProvider).now());

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(
        ChapterSpacing.gutter,
        0,
        ChapterSpacing.gutter,
        ChapterSpacing.xxxl,
      ),
      children: [
        Center(
          child: Builder(
            builder: (context) {
              final url = chosen?.coverUrl ?? work.coverUrl;
              final square = coverIsSquare(work, format: edition?.format, url: url);
              return BookCover(
                key: Key(square ? 'book-cover-square' : 'book-cover-portrait'),
                title: work.title,
                author: work.authors.firstOrNull?.name,
                imageUrl: url,
                // About the same area as the 176 × 264 portrait cover, so the
                // header keeps its weight and the title stays where it was.
                width: square ? _squareCoverWidth : 176,
                square: square,
              );
            },
          ),
        ),
        const SizedBox(height: ChapterSpacing.xl),
        Semantics(
          header: true,
          child: Text(
            key: titleKey,
            work.title,
            textAlign: TextAlign.center,
            style: context.textTheme.displayMedium,
          ),
        ),
        if (showSubtitle)
          Padding(
            padding: const EdgeInsets.only(top: ChapterSpacing.xs),
            child: Text(
              key: const Key('book-subtitle'),
              subtitle,
              textAlign: TextAlign.center,
              style: context.textTheme.headlineSmall?.copyWith(
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w400,
                color: context.chapterColors.inkMuted,
              ),
            ),
          ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: ChapterSpacing.sm,
          children: [
            for (final author in work.authors)
              _LinkText(
                text: author.name,
                onTap: author.id == null || readOnly
                    ? null
                    : () => context.push(AppRoutes.author('id:${author.id}')),
              ),
          ],
        ),
        if (unreleased)
          Padding(
            padding: const EdgeInsets.only(top: ChapterSpacing.sm),
            child: Center(
              child: Container(
                key: const Key('book-unreleased'),
                padding: const EdgeInsets.symmetric(
                  horizontal: ChapterSpacing.md,
                  vertical: ChapterSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(ChapterSpacing.xl),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.event_rounded,
                      size: 18,
                      color: Theme.of(context).colorScheme.onTertiaryContainer,
                    ),
                    const SizedBox(width: ChapterSpacing.xs),
                    Text(
                      l10n.bookComesOut(
                        formatPublishedDate(published, Localizations.localeOf(context).toString())!,
                      ),
                      style: context.textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (series != null)
          Center(
            child: Consumer(
              builder: (context, ref, _) => _LinkText(
                text: series.position != null
                    ? l10n.bookSeriesPosition(series.positionLabel ?? '', series.name)
                    : l10n.bookInSeries(series.name),
                muted: true,
                // Without a series page in Chapter's catalogue, search by its name.
                onTap: series.seriesId == null || readOnly
                    ? () {
                        ref.read(searchControllerProvider.notifier).submit(series.name);
                        context.push(AppRoutes.search);
                      }
                    : () => context.push(AppRoutes.series(series.seriesId!)),
              ),
            ),
          ),
        if (work.parts.isNotEmpty) Center(child: _OtherVersionsLink(work: work)),
        Text(
          [if (pages != null) l10n.bookPages(pages), if (year != null) '$year'].join(' · '),
          textAlign: TextAlign.center,
          style: context.textTheme.bodySmall,
        ),
        if (work.chapter == ChapterMatch.missing) ...[
          const SizedBox(height: ChapterSpacing.lg),
          const NotInChapterNotice(),
        ],
        if (entry == null && work.otherVersions.any((v) => v.isOn(watchShelfIds(ref)))) ...[
          const SizedBox(height: ChapterSpacing.lg),
          OtherVersionNotice(work: work),
        ],
        const SizedBox(height: ChapterSpacing.xl),
        // A book Chapter's catalogue doesn't have can be seen, not added (TD-77).
        if (readOnly)
          BuyButton(work: work, edition: edition)
        else ...[
          LibrarySection(
            work: work,
            editionId: edition?.id,
            isbn: isbn,
            besideAdd: BuyButton(work: work, edition: edition),
          ),
          if (entry == null) ...[
            const SizedBox(height: ChapterSpacing.sm),
            WishlistSection(work: work, edition: edition),
          ],
        ],
        if (work.description != null) ...[
          _Heading(l10n.bookAbout),
          ChapterCard(
            child: ExpandableText(text: work.description!, rich: work.descriptionRich),
          ),
        ],
        if (work.genres.isNotEmpty) ...[
          const SizedBox(height: ChapterSpacing.lg),
          Wrap(
            spacing: ChapterSpacing.sm,
            runSpacing: ChapterSpacing.sm,
            children: [for (final g in work.genres) Chip(label: Text(g))],
          ),
        ],
        if (work.contained.isNotEmpty)
          _LinkedBooks(
            key: const Key('book-contained'),
            heading: l10n.bookInThisBook,
            books: work.contained,
            labelOf: (i) => l10n.bookOneOf(i + 1, work.contained.length),
          ),
        if (work.collectedIn.isNotEmpty)
          _LinkedBooks(
            key: const Key('book-collected-in'),
            heading: l10n.bookAlsoIn,
            books: work.collectedIn,
            labelOf: (_) => l10n.bookCollection,
          ),
        if (series?.seriesId != null)
          _SeriesBooks(seriesId: series!.seriesId!, workIds: {work.id, ?work.chapterId}),
        if (author?.id != null) _AboutAuthor(authorId: author!.id!),
        _Heading(l10n.bookDetails),
        ChapterCard(
          child: Column(
            children: [
              _Fact(label: l10n.bookPublisher, value: edition?.publisher),
              _Fact(
                label: l10n.bookPublishedLabel,
                value: formatPublishedDate(published, Localizations.localeOf(context).toString()),
              ),
              _Fact(label: l10n.bookPagesLabel, value: pages?.toString()),
              _Fact(
                label: l10n.bookLengthLabel,
                value: length == null ? null : formatDuration(length),
              ),
              _Fact(
                label: l10n.bookAsin,
                value: edition != null && usesAsin(edition.format) ? edition.asin : null,
              ),
              _Fact(label: l10n.bookIsbn, value: edition?.isbn13 ?? edition?.isbn10),
              _Fact(
                label: l10n.bookFormat,
                value: edition == null || edition.format == 'other'
                    ? null
                    : _format(edition.format),
              ),
              _Fact(
                label: l10n.bookLanguage,
                value: languageName(edition?.language ?? work.language),
              ),
              if (work.isTranslated(edition)) ...[
                _Fact(
                  label: l10n.bookTranslatedBy,
                  value: edition!.translators.isEmpty ? null : edition.translators.join(', '),
                ),
                _Fact(label: l10n.bookOriginalTitle, value: work.originalTitle),
                _Fact(label: l10n.bookOriginalLanguage, value: languageName(work.language)),
              ],
            ],
          ),
        ),
        if (entry != null) ...[
          _Heading(l10n.bookYourEditions),
          if (owned.isNotEmpty)
            SizedBox(
              height: bookRowHeight(context),
              child: ListView.separated(
                key: const Key('owned-editions'),
                scrollDirection: Axis.horizontal,
                itemCount: owned.length,
                separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.lg),
                itemBuilder: (context, i) {
                  final e = owned[i];
                  final cover = work.chapterId != null
                      ? editionFromChapter(e, work).coverUrl
                      : e.coverUrl ?? work.coverUrl;
                  final square = coverIsSquare(work, format: e.format, url: cover);
                  return Stack(
                    key: ValueKey('owned-edition-${e.editionId}'),
                    children: [
                      BookGridCard(
                        data: BookCardData(
                          title: [_format(e.format), ?e.publisher].join(' · '),
                          author: [
                            if (e.pageCount != null) l10n.bookPages(e.pageCount!),
                            if (e.audioDurationSec != null) formatDuration(e.audioDurationSec!),
                          ].join(' · '),
                          coverUrl: cover,
                          squareCover: square,
                        ),
                      ),
                      PositionedDirectional(
                        // On the cover: a square one sits lower, on the
                        // portrait covers' bottom line.
                        top: square
                            ? _editionCoverWidth / ChapterSizes.coverAspectRatio -
                                  _editionCoverWidth
                            : 0,
                        end: 0,
                        child: IconButton.filledTonal(
                          icon: const Icon(Icons.remove),
                          tooltip: l10n.editionRemove,
                          onPressed: () async {
                            final repo = ref.read(libraryRepositoryProvider);
                            final confirmed = await showChapterConfirmDialog(
                              context: context,
                              title: l10n.editionRemove,
                              body: l10n.editionRemoveBody,
                              confirmLabel: l10n.editionRemove,
                              cancelLabel: l10n.cancel,
                              destructive: true,
                            );
                            if (confirmed) await repo.setOwned(e, owned: false);
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('add-edition'),
              icon: const Icon(Icons.add),
              label: Text(l10n.editionAdd),
              onPressed: () => showAddEditionSheet(context, work),
            ),
          ),
        ],
        if (entry != null) ...[
          BookSessions(workId: entry.workId),
          BookRatingSection(entry: entry),
          BookNotesSection(entry: entry),
        ],
      ],
    );
  }

  static String _format(String format) => switch (format) {
    'paperback' => 'Paperback',
    'hardcover' => 'Hardcover',
    'massMarket' => 'Mass market paperback',
    'ebook' => 'Ebook',
    'kindle' => 'Kindle',
    'epub' => 'EPUB',
    'audiobook' => 'Audiobook',
    'audible' => 'Audible',
    _ => 'Edition',
  };
}

/// Every book in the series, in reading order. If it can't load, it isn't shown.
class _SeriesBooks extends ConsumerWidget {
  const _SeriesBooks({required this.seriesId, required this.workIds});

  final String seriesId;

  /// This book: its id, and Chapter's when that differs.
  final Set<String> workIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final series = ref.watch(seriesDetailProvider(seriesId)).value;
    if (series == null) return const SizedBox.shrink();
    final shelf = watchShelfIds(ref);
    bool isThis(SeriesEntry e) => e.ids.any(workIds.contains);
    final entries = [
      for (final t in seriesTitles(
        series.entries,
        shelf: shelf,
        aliases: ref.watch(shelfAliasesProvider),
      ))
        // This book's own version, whichever is on the shelf.
        ...t.shown(
          shelf,
          inParts: isThis(t.single)
              ? false
              : t.parts.any(isThis)
              ? true
              : null,
        ),
    ];
    if (entries.length < 2) return const SizedBox.shrink();
    return Column(
      key: const Key('book-series-list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l10n.bookInThisSeries),
        // Sideways, so a long series doesn't push the rest of the page away.
        SizedBox(
          height: bookRowHeight(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.lg),
            itemBuilder: (context, i) =>
                _SeriesBookCard(entry: entries[i], current: isThis(entries[i])),
          ),
        ),
      ],
    );
  }
}

/// One book in the row. A book in the library shows the reader's own edition.
class _SeriesBookCard extends ConsumerWidget {
  const _SeriesBookCard({required this.entry, required this.current});

  final SeriesEntry entry;
  final bool current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final work = entry.work;
    // Chapter's id is on the shelf only as an alias when the reader's copy
    // is saved under an older id: look the copy up under the shelf's id.
    final shelfId = work.id == null ? null : ref.watch(shelfAliasesProvider)[work.id] ?? work.id;
    final owned = shelfId == null ? null : ref.watch(libraryEntryProvider(shelfId)).value;
    final label = entry.positionLabel;
    return BookGridCard(
      data: BookCardData(
        title: work.title,
        author: current
            ? l10n.bookThisBook
            : label == null
            ? l10n.seriesNovella
            : l10n.seriesBookNumber(label),
        coverUrl: owned?.book.coverUrl ?? work.coverUrl,
        mark: libraryMarkOf(owned?.status),
        markLabel: libraryMarkOf(owned?.status) == null ? null : statusLabel(l10n, owned!.status),
      ),
      onTap: current ? null : () => context.push(AppRoutes.book(workKeyOf(work))),
    );
  }
}

/// Opens the book as it's published otherwise: the single volume from a
/// part, the parts from the single volume.
class _OtherVersionsLink extends StatelessWidget {
  const _OtherVersionsLink({required this.work});

  final CatalogWork work;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final part = work.partNumber;
    final single = work.single;
    void open(BookVersion v) => unawaited(context.push(AppRoutes.book('id:${v.workId}')));
    if (part != null && single != null && single.hasEditions) {
      return _LinkText(text: l10n.bookAlsoSingle, onTap: () => open(single));
    }
    return _LinkText(
      text: part == null
          ? l10n.bookAlsoInParts(work.parts.length)
          : l10n.bookPartOfParts(part, work.parts.length),
      onTap: () async {
        final picked = await showChapterSheet<BookVersion>(
          context: context,
          title: l10n.bookPartsTitle,
          builder: (sheet) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final v in work.parts)
                ListTile(
                  key: ValueKey('book-part-${v.chapterId}'),
                  contentPadding: EdgeInsets.zero,
                  leading: BookCover(title: v.title, imageUrl: v.coverUrl, width: 40),
                  title: Text(v.title),
                  subtitle: v.number == part
                      ? Text(l10n.bookThisBook)
                      : Text(l10n.bookPart(v.number ?? 1)),
                  enabled: v.number != part,
                  onTap: () => Navigator.of(sheet).pop(v),
                ),
            ],
          ),
        );
        if (picked != null && context.mounted) open(picked);
      },
    );
  }
}

/// A row of books linked to this one, like the series row: the books a
/// collection holds (Bound and Unbound holds Bound and Unbound), or the
/// collections holding this book. Each shows the reader's own copy and its
/// library state, and opens its page.
class _LinkedBooks extends ConsumerWidget {
  const _LinkedBooks({
    super.key,
    required this.heading,
    required this.books,
    required this.labelOf,
  });

  final String heading;
  final List<BookVersion> books;

  /// The line under the title of the book at index i.
  final String Function(int i) labelOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(heading),
        SizedBox(
          height: bookRowHeight(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: books.length,
            separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.lg),
            itemBuilder: (context, i) => _LinkedBookCard(book: books[i], label: labelOf(i)),
          ),
        ),
      ],
    );
  }
}

class _LinkedBookCard extends ConsumerWidget {
  const _LinkedBookCard({required this.book, required this.label});

  final BookVersion book;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // The shelf may know the book by an older id than Chapter's.
    final aliases = ref.watch(shelfAliasesProvider);
    final shelfId = aliases[book.chapterId] ?? aliases[book.workId] ?? book.workId;
    final owned = ref.watch(libraryEntryProvider(shelfId)).value;
    final mark = libraryMarkOf(owned?.status);
    return BookGridCard(
      key: ValueKey('book-linked-${book.chapterId}'),
      data: BookCardData(
        title: book.title,
        author: label,
        coverUrl: owned?.book.coverUrl ?? book.coverUrl,
        mark: mark,
        markLabel: mark == null ? null : statusLabel(l10n, owned!.status),
      ),
      onTap: () => context.push(AppRoutes.book('id:${book.workId}')),
    );
  }
}

/// The first credited author's biography. If it can't load, it isn't shown.
class _AboutAuthor extends ConsumerWidget {
  const _AboutAuthor({required this.authorId});

  final String authorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final key = 'id:$authorId';
    final author = ref.watch(authorDetailProvider(key)).value;
    if (author == null) return const SizedBox.shrink();
    // Large text leaves no room for the name beside it: it goes below instead.
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;
    final view = TextButton(
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: () => context.push(AppRoutes.author(key)),
      child: Text(l10n.bookViewAuthor),
    );
    return Column(
      key: const Key('book-about-author'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l10n.bookAboutAuthor),
        ChapterCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: AuthorPhoto(url: author.photoUrl, name: author.name, radius: 24),
                  ),
                  const SizedBox(width: ChapterSpacing.md),
                  Expanded(child: Text(author.name, style: context.textTheme.headlineSmall)),
                  if (!largeText) ...[const SizedBox(width: ChapterSpacing.sm), view],
                ],
              ),
              const SizedBox(height: ChapterSpacing.sm),
              if (author.bio == null)
                Text(l10n.authorNoBio, style: context.textTheme.bodyMedium)
              else
                ExpandableText(text: author.bio!, rich: author.bioRich),
              if (largeText) view,
            ],
          ),
        ),
      ],
    );
  }
}

class _LinkText extends StatelessWidget {
  const _LinkText({required this.text, this.onTap, this.muted = false});

  final String text;
  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = context.chapterColors;
    final style = context.textTheme.titleMedium?.copyWith(
      color: onTap == null ? (muted ? colors.inkMuted : colors.ink) : colors.accent,
      fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
    );
    if (onTap == null) return Text(text, style: style);
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ChapterRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ChapterSizes.minTouchTarget),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            child: Text(text, style: style),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: ChapterSpacing.xl, bottom: ChapterSpacing.sm),
    child: Semantics(header: true, child: Text(text, style: context.textTheme.headlineMedium)),
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 112, child: Text(label, style: context.textTheme.bodySmall)),
          Expanded(child: Text(value!, style: context.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    Widget centred(TextStyle? style, double width) => Center(
      child: SkeletonText(style: style, width: width),
    );
    // Laid out like the page itself: cover, title, author, pages and year,
    // Buy and Add to library, the wishlist, then About.
    return SkeletonScreen(
      label: AppLocalizations.of(context).loading,
      padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
      children: [
        const Center(child: LoadingSkeleton.cover(width: 176)),
        const SizedBox(height: ChapterSpacing.xl),
        centred(text.displayMedium, 240),
        // The author is a link, as tall as a tap target.
        SizedBox(height: ChapterSizes.minTouchTarget, child: centred(text.titleMedium, 140)),
        centred(text.bodySmall, 110),
        const SizedBox(height: ChapterSpacing.xl),
        const Row(
          children: [
            Expanded(child: SkeletonButton()),
            SizedBox(width: ChapterSpacing.sm),
            Expanded(child: SkeletonButton()),
          ],
        ),
        const SizedBox(height: ChapterSpacing.sm),
        SizedBox(height: ChapterSizes.minTouchTarget, child: centred(text.labelLarge, 150)),
        Padding(
          padding: const EdgeInsets.only(top: ChapterSpacing.xl, bottom: ChapterSpacing.sm),
          child: SkeletonText(style: text.headlineMedium, width: 120),
        ),
        ChapterCard(child: SkeletonText(style: text.bodyLarge, lines: 6)),
      ],
    );
  }
}

/// `(year, month, day)` from a catalog date, `2016`, `2016-03` or
/// `2016-03-12` (an ISO time may follow), with month and day `null` when not
/// given. `null` for anything else, including impossible days like 29 Feb 2027
/// and years before printing (a catalog typo such as 0027).
(int, int?, int?)? _parsePublished(String? raw) {
  final m = RegExp(
    r'^(\d{4})(?:-(\d{2})(?:-(\d{2})'
    r'(?:T(\d{2}):(\d{2})(?::(\d{2})(?:\.\d+)?)?(Z|[+-](\d{2}):?(\d{2}))?)?)?)?$',
  ).firstMatch(raw?.trim() ?? '');
  if (m == null) return null;
  // A time, when given, must be real: hours 0-23, minutes and seconds 0-59,
  // and a zone offset of at most 14:00 (so not +14:30).
  int? n(int g) => int.tryParse(m.group(g) ?? '');
  if ((n(4) ?? 0) > 23 || (n(5) ?? 0) > 59 || (n(6) ?? 0) > 59) return null;
  final offsetMinutes = (n(8) ?? 0) * 60 + (n(9) ?? 0);
  if ((n(9) ?? 0) > 59 || offsetMinutes > 14 * 60) return null;
  final year = int.parse(m.group(1)!);
  // Printed books start in the 1450s; anything earlier is a typo (0027 for 2027).
  if (year < 1450) return null;
  final month = int.tryParse(m.group(2) ?? '');
  final day = int.tryParse(m.group(3) ?? '');
  if (month != null && (month < 1 || month > 12)) return null;
  if (month != null && day != null) {
    final d = DateTime(year, month, day);
    if (d.year != year || d.month != month || d.day != day) return null;
  }
  return (year, month, day);
}

/// Whether a catalog date is worth showing: not blank, and not a year from
/// before printing (a typo such as `0027-02-12` for 2027).
bool isUsablePublishedDate(String? raw) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return false;
  final year = int.tryParse(RegExp(r'^\d{4}').firstMatch(text)?.group(0) ?? '');
  return year == null || year >= 1450;
}

/// "12 Mar 2016" from the catalog's `2016-03-12`; "Mar 2016" or "2016" when
/// that's all it knows. Other text is shown as given; impossible years not
/// at all.
String? formatPublishedDate(String? raw, [String? locale]) {
  if (!isUsablePublishedDate(raw)) return null;
  final parsed = _parsePublished(raw);
  if (parsed == null) return raw!.trim();
  final (year, month, day) = parsed;
  if (month == null) return '$year';
  if (day == null) return DateFormat('MMM yyyy', locale).format(DateTime(year, month));
  return DateFormat('d MMM yyyy', locale).format(DateTime(year, month, day));
}

/// The first day a book could be out: `2027-03-12`, the 1st of `2027-03`, or
/// 1 January for `2027`. `null` when there's no date to read.
DateTime? publishedStart(String? raw) {
  final parsed = _parsePublished(raw);
  if (parsed == null) return null;
  final (year, month, day) = parsed;
  return DateTime(year, month ?? 1, day ?? 1);
}

/// For an admin using Chapter's catalogue: this book isn't in it.
class NotInChapterNotice extends StatelessWidget {
  const NotInChapterNotice({super.key});

  @override
  Widget build(BuildContext context) => _Notice(
    key: const Key('not-in-chapter'),
    icon: Icons.warning_amber_rounded,
    text: AppLocalizations.of(context).bookNotInChapter,
  );
}

/// The reader has [work]'s story as it's published otherwise: the single
/// volume of a part, or the other way round.
class OtherVersionNotice extends StatelessWidget {
  const OtherVersionNotice({required this.work, super.key});

  final CatalogWork work;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Notice(
      key: const Key('have-other-version'),
      icon: Icons.info_outline_rounded,
      text: work.partNumber == null ? l10n.bookHaveParts : l10n.bookHaveSingle,
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(ChapterSpacing.md),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(ChapterRadius.md),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.onTertiaryContainer),
          const SizedBox(width: ChapterSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: context.textTheme.bodySmall?.copyWith(color: scheme.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// The heart, for a book in the library, and the ⋮ menu: the reader's copy,
/// Report a problem, and the catalog tools for admins. Books added by hand
/// aren't in the catalog, so they can't be reported or edited there.
class _BookActions extends ConsumerWidget {
  const _BookActions({required this.work, required this.coverUrl});

  final CatalogWork work;

  /// The cover on screen, marked as the current one in Change cover.
  final String? coverUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entry = ref.watch(libraryEntryProvider(work.id)).value;
    final inCatalog = bookIdFrom(work.id) != null;
    // A book of Chapter's own is edited there; reports and merging are for
    // the existing catalogue.
    final own = work.chapter == ChapterMatch.own;
    final reportable = inCatalog && !own;
    final isAdmin = inCatalog && (ref.watch(isAdminProvider).value ?? false);
    final library = entry == null ? null : _libraryItems(context, ref, l10n, entry);
    if (library == null && !reportable && !isAdmin) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (entry != null)
          IconButton(
            tooltip: entry.isFavorite ? l10n.libraryUnfavorite : l10n.libraryFavorite,
            icon: Icon(entry.isFavorite ? Icons.favorite : Icons.favorite_border),
            onPressed: () => unawaited(
              ref
                  .read(libraryRepositoryProvider)
                  .setFavorite(entry.workId, favorite: !entry.isFavorite),
            ),
          ),
        PopupMenuButton<VoidCallback>(
          key: const Key('book-menu'),
          onSelected: (run) => run(),
          itemBuilder: (_) => [
            ...?library,
            if (library != null && reportable) const PopupMenuDivider(),
            if (reportable)
              PopupMenuItem(
                key: const Key('report-problem'),
                value: () => unawaited(showReportIssueSheet(context, ref, work)),
                child: Text(l10n.reportTitle),
              ),
            if (isAdmin) ...[
              if (library != null || reportable) const PopupMenuDivider(),
              PopupMenuItem(
                key: const Key('admin-edit-book'),
                value: () => unawaited(
                  context.push(
                    own
                        ? AppRoutes.adminChapterBook(work.chapterId ?? work.id)
                        : AppRoutes.adminBook(workId: work.id),
                  ),
                ),
                child: Text(l10n.adminEditBook),
              ),
              if (!own)
                PopupMenuItem(
                  key: const Key('admin-merge-into'),
                  value: () => unawaited(context.push(AppRoutes.adminMerge(keepId: work.id))),
                  child: Text(l10n.adminMergeInto),
                ),
              PopupMenuItem(
                key: const Key('admin-copy-id'),
                value: () => unawaited(_copyId(context, l10n)),
                child: Text(l10n.adminCopyId),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// What the reader can do with their own copy.
  List<PopupMenuEntry<VoidCallback>> _libraryItems(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    LibraryEntry entry,
  ) {
    final editions = ref.watch(userEditionsProvider(work.id)).value ?? const <UserEdition>[];
    final active = editions.where((e) => e.editionId == entry.activeEditionId).firstOrNull;
    final catalog = work.editions.where((e) => e.id == entry.activeEditionId).firstOrNull;
    // The copy whose cover the reader can change: their active edition.
    final yours = active ?? (catalog == null ? null : userEditionOf(catalog));
    final typedAudio = typedAudiobookEditions(editions, work);
    final audio =
        typedAudio.where((e) => e.editionId == entry.activeEditionId).firstOrNull ??
        typedAudio.firstOrNull;
    return [
      // Chapter's cover is shown instead of a chosen one.
      if (yours != null && work.chapterId == null)
        PopupMenuItem(
          key: const Key('book-change-cover'),
          value: () => unawaited(
            showChooseCoverSheet(
              context,
              ref,
              work: work,
              edition: yours,
              current: entry.book.coverUrl ?? coverUrl,
            ),
          ),
          child: Text(l10n.bookChangeCover),
        ),
      if (editionChoices(work, editions, activeEditionId: entry.activeEditionId).length > 1)
        PopupMenuItem(
          value: () => unawaited(showEditionPicker(context, ref, work, entry)),
          child: Text(l10n.libraryChangeEdition),
        ),
      if (active != null)
        PopupMenuItem(
          value: () => unawaited(showEditionDetailsSheet(context, active)),
          child: Text(l10n.editionDetails),
        ),
      if (audio != null)
        PopupMenuItem(
          value: () => unawaited(showAudiobookSheet(context, ref, entry, audio)),
          child: Text(l10n.audioEditEdition),
        ),
      PopupMenuItem(
        value: () => unawaited(showAddToShelfSheet(context, entry)),
        child: Text(l10n.shelfAddTo),
      ),
    ];
  }

  Future<void> _copyId(BuildContext context, AppLocalizations l10n) async {
    await Clipboard.setData(ClipboardData(text: work.id));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminIdCopied)));
  }
}
