import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../library/domain/series_number.dart';
import '../domain/chapter_catalogue.dart';
import '../domain/chapter_forms.dart';
import 'admin_providers.dart';
import 'chapter_widgets.dart';

/// Adds an author ([id] `null`) or edits one, with their books below.
/// [returnOnSave] (from a book's author picker) goes back with the saved
/// author instead of opening their page.
class ChapterAuthorScreen extends ConsumerWidget {
  const ChapterAuthorScreen({
    required this.id,
    super.key,
    this.startName,
    this.returnOnSave = false,
  });

  final String? id;
  final String? startName;
  final bool returnOnSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final authorId = id;
    if (authorId == null) {
      return _AuthorForm(page: null, startName: startName, returnOnSave: returnOnSave);
    }
    return ref
        .watch(chapterAuthorPageProvider(authorId))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(l10n.adminEditAuthor)),
            body: SkeletonForm(label: l10n.loading),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: Text(l10n.adminEditAuthor)),
            body: ErrorState(
              message: remoteMessage(l10n, e),
              retryLabel: l10n.retry,
              onRetry: () => ref.invalidate(chapterAuthorPageProvider(authorId)),
            ),
          ),
          data: (page) => _AuthorForm(key: ValueKey(page), page: page),
        );
  }
}

class _AuthorForm extends ConsumerStatefulWidget {
  const _AuthorForm({required this.page, super.key, this.startName, this.returnOnSave = false});

  final ChapterAuthorPage? page;
  final String? startName;
  final bool returnOnSave;

  @override
  ConsumerState<_AuthorForm> createState() => _AuthorFormState();
}

class _AuthorFormState extends ConsumerState<_AuthorForm> {
  late final AuthorDraft? _before = widget.page == null
      ? null
      : AuthorDraft.of(widget.page!.author);
  late final _name = TextEditingController(text: _before?.name ?? widget.startName ?? '');
  late final _apart = TextEditingController(text: _before?.disambiguation);
  late final _photo = TextEditingController(text: _before?.photoUrl);
  late final _credit = TextEditingController(text: _before?.photoCredit);
  late final _born = TextEditingController(text: _before?.birthDate);
  late final _died = TextEditingController(text: _before?.deathDate);
  late final _bio = TextEditingController(text: _before?.bio);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _apart, _photo, _credit, _born, _died, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  AuthorDraft get _draft => AuthorDraft(
    name: _name.text,
    disambiguation: _apart.text,
    photoUrl: _photo.text,
    photoCredit: _credit.text,
    birthDate: _born.text,
    deathDate: _died.text,
    bio: _bio.text,
  );

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final built = buildAuthorFields(_draft, before: _before);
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
      final saved = await ref
          .read(adminRepositoryProvider)
          .saveAuthor(fields, id: widget.page?.author.id);
      refreshChapterCatalogue(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.adminSavedToCatalogue)));
      if (widget.returnOnSave) {
        Navigator.of(context).pop(saved.picked);
      } else if (widget.page == null) {
        context.pushReplacement(AppRoutes.adminChapterAuthor(saved.id));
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final page = widget.page;
    final isNew = page == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.adminAddAuthor : l10n.adminEditAuthor),
        actions: [
          if (page != null)
            IconButton(
              key: const Key('chapter-delete'),
              tooltip: l10n.adminDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final router = GoRouter.of(context);
                final deleted = await confirmAndDelete(
                  context,
                  ref,
                  title: l10n.adminDeleteAuthorTitle,
                  body: l10n.adminDeleteRecordBody,
                  delete: () => ref
                      .read(adminRepositoryProvider)
                      .deleteChapter(ChapterKind.authors, page.author.id),
                );
                if (deleted) router.pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(ChapterSpacing.gutter),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    CatalogueField(
                      id: 'name',
                      controller: _name,
                      label: l10n.adminName,
                      enabled: !_saving,
                    ),
                    CatalogueField(
                      id: 'disambiguation',
                      controller: _apart,
                      label: l10n.adminTellsApart,
                      hint: l10n.adminTellsApartHint,
                      enabled: !_saving,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ChapterSpacing.md),
              ListenableBuilder(
                listenable: Listenable.merge([_photo, _name]),
                builder: (_, _) => AuthorPhoto(url: _photo.text.trim(), name: _name.text),
              ),
            ],
          ),
          CatalogueField(
            id: 'photoUrl',
            controller: _photo,
            label: l10n.adminPhotoUrl,
            hint: 'https://',
            type: TextInputType.url,
            enabled: !_saving,
          ),
          CatalogueField(
            id: 'photoCredit',
            controller: _credit,
            label: l10n.adminPhotoCredit,
            hint: l10n.adminPhotoCreditHint,
            enabled: !_saving,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CatalogueField(
                  id: 'birthDate',
                  controller: _born,
                  label: l10n.adminBorn,
                  hint: l10n.adminDateHint,
                  enabled: !_saving,
                ),
              ),
              const SizedBox(width: ChapterSpacing.md),
              Expanded(
                child: CatalogueField(
                  id: 'deathDate',
                  controller: _died,
                  label: l10n.adminDied,
                  hint: l10n.adminDateHint,
                  enabled: !_saving,
                ),
              ),
            ],
          ),
          CatalogueField(
            id: 'bio',
            controller: _bio,
            label: l10n.adminBio,
            lines: 6,
            enabled: !_saving,
          ),
          Text(l10n.adminPlainTextNote, style: context.textTheme.bodySmall),
          FormErrorText(_error),
          const SizedBox(height: ChapterSpacing.xl),
          ChapterButton(
            key: const Key('chapter-save'),
            label: isNew ? l10n.adminAddToCatalogue : l10n.adminSaveChanges,
            expand: true,
            isLoading: _saving,
            onPressed: () => unawaited(_save()),
          ),
          if (page != null) ...[
            const SizedBox(height: ChapterSpacing.xl),
            ChapterSectionHeader(title: l10n.adminTheirBooks),
            _BookList(books: page.books.map((b) => (book: b, line: null)).toList()),
          ],
        ],
      ),
    );
  }
}

