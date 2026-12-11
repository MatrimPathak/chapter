import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/analytics.dart';
import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/book_language.dart';
import '../../catalog/domain/catalog_covers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../integrations/domain/integration.dart';
import '../../integrations/presentation/integrations_providers.dart';
import '../../progress/domain/completion_estimate.dart';
import '../../progress/domain/progress_event.dart';
import '../../progress/domain/progress_mapper.dart';
import '../../progress/domain/reading_position.dart';
import '../../reading/presentation/read_screen.dart' show SessionHistoryTile;
import '../../reading/presentation/session_flow.dart';
import '../../scanner/domain/isbn.dart';
import '../../scanner/presentation/scan_screen.dart' show askTypedIsbn, scanIsbn;
import '../domain/cover_choices.dart';
import '../domain/isbn_editions.dart';
import '../domain/library_models.dart';
import '../domain/library_repository.dart';
import 'library_providers.dart';
import 'progress_format.dart';

void _snack(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

String _formatName(String format) => editionFormatName(format);

String editionLabel(AppLocalizations l10n, UserEdition e) => [
  _formatName(e.format),
  ?e.publisher,
  if (e.effectivePageCount != null) l10n.bookPages(e.effectivePageCount!),
  if (e.effectiveAudioDuration != null) formatDuration(e.effectiveAudioDuration!),
].join(' · ');

// ─── Add to library ───

/// Adds [work] after the reader picks a shelf and confirms the edition they
/// have by its ISBN. With [isbn] (scanned, or searched for) exactly that
/// edition is added and no other is offered. Duplicate-safe: an existing
/// entry is never overwritten, but a newly scanned edition joins it.
Future<void> showAddToLibrarySheet(
  BuildContext context,
  WidgetRef ref,
  CatalogWork work, {
  String? editionId,
  String? isbn,
  bool owned = false,
  bool scanned = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final repo = ref.read(libraryRepositoryProvider);
  // Coming back after a removal: ownership and edition are still on record.
  final previous = await repo.watchEditions(work.id).first;
  if (!context.mounted) return;
  final choice = await showChapterSheet<_AddChoice>(
    context: context,
    title: l10n.libraryAddTitle,
    builder: (_) => _AddForm(
      work: work,
      locked: isbn == null ? null : editionForIsbn(work, isbn),
      firstEditionId: editionId ?? work.defaultEdition?.id,
      initialOwned: owned || isbn != null || previous.any((e) => e.owned),
    ),
  );
  if (choice == null || !context.mounted) return;
  var finish = const ReadFinish.now();
  if (choice.status == ReadingStatus.read && !await repo.restoresFinishedRead(work.id)) {
    if (!context.mounted) return;
    final asked = await askFinishDate(context, ref);
    if (asked == null) return;
    finish = asked;
  }
  if (!context.mounted) return;
  final edition = userEditionOf(choice.edition, owned: choice.owned);
  final result = await repo.add(
    workId: work.id,
    book: bookSummaryOf(work, edition: choice.edition),
    status: choice.status,
    finish: finish,
    edition: edition,
  );
  if (result == AddResult.added) {
    ref.read(analyticsProvider)(scanned ? AppEvent.scanAdded : AppEvent.bookAdded);
  } else {
    // Already in the library: the copy just confirmed is the one being read,
    // and owned or not as the reader just said (an existing record isn't
    // rewritten by setActiveEdition).
    await repo.setActiveEdition(work.id, edition);
    await repo.setOwned(edition, owned: choice.owned);
  }
  if (!context.mounted) return;
  _snack(
    context,
    result == AddResult.added
        ? l10n.libraryAdded(statusLabel(l10n, choice.status))
        : l10n.libraryEditionSwitched,
  );
}

class _AddChoice {
  const _AddChoice(this.status, this.edition, this.owned);
  final ReadingStatus status;
  final CatalogEdition edition;
  final bool owned;
}

/// Formats offered for an edition the catalog doesn't list.
const _ownFormats = ['paperback', 'hardcover', 'massMarket', 'ebook', 'audiobook'];

class _AddForm extends ConsumerStatefulWidget {
  const _AddForm({
    required this.work,
    required this.locked,
    required this.firstEditionId,
    required this.initialOwned,
  });

  final CatalogWork work;

  /// The scanned or searched-for edition: the only one offered.
  final CatalogEdition? locked;

  /// Listed first (the one the reader was looking at), but not chosen for
  /// them: they confirm the ISBN themselves.
  final String? firstEditionId;
  final bool initialOwned;

  @override
  ConsumerState<_AddForm> createState() => _AddFormState();
}

class _AddFormState extends ConsumerState<_AddForm> {
  late ReadingStatus _status = ReadingStatus.wantToRead;
  late CatalogEdition? _selected = widget.locked;
  late bool _owned = widget.initialOwned;
  late String _format = _ownFormats.first;
  late final _pages = TextEditingController(
    text: (widget.locked?.pageCount ?? widget.work.pageCount)?.toString() ?? '',
  );

  /// Editions found by ISBN that the row didn't list.
  final _found = <CatalogEdition>[];
  bool _checking = false;
  String? _message;

  // Settled once, so the row doesn't jump around as the reader taps. Only
  // editions with an ISBN, or digital ones sold without.
  late final List<CatalogEdition> _editions = () {
    bool english(CatalogEdition e) => isEnglishLanguage(e.language);
    final all = widget.work.editions.where(isAddable).take(30).toList();
    final anyEnglish = all.any(english);
    final shown = [
      for (final e in all)
        if (!anyEnglish || english(e) || e.id == widget.firstEditionId) e,
    ];
    final start = shown.indexWhere((e) => e.id == widget.firstEditionId);
    if (start > 0) shown.insert(0, shown.removeAt(start));
    return shown;
  }();

  bool _isOwn(CatalogEdition? e) => e != null && e.id.startsWith('isbn-');

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// [inHand]: confirmed by its ISBN off the copy itself, so owned (the
  /// reader can still switch that off).
  void _select(CatalogEdition e, {bool inHand = false}) => setState(() {
    if (inHand) _owned = true;
    if (!_editions.any((x) => x.id == e.id) && !_found.any((x) => x.id == e.id)) {
      _found.insert(0, e);
    }
    _selected = e;
    _message = null;
    if (_isOwn(e) && e.pageCount != null) _pages.text = '${e.pageCount}';
  });

  Future<void> _checkIsbn(Future<String?> Function(BuildContext) ask) async {
    final isbn = await ask(context);
    if (isbn == null || !mounted) return;
    final listed = editionWithIsbn([..._found, ...widget.work.editions], isbn);
    if (listed != null) return _select(listed, inHand: true);
    setState(() => _checking = true);
    final result = await ref.read(catalogRepositoryProvider).lookupIsbn(isbn);
    if (!mounted) return;
    setState(() => _checking = false);
    final l10n = AppLocalizations.of(context);
    result.fold(
      (lookup) => lookup.work.id == widget.work.id
          ? _select(
              editionWithIsbn(lookup.work.editions, isbn) ?? editionForIsbn(widget.work, isbn),
              inHand: true,
            )
          : setState(() => _message = l10n.addIsbnOtherBook(isbn, lookup.work.title)),
      // Unknown to the catalog (or offline): it's still this book, in the
      // reader's hands, so keep the ISBN as their own edition.
      (_) => _select(editionForIsbn(widget.work, isbn), inHand: true),
    );
  }

  CatalogEdition get _chosen {
    final e = _selected!;
    if (!_isOwn(e)) return e;
    final pages = int.tryParse(_pages.text.trim());
    return e.copyWith(format: _format, pageCount: pages != null && pages > 0 ? pages : null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locked = widget.locked;
    final editions = locked != null ? [locked] : [..._found, ..._editions];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.libraryAddShelf, style: context.textTheme.titleSmall),
        const SizedBox(height: ChapterSpacing.sm),
        Wrap(
          spacing: ChapterSpacing.sm,
          runSpacing: ChapterSpacing.sm,
          children: [
            for (final s in const [
              ReadingStatus.wantToRead,
              ReadingStatus.reading,
              ReadingStatus.read,
            ])
              ChoiceChip(
                label: Text(statusLabel(l10n, s)),
                selected: _status == s,
                onSelected: (_) => setState(() => _status = s),
              ),
          ],
        ),
        const SizedBox(height: ChapterSpacing.lg),
        Text(
          locked != null ? l10n.addYourEdition : l10n.addWhichEdition,
          style: context.textTheme.titleSmall,
        ),
        if (locked == null) ...[
          const SizedBox(height: ChapterSpacing.xs),
          Text(l10n.addWhichEditionBody, style: context.textTheme.bodySmall),
        ],
        const SizedBox(height: ChapterSpacing.sm),
        if (editions.isNotEmpty)
          SizedBox(
            // One more line than a plain row, for the ISBN.
            height:
                bookRowHeight(context, coverWidth: 84) + MediaQuery.textScalerOf(context).scale(20),
            child: ListView.separated(
              key: const Key('add-edition-choices'),
              scrollDirection: Axis.horizontal,
              itemCount: editions.length,
              separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.sm),
              itemBuilder: (_, i) {
                final e = editions[i];
                final isbn = isbnOf(e);
                final asin = usesAsin(e.format) ? e.asin : null;
                return BookChoiceCard(
                  key: ValueKey('add-edition-${e.id}'),
                  selected: _selected?.id == e.id,
                  onTap: locked != null ? null : () => _select(e),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BookGridCard(
                        coverWidth: 84,
                        data: BookCardData(
                          title: [
                            if (!_isOwn(e)) _formatName(e.format),
                            if (_isOwn(e)) l10n.addOwnEdition,
                            ?e.publisher,
                          ].join(' · '),
                          author: [
                            if (e.pageCount != null) l10n.bookPages(e.pageCount!),
                            if (e.audioDurationSec != null) formatDuration(e.audioDurationSec!),
                          ].join(' · '),
                          coverUrl: e.coverUrl ?? widget.work.coverUrl,
                          squareCover: coverIsSquare(
                            widget.work,
                            format: e.format,
                            url: e.coverUrl ?? widget.work.coverUrl,
                          ),
                        ),
                      ),
                      // The whole ISBN or ASIN, shrunk to fit rather than cut off:
                      // it's what tells two similar editions apart.
                      SizedBox(
                        width: 84,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            asin ??
                                isbn ??
                                (usesAsin(e.format)
                                    ? l10n.addEditionNoAsin
                                    : l10n.addEditionNoIsbn),
                            key: ValueKey('edition-isbn-${e.id}'),
                            semanticsLabel: asin != null
                                ? 'ASIN $asin'
                                : isbn == null
                                ? null
                                : l10n.addEditionIsbn(isbn),
                            style: context.textTheme.labelMedium,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        if (locked == null) ...[
          const SizedBox(height: ChapterSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('add-scan-isbn'),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: Text(l10n.addScanIsbn),
                  onPressed: _checking ? null : () => unawaited(_checkIsbn(scanIsbn)),
                ),
              ),
              const SizedBox(width: ChapterSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('add-type-isbn'),
                  icon: const Icon(Icons.keyboard_outlined),
                  label: Text(l10n.addTypeIsbn),
                  onPressed: _checking ? null : () => unawaited(_checkIsbn(askTypedIsbn)),
                ),
              ),
            ],
          ),
          if (_checking)
            const Padding(
              padding: EdgeInsets.only(top: ChapterSpacing.sm),
              child: LinearProgressIndicator(),
            ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: ChapterSpacing.sm),
              child: Text(
                _message!,
                key: const Key('add-isbn-message'),
                style: context.textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
        ],
        if (_isOwn(_selected)) ...[
          const SizedBox(height: ChapterSpacing.lg),
          Text(l10n.addOwnEditionBody, style: context.textTheme.bodySmall),
          const SizedBox(height: ChapterSpacing.sm),
          Wrap(
            spacing: ChapterSpacing.sm,
            runSpacing: ChapterSpacing.sm,
            children: [
              for (final f in _ownFormats)
                ChoiceChip(
                  label: Text(_formatName(f)),
                  selected: _format == f,
                  onSelected: (_) => setState(() => _format = f),
                ),
            ],
          ),
          const SizedBox(height: ChapterSpacing.sm),
          ChapterTextField(
            key: const Key('add-own-pages'),
            controller: _pages,
            label: l10n.manualBookPages,
            keyboardType: TextInputType.number,
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.libraryOwnEdition),
          value: _owned,
          onChanged: (v) => setState(() => _owned = v),
        ),
        const SizedBox(height: ChapterSpacing.sm),
        ChapterButton(
          key: const Key('add-confirm'),
          label: l10n.libraryAddTitle,
          expand: true,
          onPressed: _selected == null
              ? null
              : () => Navigator.of(context).pop(_AddChoice(_status, _chosen, _owned)),
        ),
      ],
    );
  }
}

/// Adds a book by hand: the reader types what the cover and copyright page
/// say. With an [isbn] (an unknown scan or ISBN search) it's filled in and
/// fixed. Returns the new work id, or `null` if they back out.
Future<String?> showManualBookSheet(BuildContext context, WidgetRef ref, {String? isbn}) async {
  final l10n = AppLocalizations.of(context);
  final repo = ref.read(libraryRepositoryProvider);
  final book = await showChapterSheet<ManualBook>(
    context: context,
    title: l10n.manualBookTitle,
    builder: (_) => _ManualBookForm(isbn: isbn),
  );
  if (book == null || !context.mounted) return null;
  // An ISBN keeps one copy per ISBN; without one, every book is its own.
  final id = book.isbn13 ?? ref.read(idGeneratorProvider).newId();
  final workId = manualWorkId(id);
  var finish = const ReadFinish.now();
  if (book.status == ReadingStatus.read && !await repo.restoresFinishedRead(workId)) {
    if (!context.mounted) return null;
    final asked = await askFinishDate(context, ref);
    if (asked == null) return null;
    finish = asked;
  }
  final result = await repo.add(
    workId: workId,
    book: BookSummary(
      title: book.title,
      subtitle: book.subtitle,
      authorNames: book.authors,
      coverUrl: book.coverUrl,
      pageCount: book.pages,
      seriesName: book.seriesName,
      seriesPosition: book.seriesNumber,
      genres: book.genres,
      firstPublishedYear: book.year,
    ),
    status: book.status,
    finish: finish,
    edition: UserEdition(
      editionId: book.isbn13 != null ? isbnEditionId(book.isbn13!) : 'own-$id',
      workId: workId,
      format: book.format,
      owned: book.owned,
      isbn13: book.isbn13,
      publisher: book.publisher,
      coverUrl: book.coverUrl,
      pageCount: book.pages,
      audioDurationSec: book.audioSeconds,
    ),
  );
  if (result == AddResult.added) {
    ref.read(analyticsProvider)(isbn != null ? AppEvent.scanAdded : AppEvent.bookAdded);
  }
  if (!context.mounted) return workId;
  _snack(
    context,
    result == AddResult.added
        ? l10n.libraryAdded(statusLabel(l10n, book.status))
        : l10n.libraryAlreadyIn,
  );
  return workId;
}

/// What the reader typed for a book they add themselves.
@immutable
class ManualBook {
  const ManualBook({
    required this.title,
    required this.status,
    required this.format,
    this.subtitle,
    this.authors = const [],
    this.isbn13,
    this.pages,
    this.audioSeconds,
    this.publisher,
    this.year,
    this.seriesName,
    this.seriesNumber,
    this.genres = const [],
    this.coverUrl,
    this.owned = true,
  });

  final String title;
  final String? subtitle;
  final List<String> authors;
  final String? isbn13;
  final String format;

  /// Print and ebook editions.
  final int? pages;

  /// Audiobooks.
  final int? audioSeconds;
  final String? publisher;
  final int? year;
  final String? seriesName;
  final double? seriesNumber;
  final List<String> genres;
  final String? coverUrl;
  final ReadingStatus status;
  final bool owned;
}

/// "A, B ,, C" → ["A", "B", "C"], at most [max].
List<String> splitNames(String text, {int max = 12}) => [
  for (final part in text.split(RegExp('[,;]')))
    if (part.trim().isNotEmpty) part.trim(),
].take(max).toList();

class _ManualBookForm extends StatefulWidget {
  const _ManualBookForm({this.isbn});

  final String? isbn;

  @override
  State<_ManualBookForm> createState() => _ManualBookFormState();
}

class _ManualBookFormState extends State<_ManualBookForm> {
  final _title = TextEditingController();
  final _subtitle = TextEditingController();
  final _authors = TextEditingController();
  late final _isbn = TextEditingController(text: widget.isbn ?? '');
  final _pages = TextEditingController();
  final _hours = TextEditingController();
  final _minutes = TextEditingController();
  final _publisher = TextEditingController();
  final _year = TextEditingController();
  final _series = TextEditingController();
  final _seriesNumber = TextEditingController();
  final _genres = TextEditingController();
  final _cover = TextEditingController();
  ReadingStatus _status = ReadingStatus.wantToRead;
  String _format = _ownFormats.first;
  bool _owned = true;
  bool _tried = false;

  List<TextEditingController> get _all => [
    _title,
    _subtitle,
    _authors,
    _isbn,
    _pages,
    _hours,
    _minutes,
    _publisher,
    _year,
    _series,
    _seriesNumber,
    _genres,
    _cover,
  ];

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _audio => _format == 'audiobook';

  String? get _coverError {
    final link = _cover.text.trim();
    if (link.isEmpty) return null;
    final uri = Uri.tryParse(link);
    return uri != null && uri.isScheme('https') && uri.host.isNotEmpty
        ? null
        : AppLocalizations.of(context).manualBookCoverInvalid;
  }

  String? get _isbnError {
    final text = _isbn.text.trim();
    if (text.isEmpty) return null;
    return Isbn.normalize(text) == null ? AppLocalizations.of(context).manualBookIsbnInvalid : null;
  }

  String? get _yearError {
    final text = _year.text.trim();
    if (text.isEmpty) return null;
    final year = int.tryParse(text);
    return year != null && year >= 1450 && year <= DateTime.now().year + 5
        ? null
        : AppLocalizations.of(context).manualBookYearInvalid;
  }

  String? get _seriesNumberError {
    final text = _seriesNumber.text.trim();
    if (text.isEmpty) return null;
    final n = double.tryParse(text.replaceAll(',', '.'));
    return n != null && n >= 0 && n <= 10000
        ? null
        : AppLocalizations.of(context).manualBookNumberInvalid;
  }

  int? _positive(TextEditingController c) {
    final n = int.tryParse(c.text.trim());
    return n != null && n > 0 ? n : null;
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  void _save() {
    setState(() => _tried = true);
    final title = _title.text.trim();
    if (title.isEmpty ||
        _coverError != null ||
        _isbnError != null ||
        _yearError != null ||
        _seriesNumberError != null) {
      return;
    }
    final hours = int.tryParse(_hours.text.trim()) ?? 0;
    final minutes = int.tryParse(_minutes.text.trim()) ?? 0;
    final seconds = (hours * 60 + minutes) * 60;
    final isbn = _text(_isbn);
    final seriesName = _text(_series);
    Navigator.of(context).pop(
      ManualBook(
        title: title,
        subtitle: _text(_subtitle),
        authors: splitNames(_authors.text, max: 20),
        isbn13: isbn == null ? null : Isbn.normalize(isbn),
        format: _format,
        pages: _audio ? null : _positive(_pages),
        audioSeconds: _audio && seconds > 0 ? seconds : null,
        publisher: _text(_publisher),
        year: int.tryParse(_year.text.trim()),
        seriesName: seriesName,
        seriesNumber: seriesName == null
            ? null
            : double.tryParse(_seriesNumber.text.trim().replaceAll(',', '.')),
        genres: splitNames(_genres.text),
        coverUrl: _text(_cover),
        status: _status,
        owned: _owned,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const gap = SizedBox(height: ChapterSpacing.md);
    Widget field(
      String key,
      TextEditingController controller,
      String label, {
      String? hint,
      String? error,
      TextInputType? keyboard,
      bool enabled = true,
    }) => ChapterTextField(
      key: Key('manual-$key'),
      controller: controller,
      label: label,
      hint: hint,
      errorText: error,
      enabled: enabled,
      keyboardType: keyboard,
      textInputAction: TextInputAction.next,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.isbn != null ? l10n.manualBookBody(widget.isbn!) : l10n.manualBookBodyAny,
          style: context.textTheme.bodyMedium,
        ),
        const SizedBox(height: ChapterSpacing.lg),
        ChapterTextField(
          key: const Key('manual-title'),
          controller: _title,
          autofocus: true,
          label: l10n.manualBookTitleField,
          errorText: _tried && _title.text.trim().isEmpty ? l10n.manualBookTitleMissing : null,
          textInputAction: TextInputAction.next,
        ),
        gap,
        field('subtitle', _subtitle, l10n.manualBookSubtitle),
        gap,
        field('author', _authors, l10n.manualBookAuthors, hint: l10n.manualBookAuthorsHint),
        gap,
        field(
          'isbn',
          _isbn,
          l10n.manualBookIsbn,
          error: _tried ? _isbnError : null,
          keyboard: TextInputType.number,
          enabled: widget.isbn == null,
        ),
        const SizedBox(height: ChapterSpacing.lg),
        Text(l10n.manualBookFormat, style: context.textTheme.titleSmall),
        const SizedBox(height: ChapterSpacing.sm),
        Wrap(
          spacing: ChapterSpacing.sm,
          runSpacing: ChapterSpacing.sm,
          children: [
            for (final f in _ownFormats)
              ChoiceChip(
                key: ValueKey('manual-format-$f'),
                label: Text(_formatName(f)),
                selected: _format == f,
                onSelected: (_) => setState(() => _format = f),
              ),
          ],
        ),
        const SizedBox(height: ChapterSpacing.lg),
        if (_audio)
          Row(
            children: [
              Expanded(
                child: field('hours', _hours, l10n.manualBookHours, keyboard: TextInputType.number),
              ),
              const SizedBox(width: ChapterSpacing.md),
              Expanded(
                child: field(
                  'minutes',
                  _minutes,
                  l10n.manualBookMinutes,
                  keyboard: TextInputType.number,
                ),
              ),
            ],
          )
        else
          field('pages', _pages, l10n.manualBookPages, keyboard: TextInputType.number),
        gap,
        field('publisher', _publisher, l10n.manualBookPublisher),
        gap,
        field(
          'year',
          _year,
          l10n.manualBookYear,
          error: _tried ? _yearError : null,
          keyboard: TextInputType.number,
        ),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: field('series', _series, l10n.manualBookSeries)),
            const SizedBox(width: ChapterSpacing.md),
            Expanded(
              flex: 2,
              child: field(
                'series-number',
                _seriesNumber,
                l10n.manualBookSeriesNumber,
                error: _tried ? _seriesNumberError : null,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
              ),
            ),
          ],
        ),
        gap,
        field('genres', _genres, l10n.manualBookGenres, hint: l10n.manualBookGenresHint),
        gap,
        ChapterTextField(
          key: const Key('manual-cover'),
          controller: _cover,
          label: l10n.manualBookCover,
          hint: 'https://…',
          errorText: _tried ? _coverError : null,
          keyboardType: TextInputType.url,
        ),
        const SizedBox(height: ChapterSpacing.lg),
        Text(l10n.libraryAddShelf, style: context.textTheme.titleSmall),
        const SizedBox(height: ChapterSpacing.sm),
        Wrap(
          spacing: ChapterSpacing.sm,
          runSpacing: ChapterSpacing.sm,
          children: [
            for (final s in const [
              ReadingStatus.wantToRead,
              ReadingStatus.reading,
              ReadingStatus.read,
            ])
              ChoiceChip(
                label: Text(statusLabel(l10n, s)),
                selected: _status == s,
                onSelected: (_) => setState(() => _status = s),
              ),
          ],
        ),
        SwitchListTile(
          key: const Key('manual-owned'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.manualBookOwned),
          value: _owned,
          onChanged: (v) => setState(() => _owned = v),
        ),
        const SizedBox(height: ChapterSpacing.md),
        ChapterButton(
          key: const Key('manual-save'),
          label: l10n.libraryAddTitle,
          expand: true,
          onPressed: _save,
        ),
      ],
    );
  }
}

