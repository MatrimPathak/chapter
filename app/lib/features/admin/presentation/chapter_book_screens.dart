import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/book_language.dart';
import '../../catalog/domain/catalog_models.dart' show hasSquareCover, isAudioFormat, usesAsin;
import '../../library/domain/series_number.dart';
import '../domain/chapter_catalogue.dart';
import '../domain/chapter_forms.dart';
import 'admin_providers.dart';
import 'chapter_widgets.dart';

/// Your books, authors or series: the newest, or those matching a search,
/// each opening its form; Add makes a new one.
class ChapterListScreen extends ConsumerStatefulWidget {
  const ChapterListScreen({required this.kind, super.key});

  final ChapterKind kind;

  @override
  ConsumerState<ChapterListScreen> createState() => _ChapterListScreenState();
}

class _ChapterListScreenState extends ConsumerState<ChapterListScreen> {
  final _search = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, hint, empty, add, addRoute) = switch (widget.kind) {
      ChapterKind.books => (
        l10n.adminYourBooks,
        l10n.adminSearchBooksHint,
        l10n.adminBooksEmpty,
        l10n.adminAddBook,
        AppRoutes.adminChapterBook(null),
      ),
      ChapterKind.authors => (
        l10n.adminAuthorsTitle,
        l10n.adminSearchAuthorsHint,
        l10n.adminAuthorsEmpty,
        l10n.adminAddAuthor,
        AppRoutes.adminChapterAuthor(null),
      ),
      ChapterKind.series => (
        l10n.adminSeriesTitle,
        l10n.adminSearchSeriesHint,
        l10n.adminSeriesEmpty,
        l10n.adminAddSeries,
        AppRoutes.adminChapterSeries(null),
      ),
    };
    final AsyncValue<List<Widget>> rows = switch (widget.kind) {
      ChapterKind.books =>
        ref
            .watch(chapterBooksProvider(_query))
            .whenData((l) => [for (final b in l) _bookRow(context, b)]),
      ChapterKind.authors =>
        ref
            .watch(chapterAuthorsProvider(_query))
            .whenData((l) => [for (final a in l) _authorRow(context, a)]),
      ChapterKind.series =>
        ref
            .watch(chapterSeriesListProvider(_query))
            .whenData((l) => [for (final s in l) _seriesRow(context, s)]),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('chapter-add'),
        onPressed: () => context.push(addRoute),
        icon: const Icon(Icons.add_rounded),
        label: Text(add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              ChapterSpacing.gutter,
              ChapterSpacing.sm,
              ChapterSpacing.gutter,
              ChapterSpacing.sm,
            ),
            child: ChapterTextField(
              key: const Key('chapter-search'),
              controller: _search,
              hint: hint,
              prefixIcon: const Icon(Icons.search_rounded),
              textInputAction: TextInputAction.search,
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 300), () {
                  if (mounted) setState(() => _query = v.trim());
                });
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => refreshChapterCatalogue(ref),
              child: rows.when(
                loading: () => SkeletonScreen(
                  label: l10n.loading,
                  padding: EdgeInsets.zero,
                  children: [
                    for (var i = 0; i < 6; i++)
                      switch (widget.kind) {
                        ChapterKind.books => const SkeletonListTile(
                          meta: true,
                          trailing: Icon(Icons.chevron_right, color: Colors.transparent),
                        ),
                        ChapterKind.authors || ChapterKind.series => const SkeletonListRow(
                          leading: true,
                          titleFactor: 0.5,
                        ),
                      },
                  ],
                ),
                error: (e, _) => ErrorState(
                  message: remoteMessage(l10n, e),
                  retryLabel: l10n.retry,
                  onRetry: () => refreshChapterCatalogue(ref),
                ),
                data: (list) => list.isEmpty
                    ? ListView(
                        children: [
                          EmptyState(
                            icon: Icons.menu_book_outlined,
                            title: _query.isEmpty ? empty : l10n.adminNoMatches,
                            body: '',
                          ),
                        ],
                      )
                    : ListView(padding: const EdgeInsets.only(bottom: 96), children: list),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookRow(BuildContext context, ChapterBook b) {
    final l10n = AppLocalizations.of(context);
    final s = b.series.where((x) => x.isPrimary).firstOrNull ?? b.series.firstOrNull;
    final number = s?.positionLabel ?? formatSeriesNumber(s?.position);
    final isbn = b.editions.map((e) => e.isbn).nonNulls.firstOrNull;
    final asin = b.editions.map((e) => e.asin).nonNulls.firstOrNull;
    return BookListTile(
      key: ValueKey('chapter-book-${b.id}'),
      data: BookCardData(
        title: b.title,
        author: b.authorLine.isEmpty ? null : b.authorLine,
        coverUrl: b.listCover,
        seriesLine: s == null ? null : (number == null ? s.name : '${s.name} #$number'),
        caption: [
          b.firstPublishedDate?.substring(0, 4),
          if (isbn != null) 'ISBN $isbn' else if (asin != null) 'ASIN $asin',
          if (b.editions.length > 1) l10n.adminEditionsCount(b.editions.length),
        ].nonNulls.join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(AppRoutes.adminChapterBook(b.id)),
    );
  }

  Widget _authorRow(BuildContext context, ChapterAuthor a) => ListTile(
    key: ValueKey('chapter-author-${a.id}'),
    leading: AuthorPhoto(url: a.photoUrl, name: a.name, radius: 22),
    title: Text(a.name),
    subtitle: a.disambiguation == null ? null : Text(a.disambiguation!),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => context.push(AppRoutes.adminChapterAuthor(a.id)),
  );

  Widget _seriesRow(BuildContext context, ChapterSeries s) {
    final l10n = AppLocalizations.of(context);
    final status = switch (s.isCompleted) {
      true => l10n.adminSeriesStatusComplete,
      false => l10n.adminSeriesStatusOngoing,
      null => null,
    };
    final planned = s.plannedCount == null ? null : l10n.adminPlannedBooks(s.plannedCount!);
    final line = [status, planned].nonNulls.join(' · ');
    return ListTile(
      key: ValueKey('chapter-series-${s.id}'),
      leading: const Icon(Icons.layers_outlined),
      title: Text(s.name),
      subtitle: line.isEmpty ? null : Text(line),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(AppRoutes.adminChapterSeries(s.id)),
    );
  }
}

/// Adds a book to your catalogue ([id] `null`) with its editions, or edits
/// one: its details, series, editions and parts, as on the admin website.
class ChapterBookScreen extends ConsumerWidget {
  const ChapterBookScreen({required this.id, this.partOf, super.key});

  final String? id;

  /// Adding: the book the new one is a part of.
  final String? partOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bookId = id ?? partOf;
    if (bookId == null) return const _BookForm(book: null);
    final title = id == null ? l10n.adminAddPart : l10n.adminEditBook;
    return ref
        .watch(chapterBookProvider(bookId))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: SkeletonForm(label: l10n.loading),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: ErrorState(
              message: remoteMessage(l10n, e),
              retryLabel: l10n.retry,
              onRetry: () => ref.invalidate(chapterBookProvider(bookId)),
            ),
          ),
          data: (book) => id == null
              ? _BookForm(key: ValueKey(book), book: null, whole: book)
              : _BookForm(key: ValueKey(book), book: book),
        );
  }
}