/// Adds a series ([id] `null`) or edits one, with its books in order below.
class ChapterSeriesScreen extends ConsumerWidget {
  const ChapterSeriesScreen({
    required this.id,
    super.key,
    this.startName,
    this.returnOnSave = false,
  });

  final String? id;
  final String? startName;
  final bool returnOnSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final seriesId = id;
    if (seriesId == null) {
      return _SeriesForm(page: null, startName: startName, returnOnSave: returnOnSave);
    }
    return ref
        .watch(chapterSeriesPageProvider(seriesId))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(l10n.adminEditSeries)),
            body: SkeletonForm(label: l10n.loading),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: Text(l10n.adminEditSeries)),
            body: ErrorState(
              message: remoteMessage(l10n, e),
              retryLabel: l10n.retry,
              onRetry: () => ref.invalidate(chapterSeriesPageProvider(seriesId)),
            ),
          ),
          data: (page) => _SeriesForm(key: ValueKey(page), page: page),
        );
  }
}

class _SeriesForm extends ConsumerStatefulWidget {
  const _SeriesForm({required this.page, super.key, this.startName, this.returnOnSave = false});

  final ChapterSeriesPage? page;
  final String? startName;
  final bool returnOnSave;

  @override
  ConsumerState<_SeriesForm> createState() => _SeriesFormState();
}