// ─── Status, edition, remove ───

Future<void> showStatusPicker(BuildContext context, WidgetRef ref, LibraryEntry entry) async {
  final l10n = AppLocalizations.of(context);
  final repo = ref.read(libraryRepositoryProvider);
  final status = await showChapterSheet<ReadingStatus>(
    context: context,
    title: l10n.libraryAddShelf,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in const [
          ReadingStatus.wantToRead,
          ReadingStatus.reading,
          ReadingStatus.read,
          ReadingStatus.dnf,
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(statusLabel(l10n, s)),
            trailing: s == entry.status ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(sheet).pop(s),
          ),
      ],
    ),
  );
  if (status == null || !context.mounted) return;
  var finish = const ReadFinish.now();
  // A book being tracked is finishing now; otherwise today would be a guess.
  if (status == ReadingStatus.read && !await repo.hasOpenReadThrough(entry.workId)) {
    if (!context.mounted) return;
    final asked = await askFinishDate(context, ref);
    if (asked == null) return;
    finish = asked;
  }
  await repo.setStatus(entry.workId, status, finish: finish);
}

enum _FinishChoice { today, pick, unknown }

/// Asks when a book was finished; `null` if the reader backs out. A finish date
/// decides which year and goal the book counts towards, so it's never assumed.
Future<ReadFinish?> askFinishDate(BuildContext context, WidgetRef ref, {DateTime? current}) async {
  final l10n = AppLocalizations.of(context);
  final now = ref.read(clockProvider).now();
  final choice = await showChapterSheet<_FinishChoice>(
    context: context,
    title: l10n.finishTitle,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.today_outlined),
          title: Text(l10n.finishToday),
          onTap: () => Navigator.of(sheet).pop(_FinishChoice.today),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.calendar_month_outlined),
          title: Text(l10n.finishPick),
          onTap: () => Navigator.of(sheet).pop(_FinishChoice.pick),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.help_outline),
          title: Text(l10n.finishUnknown),
          subtitle: Text(l10n.finishUnknownBody),
          onTap: () => Navigator.of(sheet).pop(_FinishChoice.unknown),
        ),
      ],
    ),
  );
  switch (choice) {
    case null:
      return null;
    case _FinishChoice.today:
      return const ReadFinish.now();
    case _FinishChoice.unknown:
      return const ReadFinish.unknown();
    case _FinishChoice.pick:
      if (!context.mounted) return null;
      final picked = await showDatePicker(
        context: context,
        firstDate: DateTime(1900),
        lastDate: now,
        currentDate: now,
        initialDate: current != null && current.isBefore(now) ? current : now,
      );
      // Midday, so the date stays the same in nearby time zones.
      return picked == null
          ? null
          : ReadFinish.on(DateTime(picked.year, picked.month, picked.day, 12));
  }
}