class _BookForm extends ConsumerStatefulWidget {
  const _BookForm({required this.book, this.whole, super.key});

  final ChapterBook? book;

  /// Adding a part: the book it's a part of. What comes from there isn't
  /// asked.
  final ChapterBook? whole;

  @override
  ConsumerState<_BookForm> createState() => _BookFormState();
}

class _BookFormState extends ConsumerState<_BookForm> {
  late final BookDraft? _before = widget.book == null ? null : BookDraft.of(widget.book!);
  late final _title = TextEditingController(text: _before?.title);
  late final _subtitle = TextEditingController(text: _before?.subtitle);
  late final _published = TextEditingController(text: _before?.firstPublishedDate);
  late final _cover = TextEditingController(text: _before?.coverUrl);
  late final _description = TextEditingController(text: _before?.description);
  final _genreText = TextEditingController();
  final _tropeText = TextEditingController();
  final _moodText = TextEditingController();
  late List<PickedRecord> _authors = [...?_before?.authors];
  late List<String> _genres = [...?_before?.genres];
  late List<String> _tropes = [...?_before?.tropes];
  late List<String> _moods = [...?_before?.moods];
  late List<SeriesRowDraft> _series = [...?_before?.series];
  late String? _defaultEdition = _before?.defaultEditionId;
  late String _language = _before?.language ?? widget.whole?.originalLanguage ?? '';
  late final _partNumber = TextEditingController(
    text: (widget.book?.partOf?.number ?? widget.whole?.nextPartNumber)?.toString(),
  );

  String? get _wholeId => widget.whole?.id ?? widget.book?.partOf?.bookId;

  /// The add page's editions.
  final List<EditionDraft> _drafts = [const EditionDraft()];

  /// Keeps each draft's fields when one above it is removed.
  final List<int> _draftIds = [0];
  int _nextDraftId = 1;
  bool _saving = false;
  String? _error;

  static const _maxSeries = 5;

  @override
  void initState() {
    super.initState();
    // Edition 1's greyed-out details follow the book's.
    for (final c in [_title, _subtitle, _published, _cover, _description]) {
      c.addListener(_bookChanged);
    }
  }

