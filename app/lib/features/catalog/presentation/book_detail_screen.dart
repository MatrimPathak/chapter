import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/error/failure.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../admin/presentation/admin_providers.dart';
import '../../admin/presentation/admin_screens.dart';
import '../../library/domain/isbn_editions.dart';
import '../../library/domain/library_models.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_sheets.dart';
import '../../library/presentation/progress_format.dart';
import '../../notes/presentation/book_notes_section.dart';
import '../../wishlist/presentation/wishlist_widgets.dart';
import '../domain/book_language.dart';
import '../domain/catalog_models.dart';
import 'catalog_detail_providers.dart';
import 'catalog_error.dart';
import 'cover_palette.dart';
import 'search_controller.dart';

/// Book (work) detail: cover, titles, clickable authors and series,
/// description, publication details and editions (brief §4).
/// [LibrarySection] adds the user's shelf, edition and progress (Phase 4);
/// rating and notes join in Phases 5–6.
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
    return work.when(
      data: (w) => _WorkPage(work: w, editionId: editionId, isbn: isbn),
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
  const _WorkPage({required this.work, this.editionId, this.isbn});

  final CatalogWork work;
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
  Widget build(BuildContext context) => CoverThemed(
    // The cover shown at the top of the page sets the colours of all of it.
    coverUrl:
        _chosenEdition(
          ref,
          widget.work,
          editionId: widget.editionId,
          isbn: widget.isbn,
        ).chosen?.coverUrl ??
        widget.work.coverUrl,
    child: Scaffold(
      appBar: AppBar(
        title: _titleOffScreen
            ? Text(widget.work.title, maxLines: 1, overflow: TextOverflow.ellipsis)
            : null,
        actions: [BookLibraryActions(work: widget.work)],
      ),
      body: _WorkView(
        work: widget.work,
        editionId: widget.editionId,
        isbn: widget.isbn,
        scrollController: _scroll,
        titleKey: _titleKey,
      ),
    ),
  );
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
      (active == null ? null : editionFromUser(active, catalog: edition(active.editionId))) ??
      (isbn == null ? null : editionForIsbn(work, isbn)) ??
      edition(editionId);
  return (chosen: chosen, mine: mine);
}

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
    final fallback = work.defaultEdition;
    // Nothing chosen: keep the cover the reader tapped, and describe that edition.
    final edition =
        chosen ??
        (fallback?.coverUrl == work.coverUrl
            ? fallback
            : work.editions.where((e) => e.coverUrl == work.coverUrl).firstOrNull ?? fallback);
    final owned = mine.where((e) => e.owned).toList();
    // The copy whose cover the reader can change: their active edition.
    final active = mine.where((e) => e.editionId == entry?.activeEditionId).firstOrNull;
    final activeCatalog = work.editions.where((e) => e.id == entry?.activeEditionId).firstOrNull;
    final yours = active ?? (activeCatalog == null ? null : userEditionOf(activeCatalog));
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
          child: BookCover(
            title: work.title,
            author: work.authors.firstOrNull?.name,
            imageUrl: chosen?.coverUrl ?? work.coverUrl,
            width: 176,
          ),
        ),
        // The reader's copy: they can pick the cover that matches it.
        if (entry != null && yours != null)
          Center(
            child: TextButton(
              key: const Key('book-change-cover'),
              onPressed: () => unawaited(
                showChooseCoverSheet(
                  context,
                  ref,
                  work: work,
                  edition: yours,
                  current: entry.book.coverUrl ?? chosen?.coverUrl,
                ),
              ),
              child: Text(l10n.bookChangeCover),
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
                onTap: author.id == null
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
                // Without a series page (no Hardcover), search by its name.
                onTap: series.seriesId == null
                    ? () {
                        ref.read(searchControllerProvider.notifier).submit(series.name);
                        context.push(AppRoutes.search);
                      }
                    : () => context.push(AppRoutes.series(series.seriesId!)),
              ),
            ),
          ),
        Text(
          [
            if ((edition?.pageCount ?? work.pageCount) != null)
              l10n.bookPages((edition?.pageCount ?? work.pageCount)!),
            if (year != null) '$year',
          ].join(' · '),
          textAlign: TextAlign.center,
          style: context.textTheme.bodySmall,
        ),
        const SizedBox(height: ChapterSpacing.xl),
        LibrarySection(
          work: work,
          editionId: edition?.id,
          isbn: isbn,
          besideAdd: BuyButton(work: work, edition: edition),
        ),
        const SizedBox(height: ChapterSpacing.sm),
        WishlistSection(
          work: work,
          edition: edition,
          besideAdd: bookIdFrom(work.id) == null ? null : _ReportButton(work: work),
        ),
        _CatalogTools(work: work),
        if (work.description != null) ...[
          _Heading(l10n.bookAbout),
          ChapterCard(child: _ExpandableText(text: work.description!)),
        ],
        if (work.genres.isNotEmpty) ...[
          const SizedBox(height: ChapterSpacing.lg),
          Wrap(
            spacing: ChapterSpacing.sm,
            runSpacing: ChapterSpacing.sm,
            children: [for (final g in work.genres) Chip(label: Text(g))],
          ),
        ],
        if (series?.seriesId != null) _SeriesBooks(seriesId: series!.seriesId!, workId: work.id),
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
                          coverUrl: e.coverUrl ?? work.coverUrl,
                        ),
                      ),
                      PositionedDirectional(
                        top: 0,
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
        if (entry != null) BookRatingSection(entry: entry),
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
  const _SeriesBooks({required this.seriesId, required this.workId});

  final String seriesId;
  final String workId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final series = ref.watch(seriesDetailProvider(seriesId)).value;
    if (series == null || series.entries.length < 2) return const SizedBox.shrink();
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
            itemCount: series.entries.length,
            separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.lg),
            itemBuilder: (context, i) => _SeriesBookCard(
              entry: series.entries[i],
              current: series.entries[i].work.id == workId,
            ),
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
    final owned = work.id == null ? null : ref.watch(libraryEntryProvider(work.id!)).value;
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
        mark: bookMarkOf(owned?.status),
        markLabel: owned == null ? null : statusLabel(l10n, owned.status),
      ),
      onTap: current ? null : () => context.push(AppRoutes.book(workKeyOf(work))),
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
    return Column(
      key: const Key('book-about-author'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l10n.bookAboutAuthor),
        ChapterCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(author.name, style: context.textTheme.headlineSmall),
              const SizedBox(height: ChapterSpacing.sm),
              if (author.bio == null)
                Text(l10n.authorNoBio, style: context.textTheme.bodyMedium)
              else
                _ExpandableText(text: author.bio!),
              TextButton(
                onPressed: () => context.push(AppRoutes.author(key)),
                child: Text(l10n.bookViewAuthor),
              ),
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

class _ExpandableText extends StatefulWidget {
  const _ExpandableText({required this.text});

  final String text;

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final long = widget.text.length > 360;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          style: context.textTheme.bodyLarge,
          maxLines: _expanded || !long ? null : 6,
          overflow: _expanded || !long ? null : TextOverflow.fade,
        ),
        if (long)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? l10n.bookShowLess : l10n.bookShowMore),
          ),
      ],
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).loading,
    // Laid out like the page itself: cover, title, author, pages and year,
    // the library button, then About.
    child: const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
      child: SkeletonPulse(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: LoadingSkeleton.cover(width: 176)),
            SizedBox(height: ChapterSpacing.xl),
            Center(child: LoadingSkeleton(height: 40, width: 240)),
            SizedBox(height: ChapterSpacing.sm),
            Center(child: LoadingSkeleton(width: 140)),
            SizedBox(height: ChapterSpacing.sm),
            Center(child: LoadingSkeleton(height: 12, width: 110)),
            SizedBox(height: ChapterSpacing.xl),
            LoadingSkeleton(height: ChapterSizes.minTouchTarget, radius: ChapterRadius.lg),
            SizedBox(height: ChapterSpacing.xl),
            LoadingSkeleton(height: 28, width: 120),
            SizedBox(height: ChapterSpacing.sm),
            LoadingSkeleton(height: 120, radius: ChapterRadius.lg),
          ],
        ),
      ),
    ),
  );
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