Future<void> showEditionPicker(
  BuildContext context,
  WidgetRef ref,
  CatalogWork work,
  LibraryEntry entry,
) async {
  final l10n = AppLocalizations.of(context);
  final repo = ref.read(libraryRepositoryProvider);
  final saved = await repo.watchEditions(entry.workId).first;
  if (!context.mounted) return;
  final choices = editionChoices(work, saved, activeEditionId: entry.activeEditionId);
  final picked = await showChapterSheet<UserEdition>(
    context: context,
    title: l10n.libraryChangeEdition,
    builder: (sheet) => SizedBox(
      height: bookRowHeight(context, coverWidth: 84),
      child: ListView.separated(
        key: const Key('change-edition-choices'),
        scrollDirection: Axis.horizontal,
        itemCount: choices.length,
        separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.sm),
        itemBuilder: (_, i) {
          final e = choices[i];
          final cover = work.chapterId != null
              ? editionFromChapter(e, work).coverUrl
              : e.coverUrl ?? work.coverUrl;
          return BookChoiceCard(
            key: ValueKey('change-edition-${e.editionId}'),
            selected: e.editionId == entry.activeEditionId,
            onTap: () => Navigator.of(sheet).pop(e),
            child: BookGridCard(
              coverWidth: 84,
              data: BookCardData(
                title: [_formatName(e.format), ?e.publisher].join(' · '),
                author: [
                  if (e.pageCount != null) l10n.bookPages(e.pageCount!),
                  if (e.audioDurationSec != null) formatDuration(e.audioDurationSec!),
                ].join(' · '),
                coverUrl: cover,
                squareCover: coverIsSquare(work, format: e.format, url: cover),
              ),
            ),
          );
        },
      ),
    ),
  );
  if (picked != null) await repo.setActiveEdition(entry.workId, picked);
}