  void _bookChanged() {
    if (widget.book == null) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _subtitle,
      _published,
      _cover,
      _description,
      _genreText,
      _tropeText,
      _moodText,
      _partNumber,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  BookDraft get _draft => BookDraft(
    title: _title.text,
    subtitle: _subtitle.text,
    language: _language,
    firstPublishedDate: _published.text,
    coverUrl: _cover.text,
    description: _description.text,
    authors: _authors,
    genres: withPending(_genres, _genreText.text),
    tropes: withPending(_tropes, _tropeText.text),
    moods: withPending(_moods, _moodText.text),
    series: _series,
    defaultEditionId: _defaultEdition,
  );

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final book = widget.book;
    final draft = _draft;
    var editions = const <Map<String, Object?>>[];
    if (book == null) {
      final built = buildDraftEditions(_drafts, draft);
      if (built is FormProblem) {
        final n = int.parse(built.field.substring(7, built.field.indexOf('.'))) + 1;
        setState(
          () => _error = l10n.adminEditionProblem(
            n,
            formErrorText(l10n, built.error, built.field.split('.').last),
          ),
        );
        return;
      }
      editions = [
        for (final e in (built as FormFields).fields['editions']! as List<Object?>)
          e! as Map<String, Object?>,
      ];
    }
    final plain = buildBookFields(draft, before: _before, editions: editions);
    final built = plain is FormFields && _wholeId != null
        ? asPart(
            plain.fields,
            wholeId: _wholeId!,
            number: _partNumber.text,
            before: book?.partOf?.number,
          )
        : plain;
    if (built is FormProblem) {
      setState(() => _error = formErrorText(l10n, built.error, built.field));
      return;
    }
    final fields = (built as FormFields).fields;
    if (book != null && fields.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminNothingChanged)));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await ref.read(adminRepositoryProvider).saveChapterBook(fields, id: book?.id);
      refreshChapterCatalogue(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.adminSavedToCatalogue)));
      if (widget.whole != null && context.canPop()) {
        // Back to the book, which now lists it.
        context.pop();
      } else if (book == null) {
        context.pushReplacement(AppRoutes.adminChapterBook(saved.id));
      } else {
        setState(() => _saving = false);
      }
    } on Object catch (e) {
      setState(() {
        _saving = false;
        _error = remoteMessage(l10n, e);
      });
    }
  }

  Future<void> _pickAuthor() async {
    final picked = await showRecordPicker(context, PickerKind.author);
    if (picked != null && !_authors.contains(picked)) {
      setState(() => _authors = [..._authors, picked]);
    }
  }

  Future<void> _pickSeries(int index) async {
    final picked = await showRecordPicker(context, PickerKind.series);
    if (picked != null) {
      setState(() => _series = [..._series]..[index] = _series[index].copyWith(series: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final book = widget.book;
    final isNew = book == null;
    final enabled = !_saving;
    final whole = widget.whole;
    final isPart = _wholeId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(switch ((isNew, isPart)) {
          (true, true) => l10n.adminAddPart,
          (true, false) => l10n.adminAddBook,
          _ => l10n.adminEditBook,
        }),
        actions: [
          if (book != null)
            IconButton(
              key: const Key('chapter-delete'),
              tooltip: l10n.adminDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final router = GoRouter.of(context);
                final deleted = await confirmAndDelete(
                  context,
                  ref,
                  title: l10n.adminDeleteBookTitle,
                  body: l10n.adminDeleteBookBody,
                  delete: () =>
                      ref.read(adminRepositoryProvider).deleteChapter(ChapterKind.books, book.id),
                );
                if (deleted) router.pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(ChapterSpacing.gutter),
        children: [
          if (whole != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: BookCover(title: whole.title, imageUrl: whole.listCover, width: 40),
              title: Text(l10n.adminNewPartOf(whole.title)),
              subtitle: Text(l10n.adminPartInherits),
            ),
          if (book?.partOf case final link?)
            ListTile(
              key: const Key('chapter-part-of'),
              contentPadding: EdgeInsets.zero,
              leading: BookCover(title: link.title, imageUrl: link.coverUrl, width: 40),
              title: Text(l10n.adminPartOf(link.number, link.title)),
              subtitle: Text(l10n.adminPartInherits),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => unawaited(context.push(AppRoutes.adminChapterBook(link.bookId))),
            ),
          ChapterSectionHeader(title: isPart ? l10n.adminThePart : l10n.adminTheBook),
          if (isPart)
            CatalogueField(
              id: 'partNumber',
              controller: _partNumber,
              label: l10n.adminPartNumber,
              type: TextInputType.number,
              enabled: enabled,
            ),
          CatalogueField(
            id: 'title',
            controller: _title,
            label: l10n.adminBookTitle,
            enabled: enabled,
          ),
          CatalogueField(
            id: 'subtitle',
            controller: _subtitle,
            label: l10n.adminSubtitle,
            enabled: enabled,
          ),
          if (!isPart) ...[
            _AuthorsField(
              authors: _authors,
              onAdd: enabled ? () => unawaited(_pickAuthor()) : null,
              onRemove: (a) => setState(() => _authors = [..._authors]..remove(a)),
            ),
            LanguageField(
              id: 'language',
              label: l10n.adminOriginalLanguage,
              helper: l10n.adminOriginalLanguageHint,
              emptyLabel: l10n.adminLanguageNotSet,
              value: _language,
              onChanged: enabled ? (v) => setState(() => _language = v) : null,
            ),
          ],
          CatalogueField(
            id: 'firstPublishedDate',
            controller: _published,
            label: l10n.adminPublished,
            hint: l10n.adminDateHint,
            enabled: enabled,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CatalogueField(
                  id: 'coverUrl',
                  controller: _cover,
                  label: l10n.adminCoverUrl,
                  hint: l10n.adminCoverHint,
                  type: TextInputType.url,
                  enabled: enabled,
                ),
              ),
              const SizedBox(width: ChapterSpacing.md),
              CoverPreview(
                controller: _cover,
                title: _title.text,
                fallback:
                    book?.shownEdition?.coverUrl ?? book?.partOf?.coverUrl ?? whole?.listCover,
              ),
            ],
          ),
          if (!isPart)
            ChipListField(
              id: 'genres',
              label: l10n.adminGenres,
              hint: l10n.adminGenresHint,
              values: _genres,
              text: _genreText,
              onChanged: (v) => setState(() => _genres = v),
            ),
          if (whole == null) ...[
            ChipListField(
              id: 'tropes',
              label: l10n.adminTropes,
              hint: l10n.adminTropesHint,
              values: _tropes,
              text: _tropeText,
              quiet: true,
              onChanged: (v) => setState(() => _tropes = v),
            ),
            ChipListField(
              id: 'moods',
              label: l10n.adminMoods,
              hint: l10n.adminMoodsHint,
              values: _moods,
              text: _moodText,
              quiet: true,
              onChanged: (v) => setState(() => _moods = v),
            ),
          ],
          CatalogueField(
            id: 'description',
            controller: _description,
            label: l10n.adminDescription,
            lines: 6,
            enabled: enabled,
          ),
          Text(l10n.adminPlainTextNote, style: context.textTheme.bodySmall),
          if (isPart) Text(l10n.adminPartFallback, style: context.textTheme.bodySmall),
          if (book != null && book.editions.length > 1) ...[
            const SizedBox(height: ChapterSpacing.md),
            DropdownButtonFormField<String>(
              key: const Key('chapter-default-edition'),
              initialValue: _defaultEdition ?? book.editions.first.id,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.adminDefaultEdition,
                helperText: l10n.adminDefaultEditionHint,
              ),
              items: [
                for (final e in book.editions)
                  DropdownMenuItem(value: e.id, child: Text(editionLabel(l10n, e, book))),
              ],
              onChanged: enabled ? (v) => setState(() => _defaultEdition = v) : null,
            ),
          ],
          const SizedBox(height: ChapterSpacing.xl),
          if (!isPart) ...[
            ChapterSectionHeader(title: l10n.adminSeries),
            for (final (i, row) in _series.indexed) _seriesRow(context, i, row),
            if (_series.length < _maxSeries)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('chapter-add-series-row'),
                  onPressed: enabled
                      ? () => setState(() => _series = [..._series, const SeriesRowDraft()])
                      : null,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(_series.isEmpty ? l10n.adminAddToSeries : l10n.adminAddAnotherSeries),
                ),
              ),
            const SizedBox(height: ChapterSpacing.xl),
          ],
          ChapterSectionHeader(title: l10n.adminEditions),
          if (book == null) ..._draftEditions(context) else _ExistingEditions(book: book),
          if (book != null && !isPart) ...[
            const SizedBox(height: ChapterSpacing.xl),
            ChapterSectionHeader(title: l10n.adminParts),
            _Parts(book: book),
            const SizedBox(height: ChapterSpacing.xl),
            ChapterSectionHeader(title: l10n.adminContains),
            _Contains(book: book),
          ],
          FormErrorText(_error),
          const SizedBox(height: ChapterSpacing.xl),
          ChapterButton(
            key: const Key('chapter-save'),
            label: isNew ? l10n.adminAddToCatalogue : l10n.adminSaveChanges,
            expand: true,
            isLoading: _saving,
            onPressed: () => unawaited(_save()),
          ),
        ],
      ),
    );
  }

  Widget _seriesRow(BuildContext context, int i, SeriesRowDraft row) {
    final l10n = AppLocalizations.of(context);
    void update(SeriesRowDraft next) => setState(() => _series = [..._series]..[i] = next);
    return ChapterCard(
      key: ValueKey('chapter-series-row-$i'),
      padding: const EdgeInsets.all(ChapterSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: ValueKey('chapter-series-pick-$i'),
                  style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
                  onPressed: _saving ? null : () => unawaited(_pickSeries(i)),
                  icon: const Icon(Icons.layers_outlined),
                  label: Text(
                    row.series?.name ?? l10n.adminChooseSeries,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.adminRemove,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(() => _series = [..._series]..removeAt(i)),
              ),
            ],
          ),
          const SizedBox(height: ChapterSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  key: ValueKey('chapter-series-number-$i'),
                  initialValue: row.position,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l10n.adminSeriesNumber),
                  onChanged: (v) => _series[i] = _series[i].copyWith(position: v),
                ),
              ),
              const SizedBox(width: ChapterSpacing.md),
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<SeriesRole>(
                  initialValue: row.role,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.adminSeriesRole),
                  items: [
                    DropdownMenuItem(value: SeriesRole.auto, child: Text(l10n.adminRoleAuto)),
                    DropdownMenuItem(value: SeriesRole.main, child: Text(l10n.adminRoleMain)),
                    DropdownMenuItem(value: SeriesRole.extra, child: Text(l10n.adminRoleExtra)),
                  ],
                  onChanged: (v) => update(row.copyWith(role: v)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _draftEditions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final book = _draft;
    return [
      for (var i = 0; i < _drafts.length; i++)
        Padding(
          key: ValueKey('chapter-draft-edition-$i'),
          padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
          child: ChapterCard(
            padding: const EdgeInsets.all(ChapterSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l10n.adminEditionN(i + 1), style: context.textTheme.titleMedium),
                    ),
                    if (i > 0)
                      IconButton(
                        tooltip: l10n.adminRemove,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() {
                          _drafts.removeAt(i);
                          _draftIds.removeAt(i);
                        }),
                      ),
                  ],
                ),
                EditionFields(
                  key: ValueKey('draft-${_draftIds[i]}'),
                  prefix: 'edition$i',
                  initial: _drafts[i],
                  shown: i == 0 ? bookAsEdition(book) : effectiveDraft(_drafts, 0, book),
                  shownKeys: i == 0 ? editionBookKeys : editionFirstKeys,
                  note: i == 0 ? l10n.adminEditionFirstNote : l10n.adminEditionOtherNote,
                  shownFrom: i == 0 ? l10n.adminFromBook : l10n.adminFromEditionOne,
                  book: bookAsEdition(book),
                  originalLanguage: i == 0 ? book.language : originalLanguageOf(_drafts, book),
                  title: _title.text,
                  enabled: !_saving,
                  onChanged: (d) {
                    _drafts[i] = d;
                    // Later editions grey out Edition 1's details.
                    if (i == 0 && _drafts.length > 1) setState(() {});
                  },
                ),
              ],
            ),
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('chapter-add-draft-edition'),
          onPressed: _saving
              ? null
              : () => setState(() {
                  _drafts.add(const EditionDraft());
                  _draftIds.add(_nextDraftId++);
                }),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.adminAddAnotherEdition),
        ),
      ),
    ];
  }
}