/// Report a problem with this book, for every reader.
class _ReportButton extends ConsumerWidget {
  const _ReportButton({required this.work});

  final CatalogWork work;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ChapterButton(
    key: const Key('report-problem'),
    label: AppLocalizations.of(context).reportTitle,
    expand: true,
    variant: ChapterButtonVariant.text,
    icon: const Icon(Icons.flag_outlined),
    onPressed: () => unawaited(showReportIssueSheet(context, ref, work)),
  );
}

/// For admins: edit
/// it, copy its id (for merging) or merge a duplicate into it. Books added by
/// hand aren't in the catalog, so they have none of this.
class _CatalogTools extends ConsumerWidget {
  const _CatalogTools({required this.work});

  final CatalogWork work;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    if (bookIdFrom(work.id) == null || !isAdmin) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: ChapterSpacing.xs,
      children: [
        ...[
          TextButton.icon(
            key: const Key('admin-edit-book'),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(l10n.adminEditBook),
            onPressed: () => context.push(AppRoutes.adminBook(workId: work.id)),
          ),
          TextButton.icon(
            key: const Key('admin-merge-into'),
            icon: const Icon(Icons.merge_rounded, size: 18),
            label: Text(l10n.adminMergeInto),
            onPressed: () => context.push(AppRoutes.adminMerge(keepId: work.id)),
          ),
          TextButton.icon(
            key: const Key('admin-copy-id'),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(l10n.adminCopyId),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: work.id));
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l10n.adminIdCopied)));
              }
            },
          ),
        ],
      ],
    );
  }
}