/// Every cover the catalog has for a work; `null` when it couldn't be fetched.
final coverListProvider = FutureProvider.autoDispose.family<CoverList?, String>(
  (ref, workId) async => (await ref.read(catalogRepositoryProvider).getCovers(workId)).fold(
    (list) => list,
    (_) => null,
  ),
);

/// Lets the reader pick the cover that matches their copy, from every cover
/// the catalog has for the book, and makes it theirs everywhere.
Future<void> showChooseCoverSheet(
  BuildContext context,
  WidgetRef ref, {
  required CatalogWork work,
  required UserEdition edition,
  required String? current,
}) async {
  final l10n = AppLocalizations.of(context);
  // A book added by hand has no catalog record to ask.
  final fetchable = work.providerIds.isNotEmpty;
  String label(CoverChoice c) => [
    _formatName(c.format),
    ?c.publisher,
    ?RegExp(r'\d{4}').firstMatch(c.publishedDate ?? '')?.group(0),
    ?languageName(c.language),
  ].join(' · ');
  final picked = await showChapterSheet<String>(
    context: context,
    title: l10n.bookChooseCoverTitle,
    builder: (sheet) => Consumer(
      builder: (context, ref, _) {
        final fetched = fetchable
            ? ref.watch(coverListProvider(work.id))
            : const AsyncData<CoverList?>(null);
        if (!fetched.hasValue) {
          // The choices' own cards: a cover in a BookChoiceCard, its label under it.
          return SkeletonPulse(
            key: const Key('cover-choices-loading'),
            child: Wrap(
              spacing: ChapterSpacing.sm,
              runSpacing: ChapterSpacing.md,
              children: [
                for (var i = 0; i < 6; i++)
                  const SizedBox(
                    width: 104,
                    child: Align(
                      alignment: AlignmentDirectional.topStart,
                      child: SizedBox(
                        width: 100,
                        child: Padding(
                          padding: EdgeInsets.all(ChapterSpacing.xs + 2),
                          child: SkeletonGridCard(coverWidth: 88, author: false),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }
        final list = fetched.value;
        final choices = coverChoices(
          work,
          activeEditionId: edition.editionId,
          fetched: list?.covers ?? const [],
        );
        if (choices.isEmpty) return Text(l10n.bookNoOtherCovers);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fetchable && (list == null || list.partial)) ...[
              Text(
                l10n.bookCoversPartial,
                key: const Key('cover-choices-partial'),
                style: context.textTheme.bodySmall,
              ),
              const SizedBox(height: ChapterSpacing.md),
            ],
            Wrap(
              key: const Key('cover-choices'),
              spacing: ChapterSpacing.sm,
              runSpacing: ChapterSpacing.md,
              children: [
                for (final c in choices)
                  SizedBox(
                    width: 104,
                    child: BookChoiceCard(
                      key: ValueKey('cover-${c.url}'),
                      selected: c.url == current,
                      onTap: () => Navigator.of(sheet).pop(c.url),
                      child: BookGridCard(
                        coverWidth: 96,
                        data: BookCardData(title: label(c), coverUrl: c.url),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
  if (picked == null || picked == current || !context.mounted) return;
  await ref.read(libraryRepositoryProvider).setCover(edition, picked);
  if (context.mounted) _snack(context, l10n.bookCoverUpdated);
}

/// What Change edition offers, the current one first: the catalog's editions
/// (the English ones, when there are any) and the reader's own. For a book of
/// Chapter's catalogue: all of Chapter's, and only those of the reader's that
/// they own or are reading, not every one they ever tried.
List<UserEdition> editionChoices(
  CatalogWork work,
  List<UserEdition> saved, {
  required String? activeEditionId,
}) {
  final chapter = work.chapterId != null;
  bool active(String id) => id == activeEditionId;
  bool english(CatalogEdition e) => isEnglishLanguage(e.language);
  final all = chapter || !work.editions.any(english);
  var mine = typedEditions(saved, work);
  if (chapter) {
    final isbns = {for (final e in work.editions) ?isbnOf(e)};
    mine = [
      for (final e in mine)
        if (active(e.editionId) || (e.owned && !isbns.contains(e.isbn13))) e,
    ];
  }
  // The copy being read may be Chapter's edition under the reader's own id.
  final reading = mine.where((e) => active(e.editionId)).firstOrNull?.isbn13;
  final choices = [
    ...mine,
    for (final e in work.editions.take(40))
      if ((all || english(e) || active(e.id)) &&
          !(chapter && reading != null && isbnOf(e) == reading))
        userEditionOf(e),
  ];
  return [
    ...choices.where((e) => active(e.editionId)),
    ...choices.where((e) => !active(e.editionId)),
  ];
}

/// Editions the reader added by hand, as opposed to catalog ones.
List<UserEdition> typedEditions(List<UserEdition> editions, CatalogWork work) => [
  for (final e in editions)
    if (!work.editions.any((c) => c.id == e.editionId)) e,
];

/// Audiobook editions the reader typed in, as opposed to catalog ones.
List<UserEdition> typedAudiobookEditions(List<UserEdition> editions, CatalogWork work) => [
  for (final e in editions)
    if (e.metrics.isAudio && !work.editions.any((c) => c.id == e.editionId)) e,
];

Future<void> confirmRemoveFromLibrary(
  BuildContext context,
  WidgetRef ref,
  LibraryEntry entry,
) async {
  final l10n = AppLocalizations.of(context);
  final repo = ref.read(libraryRepositoryProvider);
  final ok = await showChapterConfirmDialog(
    context: context,
    title: l10n.libraryRemoveConfirmTitle,
    body: l10n.libraryRemoveConfirmBody,
    confirmLabel: l10n.libraryRemove,
    cancelLabel: l10n.cancel,
    destructive: true,
  );
  if (!ok) return;
  await repo.remove(entry.workId);
  if (context.mounted) _snack(context, l10n.libraryRemoved);
}

// ─── Progress ───

enum _Mode { page, percent, timeLeft }

/// Logs progress for [workId] in one of the reader's editions, picked by chip
/// (the last one updated first), in pages, percent or time left. Each
/// edition keeps its own position (TD-75), and the one saved becomes the
/// active edition. Offers "Mark as read" at 100 %.
Future<void> showProgressSheet(BuildContext context, WidgetRef ref, String workId) async {
  final l10n = AppLocalizations.of(context);
  final repo = ref.read(libraryRepositoryProvider);
  // Straight from the repository: this sheet opens from screens that don't
  // watch these providers, and Riverpod pauses unwatched ones (their `.future`
  // would never complete).
  final entry = await repo.watchEntry(workId).first;
  if (entry == null || !context.mounted) return;
  final byThrough = await repo.watchEditionProgress().first;
  final read = byThrough[entry.activeReadThroughId] ?? const <ProgressEvent>[];
  // The reader's editions as the book page lists them, plus the one being
  // read and any with progress here; a removed edition isn't offered.
  final editions = [
    for (final e in await repo.watchEditions(workId).first)
      if (e.owned ||
          e.editionId == entry.activeEditionId ||
          read.any((p) => p.editionId == e.editionId))
        e,
  ];
  if (!context.mounted) return;
  final lastUpdated = read
      .where((p) => editions.any((e) => e.editionId == p.editionId))
      .firstOrNull
      ?.editionId;

  final result = await showChapterSheet<_ProgressChanges>(
    context: context,
    title: l10n.progressTitle,
    builder: (sheet) => _ProgressSheet(
      entry: entry,
      editions: editions,
      progress: read,
      initialEditionId: lastUpdated ?? entry.activeEditionId,
      onSubmit: (changes) => Navigator.of(sheet).pop(changes),
    ),
  );
  if (result == null || result.positions.isEmpty || !context.mounted) return;
  final events = <ProgressEvent?>[
    for (final (edition, position) in result.positions)
      await repo.recordProgress(workId, position, edition: edition),
  ];
  // Recording makes an edition the one being read. The one on screen at Save
  // is, even when only others changed.
  final selected = result.selected;
  if (selected != null && result.positions.last.$1?.editionId != selected.editionId) {
    await repo.setActiveEdition(workId, selected);
  }
  if (!context.mounted) return;
  if (events.contains(null)) {
    _snack(context, l10n.progressInvalid);
    return;
  }
  if (events.any((e) => e!.fraction >= 1)) {
    final finish = await showChapterConfirmDialog(
      context: context,
      title: l10n.progressMarkRead,
      body: l10n.progressFinishedPrompt,
      confirmLabel: l10n.progressMarkRead,
      cancelLabel: l10n.cancel,
    );
    if (finish) await repo.setStatus(workId, ReadingStatus.read);
  } else if (context.mounted) {
    _snack(context, l10n.progressSaved);
  }
  ref.read(analyticsProvider)(AppEvent.progressUpdated);
}

/// The book page's progress card. With [editions], tapping it shows or hides
/// each edition's own progress under the book's.
class _ProgressCard extends StatefulWidget {
  const _ProgressCard({required this.header, required this.body, required this.editions});

  final Widget header;
  final List<Widget> body;
  final List<EditionProgressData> editions;

  @override
  State<_ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<_ProgressCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final expandable = widget.editions.isNotEmpty;
    return ChapterCard(
      key: const Key('book-progress-card'),
      onTap: expandable ? () => setState(() => _open = !_open) : null,
      child: Semantics(
        expanded: expandable ? _open : null,
        hint: expandable ? l10n.bookEditionsProgressHint : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: widget.header),
                if (expandable)
                  ExcludeSemantics(
                    child: AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: ChapterMotion.fast,
                      child: const Icon(Icons.expand_more),
                    ),
                  ),
              ],
            ),
            ...widget.body,
            AnimatedSize(
              duration: ChapterMotion.normal,
              curve: ChapterMotion.standard,
              alignment: Alignment.topCenter,
              child: _open && expandable
                  ? Padding(
                      padding: const EdgeInsets.only(top: ChapterSpacing.md),
                      child: EditionProgressList(
                        key: const Key('book-edition-progress'),
                        editions: widget.editions,
                        title: l10n.homeEditions,
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// What Save in the progress sheet records: every edition changed with its new
/// position, and the edition [selected], on screen at the time.
typedef _ProgressChanges = ({
  List<(UserEdition?, ReadingPosition)> positions,
  UserEdition? selected,
});

/// The progress sheet's body: a chip per edition over a [ProgressForm] for
/// the chosen one, which starts at that edition's own position.
class _ProgressSheet extends StatefulWidget {
  const _ProgressSheet({
    required this.entry,
    required this.editions,
    required this.progress,
    required this.initialEditionId,
    required this.onSubmit,
  });

  final LibraryEntry entry;
  final List<UserEdition> editions;

  /// Each edition's current position in this read, newest first.
  final List<ProgressEvent> progress;
  final String? initialEditionId;

  final ValueChanged<_ProgressChanges> onSubmit;

  @override
  State<_ProgressSheet> createState() => _ProgressSheetState();
}

class _ProgressSheetState extends State<_ProgressSheet> {
  late UserEdition? _edition =
      widget.editions.where((e) => e.editionId == widget.initialEditionId).firstOrNull ??
      widget.editions.firstOrNull;

  /// Positions entered for editions, kept while switching chips and saved
  /// together: edition id → position.
  final _drafts = <String?, ReadingPosition>{};

  EditionMetrics _metricsOf(UserEdition? e) =>
      e?.metrics ?? EditionMetrics(format: 'other', pageCount: widget.entry.book.pageCount);

  ProgressEvent? _ownOf(UserEdition? e) =>
      widget.progress.where((p) => p.editionId == e?.editionId).firstOrNull;

  /// Whether [pos] moves [e] from where it is.
  bool _changes(UserEdition? e, ReadingPosition pos) {
    final fraction = ProgressMapper.toFraction(pos, _metricsOf(e))?.fraction;
    return fraction == null || fraction != (_ownOf(e)?.fraction ?? 0);
  }

  void _onChanged(UserEdition? e, ReadingPosition? pos) => setState(() {
    if (pos != null && _changes(e, pos)) {
      _drafts[e?.editionId] = pos;
    } else {
      _drafts.remove(e?.editionId);
    }
  });

  void _submit(UserEdition? edition, ReadingPosition pos) {
    final others = [
      for (final e in widget.editions)
        if (e.editionId != edition?.editionId && _drafts[e.editionId] != null)
          (e, _drafts[e.editionId]!),
    ];
    // The edition on screen is saved too when changed, or when it's all
    // there is.
    widget.onSubmit((
      positions: [...others, if (others.isEmpty || _changes(edition, pos)) (edition, pos)],
      selected: edition,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final edition = _edition;
    final own = _ownOf(edition);
    final metrics = _metricsOf(edition);
    final draft = _drafts[edition?.editionId];
    final draftFraction = draft == null
        ? null
        : ProgressMapper.toFraction(draft, metrics)?.fraction;
    final names = [for (final e in widget.editions) _formatName(e.format)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.editions.length > 1) ...[
          Wrap(
            spacing: ChapterSpacing.sm,
            runSpacing: ChapterSpacing.sm,
            children: [
              for (final (i, e) in widget.editions.indexed)
                ChoiceChip(
                  key: ValueKey('progress-edition-${e.editionId}'),
                  label: Text(
                    names.where((n) => n == names[i]).length > 1 && e.publisher != null
                        ? '${names[i]}, ${e.publisher}'
                        : names[i],
                  ),
                  // Marks an edition with a change waiting for Save.
                  avatar: _drafts.containsKey(e.editionId)
                      ? Icon(Icons.edit_outlined, key: ValueKey('progress-edited-${e.editionId}'))
                      : null,
                  selected: e.editionId == edition?.editionId,
                  onSelected: (_) => setState(() => _edition = e),
                ),
            ],
          ),
          const SizedBox(height: ChapterSpacing.lg),
        ],
        ProgressForm(
          // A fresh form per edition: each has its own units and position.
          key: ValueKey('progress-form-${edition?.editionId}'),
          metrics: metrics,
          initialFraction: draftFraction ?? own?.fraction ?? 0,
          current: own == null
              ? null
              : MappedPosition(own.position, isApproximate: own.isApproximate),
          // Switching chips shouldn't pop the keyboard each time.
          autofocus: widget.editions.length <= 1,
          onChanged: (pos) => _onChanged(edition, pos),
          onSubmit: (pos) => _submit(edition, pos),
        ),
      ],
    );
  }
}

/// Position entry by page, percent or audio time, with a slider. Used by
/// the progress sheet and the session summary.
class ProgressForm extends StatefulWidget {
  const ProgressForm({
    required this.metrics,
    required this.initialFraction,
    required this.onSubmit,
    this.current,
    this.submitLabel,
    this.autofocus = true,
    this.onChanged,
    super.key,
  });

  final void Function(ReadingPosition position) onSubmit;

  /// Called with the parsed position (or `null` if invalid) as it changes.
  final void Function(ReadingPosition? position)? onChanged;
  final String? submitLabel;
  final bool autofocus;

  final EditionMetrics metrics;
  final double initialFraction;
  final MappedPosition? current;

  @override
  State<ProgressForm> createState() => _ProgressFormState();
}

class _ProgressFormState extends State<ProgressForm> {
  late _Mode _mode;
  late double _fraction = widget.initialFraction.clamp(0.0, 1.0);
  final _text = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  EditionMetrics get m => widget.metrics;
  bool get _hasPages => !m.isAudio && (m.pageCount ?? 0) > 0;
  bool get _hasTime => m.isAudio && (m.audioDurationSec ?? 0) > 0;
  int get _duration => m.audioDurationSec ?? 0;

  @override
  void initState() {
    super.initState();
    _mode = _hasTime
        ? _Mode.timeLeft
        : _hasPages
        ? _Mode.page
        : _Mode.percent;
    _syncText();
    _focus.addListener(_selectAll);
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Selects the prefilled value, so typing replaces it. After the frame,
  /// because the tap that gave focus places the caret first.
  void _selectAll() {
    if (!_focus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_focus.hasFocus) return;
      _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
    });
  }

  void _syncText() {
    final pos = ProgressMapper.fromFraction(_fraction, m, source: m).position;
    _text.text = switch (_mode) {
      _Mode.page => switch (pos) {
        PagePosition(:final page) => '$page',
        FinishedPosition() => '${m.pageCount}',
        _ => '',
      },
      _Mode.timeLeft => switch (pos) {
        AudioPosition(:final seconds) => formatHoursMinutes(_duration - seconds),
        FinishedPosition() => formatHoursMinutes(0),
        _ => '',
      },
      _Mode.percent => (_fraction * 100).round().toString(),
    };
  }

  ReadingPosition? _parse() {
    final raw = _text.text.trim();
    switch (_mode) {
      case _Mode.page:
        final page = int.tryParse(raw);
        if (page == null || page < 0 || page > (m.pageCount ?? 0)) return null;
        return ReadingPosition.page(page: page);
      case _Mode.percent:
        final pct = double.tryParse(raw.replaceAll('%', ''));
        if (pct == null || pct < 0 || pct > 100) return null;
        return pct >= 100
            ? const ReadingPosition.finished()
            : ReadingPosition.percent(percent: pct);
      case _Mode.timeLeft:
        final left = parseHoursMinutes(raw);
        if (left == null || left > _duration) return null;
        return ReadingPosition.audio(seconds: _duration - left);
    }
  }

  /// Step buttons for the mode, as (key, label, change in the field's unit).
  List<(String, String, int)> get _steps => switch (_mode) {
    _Mode.page || _Mode.percent => [
      for (final d in const [-10, -1, 1, 10]) ('$d', d > 0 ? '+$d' : '\u2212${-d}', d),
    ],
    _Mode.timeLeft => const [
      ('-1h', '\u22121h', -3600),
      ('-10m', '\u221210m', -600),
      ('-1m', '\u22121m', -60),
      ('+1m', '+1m', 60),
      ('+10m', '+10m', 600),
      ('+1h', '+1h', 3600),
    ],
  };

  /// Moves the value in the field by [delta] of its unit: pages, percent, or
  /// seconds of time left.
  void _nudge(int delta) {
    final raw = _text.text.trim();
    _text.text = switch (_mode) {
      _Mode.page =>
        '${((int.tryParse(raw) ?? (_fraction * (m.pageCount ?? 0)).round()) + delta).clamp(0, m.pageCount ?? 0)}',
      _Mode.percent =>
        '${((double.tryParse(raw.replaceAll('%', '')) ?? _fraction * 100).round() + delta).clamp(0, 100)}',
      _Mode.timeLeft => formatHoursMinutes(
        ((parseHoursMinutes(raw) ?? ((1 - _fraction) * _duration).round()) + delta).clamp(
          0,
          _duration,
        ),
      ),
    };
    _onText('');
  }

  /// "200 / 400 · 50%" or "5h 15m left of 10h 30m · 50%" under the field.
  String _readout(AppLocalizations l10n) {
    final percent = l10n.progressPercentLabel((_fraction * 100).round());
    final pos = ProgressMapper.fromFraction(_fraction, m, source: m).position;
    if (_hasTime) {
      final listened = switch (pos) {
        AudioPosition(:final seconds) => seconds,
        FinishedPosition() => _duration,
        _ => (_fraction * _duration).round(),
      };
      return '${l10n.progressTimeLeftOf(formatHoursMinutes(_duration - listened), formatHoursMinutes(_duration))} · $percent';
    }
    if (_hasPages) {
      final page = switch (pos) {
        PagePosition(:final page) => page,
        FinishedPosition() => m.pageCount!,
        _ => (_fraction * m.pageCount!).round(),
      };
      return '$page / ${m.pageCount} · $percent';
    }
    return percent;
  }

  void _onText(String _) {
    final pos = _parse();
    final f = pos == null ? null : ProgressMapper.toFraction(pos, m);
    setState(() {
      _error = pos == null && _text.text.isNotEmpty
          ? AppLocalizations.of(context).progressInvalid
          : null;
      if (f != null) _fraction = f.fraction;
    });
    widget.onChanged?.call(pos);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final approx = widget.current?.isApproximate ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_Mode>(
          segments: [
            if (_hasPages) ButtonSegment(value: _Mode.page, label: Text(l10n.progressPage)),
            if (_hasTime) ButtonSegment(value: _Mode.timeLeft, label: Text(l10n.progressTimeLeft)),
            ButtonSegment(value: _Mode.percent, label: Text(l10n.progressPercent)),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() {
            _mode = s.first;
            _error = null;
            _syncText();
            _selectAll();
          }),
        ),
        if (!_hasPages && !_hasTime) ...[
          const SizedBox(height: ChapterSpacing.sm),
          Text(l10n.progressUnknownLength, style: context.textTheme.bodySmall),
        ],
        const SizedBox(height: ChapterSpacing.lg),
        TextField(
          key: const Key('progress-input'),
          controller: _text,
          focusNode: _focus,
          autofocus: widget.autofocus,
          keyboardType: _mode == _Mode.timeLeft
              ? TextInputType.text
              : const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: switch (_mode) {
              _Mode.page => l10n.progressPageHint,
              _Mode.percent => l10n.progressPercentHint,
              _Mode.timeLeft => l10n.progressTimeLeftHint,
            },
            suffixText: switch (_mode) {
              _Mode.page => '/ ${m.pageCount}',
              _Mode.timeLeft => '/ ${formatHoursMinutes(_duration)}',
              _Mode.percent => '%',
            },
            helperText: _error == null ? _readout(l10n) : null,
            errorText: _error,
          ),
          onChanged: _onText,
          onSubmitted: (_) => _save(),
        ),
        if (approx) ...[
          const SizedBox(height: ChapterSpacing.sm),
          Row(
            children: [
              const ApproximateBadge(),
              const SizedBox(width: ChapterSpacing.sm),
              Expanded(child: Text(l10n.progressApproxHint, style: context.textTheme.bodySmall)),
            ],
          ),
        ],
        // Every mode has steppers, in its own unit.
        ...[
          const SizedBox(height: ChapterSpacing.md),
          Row(
            children: [
              for (final (i, (key, label, delta)) in _steps.indexed) ...[
                if (i > 0) const SizedBox(width: ChapterSpacing.xs),
                Expanded(
                  child: OutlinedButton(
                    key: Key('progress-nudge-$key'),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, ChapterSizes.minTouchTarget),
                    ),
                    onPressed: () => _nudge(delta),
                    child: FittedBox(child: Text(label)),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: ChapterSpacing.sm),
        Slider(
          value: _fraction,
          label: l10n.progressPercentLabel((_fraction * 100).round()),
          divisions: 200,
          onChanged: (v) {
            setState(() {
              _fraction = v;
              _error = null;
              _syncText();
            });
            widget.onChanged?.call(_parse());
          },
        ),
        const SizedBox(height: ChapterSpacing.sm),
        ChapterButton(
          label: widget.submitLabel ?? l10n.progressSave,
          expand: true,
          onPressed: _save,
        ),
      ],
    );
  }

  void _save() {
    final pos = _parse();
    if (pos == null) {
      setState(() => _error = AppLocalizations.of(context).progressInvalid);
      return;
    }
    widget.onSubmit(pos);
  }
}

/// A [ProgressForm] while its edition loads: the mode switch, the field,
/// the steppers, the slider and Save.
class ProgressFormSkeleton extends StatelessWidget {
  const ProgressFormSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(
        height: ChapterSizes.minTouchTarget,
        child: Center(child: LoadingSkeleton(height: 40, radius: ChapterRadius.pill)),
      ),
      const SizedBox(height: ChapterSpacing.lg),
      const SkeletonTextField(),
      // The field's helper line.
      Padding(
        padding: const EdgeInsets.fromLTRB(ChapterSpacing.lg, ChapterSpacing.xs, 0, 0),
        child: SkeletonText(style: context.textTheme.bodySmall, widthFactor: 0.5),
      ),
      const SizedBox(height: ChapterSpacing.md),
      Row(
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: ChapterSpacing.xs),
            const Expanded(child: SkeletonButton()),
          ],
        ],
      ),
      const SizedBox(height: ChapterSpacing.sm),
      const SizedBox(
        height: ChapterSizes.minTouchTarget,
        child: Center(child: LoadingSkeleton(height: 4, radius: ChapterRadius.pill)),
      ),
      const SizedBox(height: ChapterSpacing.sm),
      const SkeletonButton(),
    ],
  );
}

// ─── Book detail section ───

/// The user's relationship with a work on the book detail screen: add
/// button, or shelf, progress and actions once it's in the library.
class LibrarySection extends ConsumerWidget {
  const LibrarySection({required this.work, this.editionId, this.isbn, this.besideAdd, super.key});

  final CatalogWork work;

  /// The edition on screen, which Add to library lists first.
  final String? editionId;

  /// Scanned or searched for: Add to library adds exactly this edition.
  final String? isbn;

  /// Shown beside Add to library while the book isn't on the shelves.
  final Widget? besideAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entry = ref.watch(libraryEntryProvider(work.id)).value;
    if (entry == null) {
      final add = ChapterButton(
        label: l10n.bookAddToLibrary,
        expand: true,
        icon: const Icon(Icons.add),
        onPressed: () =>
            unawaited(showAddToLibrarySheet(context, ref, work, editionId: editionId, isbn: isbn)),
      );
      if (besideAdd == null) return add;
      return Row(
        children: [
          Expanded(child: besideAdd!),
          const SizedBox(width: ChapterSpacing.sm),
          Expanded(child: add),
        ],
      );
    }
    final editions = ref.watch(userEditionsProvider(work.id)).value ?? const [];
    final throughs = ref.watch(readThroughsProvider(work.id)).value ?? const [];
    final latest = ref.watch(latestProgressProvider).value ?? const {};
    final edition = editions.where((e) => e.editionId == entry.activeEditionId).firstOrNull;
    final progress = entry.activeReadThroughId == null ? null : latest[entry.activeReadThroughId];
    final metrics =
        edition?.metrics ?? EditionMetrics(format: 'other', pageCount: entry.book.pageCount);
    final position = currentPosition(progress, edition, editions, entry);
    final editionRows = editionProgressData(
      l10n,
      ref.watch(editionProgressProvider).value?[entry.activeReadThroughId] ?? const [],
      editions,
    );
    final finishedCount = throughs.where((t) => t.outcome == ReadThroughOutcome.finished).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShelfActions(entry: entry),
        if (entry.status == ReadingStatus.reading) ...[
          const SizedBox(height: ChapterSpacing.lg),
          ChapterButton(
            label: metrics.isAudio ? l10n.audioStartSession : l10n.bookStartSession,
            expand: true,
            icon: const Icon(Icons.timer_outlined),
            onPressed: () => unawaited(startReadingSession(context, ref, entry.workId)),
          ),
          const SizedBox(height: ChapterSpacing.sm),
          ChapterButton(
            label: l10n.libraryUpdateProgress,
            expand: true,
            variant: ChapterButtonVariant.secondary,
            onPressed: () => unawaited(showProgressSheet(context, ref, entry.workId)),
          ),
          if (progress != null) ...[
            const SizedBox(height: ChapterSpacing.md),
            _ProgressCard(
              // Each edition read, behind a tap once there's more than one.
              editions: editionRows.length > 1 ? editionRows : const [],
              header: Row(
                children: [
                  Expanded(
                    child: Text(
                      progressLabel(l10n, progress.fraction, position, metrics),
                      style: context.textTheme.titleMedium,
                    ),
                  ),
                  if (position?.isApproximate ?? false) const ApproximateBadge(),
                ],
              ),
              body: [
                const SizedBox(height: ChapterSpacing.sm),
                ChapterProgressBar(
                  fraction: progress.fraction,
                  color: context.chapterColors.highlight,
                ),
                const SizedBox(height: ChapterSpacing.xs),
                if (_pagesLeft(progress.fraction, metrics) case final left?)
                  Text(l10n.progressPagesLeft(left), style: context.textTheme.bodySmall),
                _FinishEstimate(readThroughId: entry.activeReadThroughId!),
              ],
            ),
          ],
        ],
        if (edition?.format == 'audible') ...[
          const SizedBox(height: ChapterSpacing.md),
          Text(l10n.audioNoSync, style: context.textTheme.bodySmall),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('open-audible'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(l10n.audioOpenAudible),
              onPressed: () => openExternal(
                context,
                ref,
                ExternalLinks.audibleSearch(
                  work.title,
                  country: PlatformDispatcher.instance.locale.countryCode,
                ),
              ),
            ),
          ),
        ],
        _BookSessions(workId: entry.workId),
        if (throughs.isNotEmpty) ...[
          const SizedBox(height: ChapterSpacing.sm),
          if (finishedCount > 0)
            Text(l10n.libraryReadCount(finishedCount), style: context.textTheme.bodySmall),
          for (final t in throughs) _ReadDates(through: t),
        ],
      ],
    );
  }
}

/// The book's shelf, Start reading while it's still to be read, and remove, in
/// one line. Buttons share a height when large text wraps.
class _ShelfActions extends ConsumerWidget {
  const _ShelfActions({required this.entry});

  final LibraryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Narrower than the default, so both labels fit beside the icon.
    const padding = EdgeInsets.symmetric(
      horizontal: ChapterSpacing.sm,
      vertical: ChapterSpacing.xs,
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: OutlinedButton.icon(
              key: const Key('status-button'),
              style: OutlinedButton.styleFrom(padding: padding),
              icon: const Icon(Icons.bookmark_outline),
              label: Text(statusLabel(l10n, entry.status), textAlign: TextAlign.center),
              onPressed: () => unawaited(showStatusPicker(context, ref, entry)),
            ),
          ),
          if (entry.status == ReadingStatus.wantToRead) ...[
            const SizedBox(width: ChapterSpacing.sm),
            Expanded(
              flex: 4,
              child: FilledButton(
                style: FilledButton.styleFrom(padding: padding),
                onPressed: () => unawaited(
                  ref
                      .read(libraryRepositoryProvider)
                      .setStatus(entry.workId, ReadingStatus.reading),
                ),
                child: Text(l10n.libraryStartReading, textAlign: TextAlign.center),
              ),
            ),
          ],
          const SizedBox(width: ChapterSpacing.sm),
          IconButton(
            key: const Key('remove-from-library'),
            tooltip: l10n.libraryRemove,
            style: IconButton.styleFrom(
              foregroundColor: context.chapterColors.ink,
              backgroundColor: context.chapterColors.surfaceMuted,
              minimumSize: const Size.square(ChapterSizes.minTouchTarget),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ChapterRadius.md)),
            ),
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => unawaited(confirmRemoveFromLibrary(context, ref, entry)),
          ),
        ],
      ),
    );
  }
}