/// "Paperback · Penguin · 2015" for an edition.
String editionLabel(AppLocalizations l10n, ChapterEdition e, ChapterBook book) => [
  e.title,
  formatLabel(l10n, e.format),
  e.publisher,
  e.publishedDate?.substring(0, 4),
  if (e.language != null) languageName(e.language) ?? e.language,
].nonNulls.join(' · ');

String formatLabel(AppLocalizations l10n, String format) => switch (format) {
  'paperback' => l10n.adminFormatPaperback,
  'hardcover' => l10n.adminFormatHardcover,
  'massMarket' => l10n.adminFormatMassMarket,
  'ebook' => l10n.adminFormatEbook,
  'kindle' => l10n.adminFormatKindle,
  'epub' => l10n.adminFormatEpub,
  'audiobook' => l10n.adminFormatAudiobook,
  'audible' => l10n.adminFormatAudible,
  _ => l10n.adminFormatOther,
};

/// The picked authors as chips, and a button to pick another.
class _AuthorsField extends StatelessWidget {
  const _AuthorsField({required this.authors, required this.onAdd, required this.onRemove});

  final List<PickedRecord> authors;
  final VoidCallback? onAdd;
  final ValueChanged<PickedRecord> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.adminAuthors, style: context.textTheme.labelLarge),
          const SizedBox(height: ChapterSpacing.xs),
          Wrap(
            spacing: ChapterSpacing.xs,
            runSpacing: ChapterSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final a in authors)
                InputChip(
                  key: ValueKey('chapter-author-chip-${a.id}'),
                  avatar: const Icon(Icons.person_outline_rounded, size: 18),
                  label: Text(a.name),
                  onDeleted: onAdd == null ? null : () => onRemove(a),
                ),
              ActionChip(
                key: const Key('chapter-add-author'),
                avatar: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.adminAddAuthor),
                onPressed: onAdd,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One edition's fields, shared by the add page's editions and the edition