class _SeriesFormState extends ConsumerState<_SeriesForm> {
  late final SeriesDraft? _before = widget.page == null
      ? null
      : SeriesDraft.of(widget.page!.series);
  late final _name = TextEditingController(text: _before?.name ?? widget.startName ?? '');
  late final _planned = TextEditingController(text: _before?.plannedCount);
  late final _description = TextEditingController(text: _before?.description);
  late bool? _complete = _before?.isCompleted;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _planned, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final built = buildSeriesFields(
      SeriesDraft(
        name: _name.text,
        isCompleted: _complete,
        plannedCount: _planned.text,
        description: _description.text,
      ),
      before: _before,
    );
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
      final saved = await ref
          .read(adminRepositoryProvider)
          .saveSeries(fields, id: widget.page?.series.id);
      refreshChapterCatalogue(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.adminSavedToCatalogue)));
      if (widget.returnOnSave) {
        Navigator.of(context).pop(saved.picked);
      } else if (widget.page == null) {
        context.pushReplacement(AppRoutes.adminChapterSeries(saved.id));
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final page = widget.page;
    final isNew = page == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.adminAddSeries : l10n.adminEditSeries),
        actions: [
          if (page != null)
            IconButton(
              key: const Key('chapter-delete'),
              tooltip: l10n.adminDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final router = GoRouter.of(context);
                final deleted = await confirmAndDelete(
                  context,
                  ref,
                  title: l10n.adminDeleteSeriesTitle,
                  body: l10n.adminDeleteRecordBody,
                  delete: () => ref
                      .read(adminRepositoryProvider)
                      .deleteChapter(ChapterKind.series, page.series.id),
                );
                if (deleted) router.pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(ChapterSpacing.gutter),
        children: [
          CatalogueField(id: 'name', controller: _name, label: l10n.adminName, enabled: !_saving),
          Padding(
            padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
            child: DropdownButtonFormField<bool?>(
              key: const Key('chapter-field-isCompleted'),
              initialValue: _complete,
              decoration: InputDecoration(labelText: l10n.adminSeriesComplete),
              items: [
                DropdownMenuItem(child: Text(l10n.adminCompleteUnknown)),
                DropdownMenuItem(value: true, child: Text(l10n.adminCompleteYes)),
                DropdownMenuItem(value: false, child: Text(l10n.adminCompleteNo)),
              ],
              onChanged: _saving ? null : (v) => setState(() => _complete = v),
            ),
          ),
          CatalogueField(
            id: 'plannedCount',
            controller: _planned,
            label: l10n.adminPlannedCount,
            hint: l10n.adminPlannedCountHint,
            type: TextInputType.number,
            enabled: !_saving,
          ),
          CatalogueField(
            id: 'description',
            controller: _description,
            label: l10n.adminDescription,
            lines: 6,
            enabled: !_saving,
          ),
          Text(l10n.adminPlainTextNote, style: context.textTheme.bodySmall),
          FormErrorText(_error),
          const SizedBox(height: ChapterSpacing.xl),
          ChapterButton(
            key: const Key('chapter-save'),
            label: isNew ? l10n.adminAddToCatalogue : l10n.adminSaveChanges,
            expand: true,
            isLoading: _saving,
            onPressed: () => unawaited(_save()),
          ),
          if (page != null) ...[
            const SizedBox(height: ChapterSpacing.xl),
            ChapterSectionHeader(title: l10n.adminSeriesBooks),
            _BookList(
              books: [
                for (final e in page.entries)
                  (
                    book: e.book,
                    line: e.book.partNumber != null
                        ? l10n.adminPartN(e.book.partNumber!)
                        : e.isPrimary
                        ? l10n.adminBookNumber(
                            e.positionLabel ?? formatSeriesNumber(e.position) ?? '?',
                          )
                        : l10n.adminRoleExtra,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// An author's or series' books; each opens its form.
class _BookList extends StatelessWidget {
  const _BookList({required this.books});

  final List<({ChapterBookSummary book, String? line})> books;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (books.isEmpty) return Text(l10n.adminNoBooksYet, style: context.textTheme.bodySmall);
    return Column(
      children: [
        for (final (:book, :line) in books)
          BookListTile(
            key: ValueKey('chapter-book-${book.id}'),
            padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.sm),
            data: BookCardData(
              title: book.title,
              author: book.authors.isEmpty ? null : book.authors.join(', '),
              coverUrl: book.coverUrl,
              caption: [line, book.firstPublishedYear?.toString()].nonNulls.join(' · '),
            ),
            onTap: () => context.push(AppRoutes.adminChapterBook(book.id)),
          ),
      ],
    );
  }
}