/// The reader's corrections to an edition: real page count, where the text
/// starts and ends, audio length, and page-to-time match points.
Future<void> showEditionDetailsSheet(BuildContext context, UserEdition edition) {
  final l10n = AppLocalizations.of(context);
  return showChapterSheet<void>(
    context: context,
    title: l10n.editionDetails,
    enableDrag: false,
    builder: (_) => _EditionDetailsForm(edition: edition),
  );
}

class _EditionDetailsForm extends ConsumerStatefulWidget {
  const _EditionDetailsForm({required this.edition});

  final UserEdition edition;

  @override
  ConsumerState<_EditionDetailsForm> createState() => _EditionDetailsFormState();
}

class _EditionDetailsFormState extends ConsumerState<_EditionDetailsForm> {
  late final bool _audio = widget.edition.metrics.isAudio;
  late final _pages = TextEditingController(
    text: widget.edition.pageCountOverride?.toString() ?? '',
  );
  late final _start = TextEditingController(
    text: widget.edition.contentStartPage?.toString() ?? '',
  );
  late final _end = TextEditingController(text: widget.edition.contentEndPage?.toString() ?? '');
  late final _length = TextEditingController(
    text: widget.edition.audioDurationOverride == null
        ? ''
        : formatDuration(widget.edition.audioDurationOverride!),
  );
  final _pointPage = TextEditingController();
  final _pointTime = TextEditingController();
  late final List<CalibrationPoint> _points = [...widget.edition.calibration];
  String? _error;