/// screen. Empty fields in [shownKeys] show [shown]'s value as their hint
/// (what the edition uses unless something else is typed); one in another
/// language shows [editionSource]'s instead.
class EditionFields extends StatefulWidget {
  const EditionFields({
    required this.prefix,
    required this.initial,
    required this.onChanged,
    super.key,
    this.shown = const EditionDraft(),
    this.shownKeys = const {},
    this.book = const EditionDraft(),
    this.note,
    this.title = '',
    this.enabled = true,
    this.originalLanguage,
    this.shownFrom,
  });

  final String prefix;

  /// Whose details [shown] are, for the language list ("Edition 1").
  final String? shownFrom;

  /// The book's original language; an edition in another is a translation.
  final String? originalLanguage;
  final EditionDraft initial;
  final EditionDraft shown;
  final Set<String> shownKeys;

  /// The book's own details.
  final EditionDraft book;

  /// What empty fields use; a translation says what it needs instead.
  final String? note;
  final String title;
  final bool enabled;
  final ValueChanged<EditionDraft> onChanged;

  @override
  State<EditionFields> createState() => _EditionFieldsState();
}

class _EditionFieldsState extends State<EditionFields> {
  late final Map<String, TextEditingController> _c = {
    for (final (k, v) in [
      ('title', widget.initial.title),
      ('subtitle', widget.initial.subtitle),
      ('asin', widget.initial.asin),
      ('isbn', widget.initial.isbn),
      ('publisher', widget.initial.publisher),
      ('publishedDate', widget.initial.publishedDate),
      ('pageCount', widget.initial.pageCount),
      ('coverUrl', widget.initial.coverUrl),
      ('audioLength', widget.initial.audioLength),
      ('narrators', widget.initial.narrators),
      ('illustrators', widget.initial.illustrators),
      ('translators', widget.initial.translators),
      ('description', widget.initial.description),
    ])
      k: TextEditingController(text: v),
  };
  late String _format = widget.initial.format;
  late String _language = widget.initial.language;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  EditionDraft get _draft => EditionDraft(
    title: _c['title']!.text,
    subtitle: _c['subtitle']!.text,
    format: _format,
    asin: _c['asin']!.text,
    isbn: _c['isbn']!.text,
    publisher: _c['publisher']!.text,
    publishedDate: _c['publishedDate']!.text,
    pageCount: _c['pageCount']!.text,
    language: _language,
    coverUrl: _c['coverUrl']!.text,
    audioLength: _c['audioLength']!.text,
    narrators: _c['narrators']!.text,
    illustrators: _c['illustrators']!.text,
    translators: _c['translators']!.text,
    description: _c['description']!.text,
  );

  void _changed() => widget.onChanged(_draft);

  ({EditionDraft base, Set<String> keys, bool translated}) get _source => editionSource(
    _draft,
    base: widget.shown,
    keys: widget.shownKeys,
    book: widget.book,
    original: widget.originalLanguage,
  );

  /// The hint for [key]: what the edition shows when it's left empty.
  String? _shown(String key, String? hint) {
    final (base: s, :keys, translated: _) = _source;
    final v = switch (key) {
      'title' => s.title,
      'subtitle' => s.subtitle,
      'coverUrl' => s.coverUrl,
      'publishedDate' => s.publishedDate,
      'publisher' => s.publisher,
      'pageCount' => s.pageCount,
      'description' => s.description,
      // Not for an audiobook, which takes none.
      'illustrators' when !isAudioFormat(_format) => s.illustrators,
      _ => '',
    };
    final uses = key == 'description' || keys.contains(key);
    return uses && v.trim().isNotEmpty ? v.trim() : hint;
  }

  Widget _field(String key, String label, {String? hint, TextInputType? type, int lines = 1}) =>
      CatalogueField(
        id: '${widget.prefix}-$key',
        controller: _c[key]!,
        label: label,
        hint: _shown(key, hint),
        type: type,
        lines: lines,
        enabled: widget.enabled,
        onChanged: (_) => _changed(),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAudio = isAudioFormat(_format);
    final shownLanguage = widget.shownKeys.contains('language') ? widget.shown.language : '';
    final (:base, :keys, :translated) = _source;
    String nameOf(String code) => languageName(code) ?? code;
    final note = translated
        ? l10n.adminTranslationNote(
            nameOf(widget.originalLanguage!),
            nameOf(_language.isEmpty ? shownLanguage : _language),
          )
        : widget.note;
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: ChapterSpacing.md),
        Expanded(child: b),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (note != null) ...[
          Text(note, style: context.textTheme.bodySmall),
          const SizedBox(height: ChapterSpacing.md),
        ],
        _field('title', l10n.adminEditionTitle),
        _field('subtitle', l10n.adminEditionSubtitle),
        Padding(
          padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
          child: DropdownButtonFormField<String>(
            key: ValueKey('chapter-field-${widget.prefix}-format'),
            initialValue: _format,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.adminFormat),
            items: [
              for (final f in chapterFormats)
                DropdownMenuItem(value: f, child: Text(formatLabel(l10n, f))),
            ],
            onChanged: widget.enabled
                ? (v) {
                    setState(() => _format = v ?? _format);
                    _changed();
                  }
                : null,
          ),
        ),
        pair(
          usesAsin(_format)
              ? _field('asin', l10n.adminAsin, hint: l10n.adminAsinHint)
              : _field(
                  'isbn',
                  l10n.adminIsbn,
                  hint: l10n.adminIsbnHint,
                  type: TextInputType.number,
                ),
          _field('publisher', l10n.adminPublisher),
        ),
        pair(
          _field('publishedDate', l10n.adminEditionPublished, hint: l10n.adminDateHint),
          isAudio
              ? _field('audioLength', l10n.adminAudioLength, hint: l10n.adminAudioLengthHint)
              : _field('pageCount', l10n.adminPages, type: TextInputType.number),
        ),
        LanguageField(
          id: '${widget.prefix}-language',
          label: l10n.adminLanguage,
          emptyLabel: shownLanguage.isEmpty
              ? l10n.adminLanguageNotSet
              : l10n.adminLanguageSame(
                  widget.shownFrom ?? l10n.adminFromEditionOne,
                  nameOf(shownLanguage),
                ),
          value: _language,
          onChanged: widget.enabled
              ? (v) {
                  setState(() => _language = v);
                  _changed();
                }
              : null,
        ),
        if (isAudio) _field('narrators', l10n.adminNarrators, hint: l10n.adminCommaHint),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _field(
                'coverUrl',
                l10n.adminCoverUrl,
                hint: 'https://',
                type: TextInputType.url,
              ),
            ),
            const SizedBox(width: ChapterSpacing.md),
            CoverPreview(
              controller: _c['coverUrl']!,
              title: widget.title,
              fallback: keys.contains('coverUrl') ? base.coverUrl : null,
              square: isAudio,
              fallbackSquare: hasSquareCover(base.format),
            ),
          ],
        ),
        _field('description', l10n.adminEditionDescription, lines: 4),
        if (translated)
          pair(
            _field('illustrators', l10n.adminIllustrators, hint: l10n.adminCommaHint),
            _field('translators', l10n.adminTranslators, hint: l10n.adminCommaHint),
          )
        else
          _field('illustrators', l10n.adminIllustrators, hint: l10n.adminCommaHint),
      ],
    );
  }
}

/// A saved book's editions: each opens the edition screen; Add an edition.
class _ExistingEditions extends StatelessWidget {
  const _ExistingEditions({required this.book});