  @override
  void dispose() {
    for (final c in [_pages, _start, _end, _length, _pointPage, _pointTime]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addPoint() {
    final page = int.tryParse(_pointPage.text.trim());
    final raw = _pointTime.text.trim();
    final seconds = raw.contains(':') ? parseDuration(raw) : null;
    if (page == null || page <= 0 || seconds == null || seconds <= 0) {
      setState(() => _error = AppLocalizations.of(context).editionInvalid);
      return;
    }
    setState(() {
      _error = null;
      _points
        ..add(CalibrationPoint(page: page, audioSeconds: seconds))
        ..sort((a, b) => a.page.compareTo(b.page));
      _pointPage.clear();
      _pointTime.clear();
    });
  }

  static int? _number(TextEditingController c) =>
      c.text.trim().isEmpty ? null : int.tryParse(c.text.trim()) ?? -1;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final pages = _number(_pages);
    final start = _number(_start);
    final end = _number(_end);
    final rawLength = _length.text.trim();
    final length = rawLength.isEmpty
        ? null
        : (rawLength.contains(':') ? parseDuration(rawLength) : null) ?? -1;
    final bad =
        (pages != null && pages <= 0) ||
        (start != null && start < 0) ||
        (end != null && end <= 0) ||
        (start != null && end != null && end <= start) ||
        (length != null && length <= 0);
    if (bad) {
      setState(() => _error = l10n.editionInvalid);
      return;
    }
    final e = widget.edition;
    final navigator = Navigator.of(context);
    await ref
        .read(libraryRepositoryProvider)
        .saveEditionDetails(
          UserEdition(
            editionId: e.editionId,
            workId: e.workId,
            format: e.format,
            owned: e.owned,
            isbn13: e.isbn13,
            publisher: e.publisher,
            coverUrl: e.coverUrl,
            pageCount: e.pageCount,
            audioDurationSec: e.audioDurationSec,
            pageCountOverride: pages,
            audioDurationOverride: length,
            contentStartPage: start,
            contentEndPage: end,
            calibration: _points,
          ),
        );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const gap = SizedBox(height: ChapterSpacing.md);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_audio) ...[
          TextField(
            key: const Key('edition-length'),
            controller: _length,
            keyboardType: TextInputType.datetime,
            decoration: InputDecoration(labelText: l10n.editionLengthOverride),
          ),
          gap,
          Text(l10n.calibrationTitle, style: context.textTheme.titleSmall),
          Text(l10n.calibrationHelp, style: context.textTheme.bodySmall),
          for (final p in _points)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.calibrationRow(p.page, formatDuration(p.audioSeconds))),
              trailing: IconButton(
                tooltip: l10n.calibrationRemove,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(() => _points.remove(p)),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('point-page'),
                  controller: _pointPage,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.calibrationPage),
                ),
              ),
              const SizedBox(width: ChapterSpacing.sm),
              Expanded(
                child: TextField(
                  key: const Key('point-time'),
                  controller: _pointTime,
                  keyboardType: TextInputType.datetime,
                  decoration: InputDecoration(labelText: l10n.calibrationTime),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('point-add'),
              onPressed: _addPoint,
              child: Text(l10n.calibrationAdd),
            ),
          ),
        ] else ...[
          TextField(
            key: const Key('edition-pages'),
            controller: _pages,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.editionPageOverride),
          ),
          gap,
          TextField(
            key: const Key('edition-start'),
            controller: _start,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.editionContentStart),
          ),
          gap,
          TextField(
            key: const Key('edition-end'),
            controller: _end,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.editionContentEnd),
          ),
        ],
        if (_error != null) ...[
          gap,
          Text(_error!, key: const Key('edition-error'), style: context.textTheme.bodySmall),
        ],
        gap,
        ChapterButton(
          key: const Key('edition-save'),
          label: l10n.progressSave,
          expand: true,
          onPressed: _save,
        ),
      ],
    );
  }
}

/// Changes an audiobook edition the reader typed in. Saving makes it active.
/// Progress so far carries over as a fraction, labelled approximate.
Future<void> showAudiobookSheet(
  BuildContext context,
  WidgetRef ref,
  LibraryEntry entry,
  UserEdition existing,
) {
  final l10n = AppLocalizations.of(context);
  return showChapterSheet<void>(
    context: context,
    title: l10n.audioEditEdition,
    builder: (_) => _AudiobookForm(entry: entry, existing: existing),
  );
}

/// Adds a copy the reader owns, in any format. A book can have several.
Future<void> showAddEditionSheet(BuildContext context, CatalogWork work) => showChapterSheet<void>(
  context: context,
  title: AppLocalizations.of(context).editionAddTitle,
  builder: (_) => _AddEditionForm(work: work),
);

/// The catalog's editions of [format], English first; only English when any
/// exist. Audible also covers other audiobooks.
List<CatalogEdition> editionsForFormat(CatalogWork work, String format) {
  bool english(CatalogEdition e) => isEnglishLanguage(e.language);
  // Hardcover leaves many editions unlabelled: they could be either print format.
  final unlabelled = format == 'paperback' || format == 'hardcover'
      ? work.editions.where((e) => e.format == 'other')
      : const <CatalogEdition>[];
  final all = [
    ...work.editions.where(
      (e) => format == 'audible'
          ? e.format == 'audible' || e.format == 'audiobook'
          : e.format == format,
    ),
    ...unlabelled,
  ];
  final inEnglish = all.where(english).toList();
  return inEnglish.isNotEmpty ? inEnglish : all;
}

/// The page count, or for Audible the length, of [edition].
String editionValue(CatalogEdition? edition, String format) {
  if (edition == null) return '';
  if (format == 'audible') {
    final seconds = edition.audioDurationSec;
    return seconds == null ? '' : formatDuration(seconds);
  }
  final pages = edition.pageCount;
  return pages == null ? '' : '$pages';
}

class _AddEditionForm extends ConsumerStatefulWidget {
  const _AddEditionForm({required this.work});

  final CatalogWork work;

  @override
  ConsumerState<_AddEditionForm> createState() => _AddEditionFormState();
}

class _AddEditionFormState extends ConsumerState<_AddEditionForm> {
  static const _formats = ['paperback', 'hardcover', 'kindle', 'audible'];

  late CatalogEdition? _edition = editionsForFormat(widget.work, _formats.first).firstOrNull;
  late final _value = TextEditingController(text: editionValue(_edition, _formats.first));
  String _format = _formats.first;
  String? _error;