  final ChapterBook book;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void open(ChapterEdition? e) => unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChapterEditionScreen(book: book, edition: e),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in book.editions)
          ListTile(
            key: ValueKey('chapter-edition-${e.id}'),
            contentPadding: EdgeInsets.zero,
            leading: BookCover(
              title: e.title ?? book.title,
              imageUrl: e.coverUrl ?? book.coverUrl,
              width: 40,
              // Its own cover; without one it shows the book's, a print one.
              square: e.coverUrl != null && hasSquareCover(e.format),
            ),
            title: Text(e.title ?? book.title),
            subtitle: Text(
              [
                editionLabel(l10n, e, book),
                if (e.asin != null) 'ASIN ${e.asin}',
                if (e.isbn != null) 'ISBN ${e.isbn}',
                if (formatDuration(e.audioDurationSec) case final d when d.isNotEmpty) d,
                if (e.people(ContributorRole.narrator) case final n when n.isNotEmpty)
                  l10n.adminNarratedBy(n.join(', ')),
                if (e.id == book.shownEdition?.id) l10n.adminShownFirst,
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => open(e),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('chapter-add-edition'),
            onPressed: () => open(null),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.adminAddEditionButton),
          ),
        ),
      ],
    );
  }
}

/// The books a saved [book] is also published as, and ways to add one.
class _Parts extends ConsumerWidget {
  const _Parts({required this.book});

  final ChapterBook book;

  Future<void> _link(BuildContext context) async {
    final picked = await showRecordPicker(context, PickerKind.book, partOf: book.id);
    if (picked == null || !context.mounted) return;
    await showChapterSheet<void>(
      context: context,
      title: AppLocalizations.of(context).adminLinkAsPart,
      builder: (_) => _LinkPart(whole: book, part: picked),
    );
  }

  Future<void> _unlink(BuildContext context, WidgetRef ref, ChapterBookSummary part) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showChapterConfirmDialog(
      context: context,
      title: l10n.adminUnlinkTitle(part.title),
      body: l10n.adminUnlinkBody,
      confirmLabel: l10n.adminUnlink,
      cancelLabel: MaterialLocalizations.of(context).cancelButtonLabel,
    );
    if (!ok) return;
    try {
      await ref.read(adminRepositoryProvider).unlinkPart(part.id);
      if (context.mounted) refreshChapterCatalogue(ref);
      messenger.showSnackBar(SnackBar(content: Text(l10n.adminUnlinked)));
    } on Object catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(remoteMessage(l10n, e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.adminPartsHint, style: context.textTheme.bodySmall),
        for (final p in book.parts)
          ListTile(
            key: ValueKey('chapter-part-${p.id}'),
            contentPadding: EdgeInsets.zero,
            leading: BookCover(title: p.title, imageUrl: p.coverUrl, width: 40),
            title: Text(l10n.adminPartTitled(p.partNumber ?? 1, p.title)),
            subtitle: Text(
              p.editionCount == 0
                  ? l10n.adminNoEditionsYet
                  : l10n.adminEditionsCount(p.editionCount),
            ),
            trailing: IconButton(
              key: ValueKey('chapter-unlink-${p.id}'),
              tooltip: l10n.adminUnlink,
              icon: const Icon(Icons.link_off_rounded),
              onPressed: () => unawaited(_unlink(context, ref, p)),
            ),
            onTap: () => unawaited(context.push(AppRoutes.adminChapterBook(p.id))),
          ),
        Wrap(
          children: [
            TextButton.icon(
              key: const Key('chapter-add-part'),
              onPressed: () => unawaited(context.push(AppRoutes.adminChapterPart(book.id))),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.adminAddPart),
            ),
            TextButton.icon(
              key: const Key('chapter-link-part'),
              onPressed: () => unawaited(_link(context)),
              icon: const Icon(Icons.link_rounded),
              label: Text(l10n.adminLinkPart),
            ),
          ],
        ),
      ],
    );
  }
}

/// The books a saved [book] collects, like Find Me's two novellas, and a
/// way to add one.
class _Contains extends ConsumerWidget {
  const _Contains({required this.book});

  final ChapterBook book;

  List<String> get _ids => [for (final b in book.contained) b.id];

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    List<String> ids,
    String Function(AppLocalizations) done,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(adminRepositoryProvider).setContained(book.id, ids);
      if (context.mounted) refreshChapterCatalogue(ref);
      messenger.showSnackBar(SnackBar(content: Text(done(l10n))));
    } on Object catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(remoteMessage(l10n, e))));
    }
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final picked = await showRecordPicker(
      context,
      PickerKind.book,
      collectedBy: book.id,
      exclude: _ids.toSet(),
    );
    if (picked == null || !context.mounted) return;
    await _save(context, ref, [..._ids, picked.id], (l10n) => l10n.adminContainedAdded);
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, ChapterBookSummary b) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showChapterConfirmDialog(
      context: context,
      title: l10n.adminRemoveContainedTitle(b.title, book.title),
      body: l10n.adminRemoveContainedBody,
      confirmLabel: l10n.adminRemoveContained,
      cancelLabel: MaterialLocalizations.of(context).cancelButtonLabel,
    );
    if (!ok || !context.mounted) return;
    await _save(context, ref, [
      for (final id in _ids)
        if (id != b.id) id,
    ], (l10n) => l10n.adminContainedRemoved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.adminContainsHint, style: context.textTheme.bodySmall),
        for (final b in book.contained)
          ListTile(
            key: ValueKey('chapter-contained-${b.id}'),
            contentPadding: EdgeInsets.zero,
            leading: BookCover(title: b.title, imageUrl: b.coverUrl, width: 40),
            title: Text(b.title),
            subtitle: b.authors.isEmpty ? null : Text(b.authors.join(', ')),
            trailing: IconButton(
              key: ValueKey('chapter-remove-contained-${b.id}'),
              tooltip: l10n.adminRemoveContained,
              icon: const Icon(Icons.remove_circle_outline_rounded),
              onPressed: () => unawaited(_remove(context, ref, b)),
            ),
            onTap: () => unawaited(context.push(AppRoutes.adminChapterBook(b.id))),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('chapter-add-contained'),
            onPressed: () => unawaited(_add(context, ref)),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.adminAddContained),
          ),
        ),
      ],
    );
  }
}