  bool get _isAudio => _format == 'audible';

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final raw = _value.text.trim();
    int? pages;
    int? seconds;
    if (_isAudio) {
      seconds = raw.contains(':') ? parseDuration(raw) : null;
      if (seconds == null || seconds <= 0 || seconds > 1000000) {
        setState(() => _error = l10n.audioInvalid);
        return;
      }
    } else if (raw.isNotEmpty) {
      pages = int.tryParse(raw);
      if (pages == null || pages <= 0 || pages > 20000) {
        setState(() => _error = l10n.editionPagesInvalid);
        return;
      }
    }
    final picked = _edition;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await ref
        .read(libraryRepositoryProvider)
        .setOwned(
          UserEdition(
            editionId: picked?.id ?? ref.read(idGeneratorProvider).newId(),
            workId: widget.work.id,
            format: picked == null || picked.format == 'other' ? _format : picked.format,
            owned: true,
            isbn13: picked?.isbn13,
            publisher: picked?.publisher,
            coverUrl: picked?.coverUrl,
            pageCount: pages,
            audioDurationSec: seconds,
          ),
          owned: true,
        );
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(l10n.editionAdded)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final choices = editionsForFormat(widget.work, _format);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: ChapterSpacing.sm,
          children: [
            for (final format in _formats)
              ChoiceChip(
                key: ValueKey('edition-format-$format'),
                label: Text(_formatName(format)),
                selected: _format == format,
                onSelected: (_) => setState(() {
                  _format = format;
                  _error = null;
                  _edition = editionsForFormat(widget.work, format).firstOrNull;
                  _value.text = editionValue(_edition, format);
                }),
              ),
          ],
        ),
        const SizedBox(height: ChapterSpacing.sm),
        SizedBox(
          height: bookRowHeight(context, coverWidth: 84),
          child: ListView.separated(
            key: const Key('edition-choices'),
            scrollDirection: Axis.horizontal,
            itemCount: choices.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: ChapterSpacing.sm),
            itemBuilder: (context, i) {
              if (i == choices.length) {
                return BookChoiceCard(
                  key: const Key('edition-not-listed'),
                  selected: _edition == null,
                  onTap: () => setState(() {
                    _edition = null;
                    _error = null;
                    _value.clear();
                  }),
                  child: SizedBox(
                    width: 84,
                    height: 126,
                    child: Center(child: Text(l10n.editionNotListed, textAlign: TextAlign.center)),
                  ),
                );
              }
              final e = choices[i];
              final value = editionValue(e, _format);
              final year = (e.publishedDate?.length ?? 0) >= 4
                  ? e.publishedDate!.substring(0, 4)
                  : null;
              return BookChoiceCard(
                key: ValueKey('edition-choice-${e.id}'),
                selected: _edition?.id == e.id,
                onTap: () => setState(() {
                  _edition = e;
                  _error = null;
                  _value.text = value;
                }),
                child: BookGridCard(
                  coverWidth: 84,
                  data: BookCardData(
                    title: e.publisher ?? _formatName(_format),
                    author: [
                      if (value.isNotEmpty) _isAudio ? value : l10n.bookPages(e.pageCount!),
                      ?year,
                    ].join(' · '),
                    coverUrl: e.coverUrl,
                    squareCover: hasSquareCover(_format),
                  ),
                ),
              );
            },
          ),
        ),
        if (_edition?.isbn13 != null) ...[
          const SizedBox(height: ChapterSpacing.xs),
          Text('ISBN ${_edition!.isbn13}', style: context.textTheme.bodySmall),
        ],
        const SizedBox(height: ChapterSpacing.md),
        TextField(
          key: const Key('edition-value'),
          controller: _value,
          keyboardType: _isAudio ? TextInputType.datetime : TextInputType.number,
          decoration: InputDecoration(
            labelText: _isAudio ? l10n.audioDuration : l10n.editionPagesOptional,
            errorText: _error,
          ),
        ),
        const SizedBox(height: ChapterSpacing.lg),
        ChapterButton(
          key: const Key('edition-save'),
          label: l10n.editionAdd,
          expand: true,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _AudiobookForm extends ConsumerStatefulWidget {
  const _AudiobookForm({required this.entry, required this.existing});

  final LibraryEntry entry;
  final UserEdition existing;

  @override
  ConsumerState<_AudiobookForm> createState() => _AudiobookFormState();
}

class _AudiobookFormState extends ConsumerState<_AudiobookForm> {
  late final _duration = TextEditingController(
    text: widget.existing.audioDurationSec == null
        ? ''
        : formatDuration(widget.existing.audioDurationSec!),
  );
  late String _format = widget.existing.format;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Typing replaces the length being corrected.
    _duration.selection = TextSelection(baseOffset: 0, extentOffset: _duration.text.length);
  }

  @override
  void dispose() {
    _duration.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final raw = _duration.text.trim();
    // Needs h:mm:ss or mm:ss: a bare number would be ambiguous.
    final seconds = raw.contains(':') ? parseDuration(raw) : null;
    if (seconds == null || seconds <= 0 || seconds > 1000000) {
      setState(() => _error = l10n.audioInvalid);
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final existing = widget.existing;
    await ref
        .read(libraryRepositoryProvider)
        .saveAudiobookEdition(
          UserEdition(
            editionId: existing.editionId,
            workId: widget.entry.workId,
            format: _format,
            owned: existing.owned,
            audioDurationSec: seconds,
          ),
        );
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(l10n.audioAdded)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: ChapterSpacing.sm,
          children: [
            ChoiceChip(
              label: Text(l10n.audioFormatAudible),
              selected: _format == 'audible',
              onSelected: (_) => setState(() => _format = 'audible'),
            ),
            ChoiceChip(
              label: Text(l10n.audioFormatOther),
              selected: _format == 'audiobook',
              onSelected: (_) => setState(() => _format = 'audiobook'),
            ),
          ],
        ),
        const SizedBox(height: ChapterSpacing.md),
        TextField(
          key: const Key('audio-duration'),
          controller: _duration,
          autofocus: true,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(labelText: l10n.audioDuration, errorText: _error),
        ),
        const SizedBox(height: ChapterSpacing.lg),
        ChapterButton(
          key: const Key('audio-save'),
          label: l10n.progressSave,
          expand: true,
          onPressed: _save,
        ),
      ],
    );
  }
}

/// The start and finish dates of one read: tap either to set or correct it.
class _ReadDates extends ConsumerWidget {
  const _ReadDates({required this.through});

  final ReadThrough through;

  // Midday, so the date stays the same in nearby time zones.
  static DateTime _midday(DateTime d) => DateTime(d.year, d.month, d.day, 12);

  Future<void> _pickStart(BuildContext context, WidgetRef ref) async {
    final now = ref.read(clockProvider).now();
    final finished = through.finishedAt?.toLocal();
    final last = finished ?? now;
    final started = through.startedAt?.toLocal();
    final repo = ref.read(libraryRepositoryProvider);
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: last,
      currentDate: now,
      initialDate: started != null && !started.isAfter(last) ? started : last,
    );
    if (picked != null) await repo.setStartDate(through.id, _midday(picked));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final format = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    final started = through.startedAt?.toLocal();
    final finished = through.finishedAt?.toLocal();
    Widget cell(Key key, String text, String label, VoidCallback onTap) => Expanded(
      child: InkWell(
        key: key,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(child: Text(text, style: context.textTheme.bodyMedium)),
              Icon(Icons.edit_calendar_outlined, size: 18, semanticLabel: label),
              const SizedBox(width: ChapterSpacing.sm),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        cell(
          ValueKey('read-started-${through.id}'),
          started == null ? l10n.startedNoDate : l10n.startedOn(format.format(started)),
          l10n.startChangeDate,
          () => unawaited(_pickStart(context, ref)),
        ),
        if (through.outcome == ReadThroughOutcome.finished)
          cell(
            ValueKey('read-finished-${through.id}'),
            finished == null ? l10n.finishedNoDate : l10n.finishedOn(format.format(finished)),
            l10n.finishChangeDate,
            () async {
              final repo = ref.read(libraryRepositoryProvider);
              final finish = await askFinishDate(context, ref, current: finished);
              if (finish != null) await repo.setFinishDate(through.id, finish);
            },
          )
        else
          const Spacer(),
      ],
    );
  }
}

/// Pages to go in a page-based edition of known length.
int? _pagesLeft(double fraction, EditionMetrics metrics) {
  final pages = metrics.pageCount;
  if (metrics.isAudio || pages == null || pages <= 0) return null;
  final left = ((1 - fraction) * pages).ceil();
  return left > 0 ? left : null;
}

class _FinishEstimate extends ConsumerWidget {
  const _FinishEstimate({required this.readThroughId});

  final String readThroughId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(progressLogProvider(readThroughId)).value;
    if (events == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider).now();
    final estimate = CompletionEstimator.estimate(events, now);
    if (estimate == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final date = DateFormat.MMMd(
      Localizations.localeOf(context).toString(),
    ).format(estimate.finishOn);
    return Padding(
      padding: const EdgeInsets.only(top: ChapterSpacing.xs),
      child: Text(l10n.progressFinishBy(date), style: context.textTheme.bodySmall),
    );
  }
}

class _BookSessions extends ConsumerWidget {
  const _BookSessions({required this.workId});

  final String workId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(bookSessionsProvider(workId)).value ?? const [];
    if (sessions.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: ChapterSpacing.lg),
        ChapterSectionHeader(title: l10n.sessionHistoryTitle),
        const SizedBox(height: ChapterSpacing.sm),
        ChapterCard(
          padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.lg),
          child: Column(
            children: [for (final s in sessions.take(5)) SessionHistoryTile(session: s)],
          ),
        ),
      ],
    );
  }
}