/// Makes a book already in the catalogue a part of [whole].
class _LinkPart extends ConsumerStatefulWidget {
  const _LinkPart({required this.whole, required this.part});

  final ChapterBook whole;
  final PickedRecord part;

  @override
  ConsumerState<_LinkPart> createState() => _LinkPartState();
}

class _LinkPartState extends ConsumerState<_LinkPart> {
  late final _number = TextEditingController(text: '${widget.whole.nextPartNumber}');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final number = partNumberFrom(_number.text);
    if (number == null) {
      setState(() => _error = l10n.adminInvalidPartNumber);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .linkPart(widget.part.id, wholeId: widget.whole.id, number: number);
      if (!mounted) return;
      refreshChapterCatalogue(ref);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminPartLinked)));
      Navigator.of(context).pop();
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = remoteMessage(l10n, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.part.name, style: context.textTheme.titleMedium),
        const SizedBox(height: ChapterSpacing.md),
        CatalogueField(
          id: 'linkPartNumber',
          controller: _number,
          label: l10n.adminPartNumber,
          type: TextInputType.number,
          enabled: !_saving,
        ),
        Text(l10n.adminLinkPartNote, style: context.textTheme.bodySmall),
        FormErrorText(_error),
        const SizedBox(height: ChapterSpacing.lg),
        ChapterButton(
          key: const Key('chapter-link-save'),
          label: l10n.adminLinkAsPart,
          expand: true,
          isLoading: _saving,
          onPressed: () => unawaited(_save()),
        ),
      ],
    );
  }
}

/// Adds an edition to a saved [book] ([edition] `null`), or edits or
/// removes one.
class ChapterEditionScreen extends ConsumerStatefulWidget {
  const ChapterEditionScreen({required this.book, required this.edition, super.key});

  final ChapterBook book;
  final ChapterEdition? edition;

  @override
  ConsumerState<ChapterEditionScreen> createState() => _ChapterEditionScreenState();
}

class _ChapterEditionScreenState extends ConsumerState<ChapterEditionScreen> {
  late final EditionDraft? _before = widget.edition == null
      ? null
      : EditionDraft.of(widget.edition!);
  late EditionDraft _draft = _before ?? const EditionDraft();
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final built = buildSavedEditionFields(widget.book, _draft, before: _before);
    if (built is FormProblem) {
      setState(() => _error = formErrorText(l10n, built.error, built.field));
      return;
    }
    final fields = (built as FormFields).fields;
    if (_before != null && fields.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminNothingChanged)));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .saveEdition(widget.book.id, fields, editionId: widget.edition?.id);
      refreshChapterCatalogue(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.adminSavedToCatalogue)));
      Navigator.of(context).pop();
    } on Object catch (e) {
      setState(() {
        _saving = false;
        _error = remoteMessage(l10n, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final edition = widget.edition;
    final book = widget.book;
    return Scaffold(
      appBar: AppBar(
        title: Text(edition == null ? l10n.adminAddEditionButton : l10n.adminEditEdition),
        actions: [
          if (edition != null)
            IconButton(
              key: const Key('chapter-remove-edition'),
              tooltip: l10n.adminRemove,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final removed = await confirmAndDelete(
                  context,
                  ref,
                  title: l10n.adminRemoveEditionTitle,
                  body: l10n.adminRemoveEditionBody,
                  delete: () =>
                      ref.read(adminRepositoryProvider).removeEdition(book.id, edition.id),
                );
                if (removed) navigator.pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(ChapterSpacing.gutter),
        children: [
          EditionFields(
            prefix: 'edition',
            note: edition == null ? l10n.adminEditionMainNote : l10n.adminEditionBookNote,
            book: savedBookAsEdition(book),
            initial: _draft,
            // A new edition starts from the main one; an existing one only
            // falls back to the book's (as on the website).
            shown: edition == null ? mainEditionBase(book) : savedBookAsEdition(book),
            shownKeys: edition == null ? editionFirstKeys : const {'title', 'subtitle', 'coverUrl'},
            shownFrom: edition == null ? l10n.adminFromMainEdition : l10n.adminFromEditionOne,
            originalLanguage: book.originalLanguage,
            title: book.title,
            enabled: !_saving,
            onChanged: (d) => _draft = d,
          ),
          FormErrorText(_error),
          const SizedBox(height: ChapterSpacing.xl),
          ChapterButton(
            key: const Key('chapter-save-edition'),
            label: edition == null ? l10n.adminAddEditionButton : l10n.adminSaveChanges,
            expand: true,
            isLoading: _saving,
            onPressed: () => unawaited(_save()),
          ),
        ],
      ),
    );
  }
}
