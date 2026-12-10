import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/data/catalog_remote.dart';
import '../../catalog/domain/book_language.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/presentation/catalog_detail_providers.dart';
import '../../library/domain/series_number.dart';
import '../domain/admin_models.dart';
import '../domain/chapter_forms.dart';
import 'admin_providers.dart';
import 'chapter_widgets.dart';

/// Chapter's catalog tools, for accounts with the `admin` claim: numbers at a
/// glance, add a book, reported issues and merging duplicates. Editing a book
/// starts from its page.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (!(ref.watch(isAdminProvider).value ?? false)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.adminTitle)),
        body: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: l10n.adminTitle,
          body: l10n.adminOnly,
        ),
      );
    }
    final stats = ref.watch(adminStatsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminStatsProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(ChapterSpacing.gutter),
          children: [
            ChapterSectionHeader(title: l10n.adminStats),
            stats.when(
              loading: () => const _StatsGrid(stats: null),
              error: (_, _) => ErrorState(
                message: l10n.genericError,
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminStatsProvider),
              ),
              data: (s) => _StatsGrid(stats: s),
            ),
            const SizedBox(height: ChapterSpacing.xl),
            ChapterSectionHeader(title: l10n.adminYourCatalogue),
            ChapterCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  const _UseChapterTile(),
                  const Divider(height: 1),
                  _CatalogueTile(
                    tileKey: const Key('admin-your-books'),
                    icon: Icons.menu_book_outlined,
                    title: l10n.adminYourBooks,
                    body: l10n.adminYourBooksBody,
                    count: stats.value?.chapterBooks,
                    route: AppRoutes.adminBooks,
                  ),
                  _CatalogueTile(
                    tileKey: const Key('admin-authors'),
                    icon: Icons.person_outline_rounded,
                    title: l10n.adminAuthorsTitle,
                    body: l10n.adminAuthorsBody,
                    count: stats.value?.chapterAuthors,
                    route: AppRoutes.adminAuthors,
                  ),
                  _CatalogueTile(
                    tileKey: const Key('admin-series'),
                    icon: Icons.layers_outlined,
                    title: l10n.adminSeriesTitle,
                    body: l10n.adminSeriesBody,
                    count: stats.value?.chapterSeries,
                    route: AppRoutes.adminSeriesList,
                  ),
                  ListTile(
                    key: const Key('admin-add-book'),
                    leading: const Icon(Icons.library_add_outlined),
                    title: Text(l10n.adminAddBook),
                    subtitle: Text(l10n.adminAddBookBody),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.adminChapterBook(null)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: ChapterSpacing.xl),
            ChapterSectionHeader(title: l10n.adminCatalog),
            ChapterCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    key: const Key('admin-reports'),
                    leading: const Icon(Icons.flag_outlined),
                    title: Text(l10n.adminReports),
                    subtitle: Text(l10n.adminReportsBody),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.adminReports),
                  ),
                  ListTile(
                    key: const Key('admin-merge'),
                    leading: const Icon(Icons.merge_rounded),
                    title: Text(l10n.adminMerge),
                    subtitle: Text(l10n.adminMergeBody),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.adminMerge()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: ChapterSpacing.md),
            Text(l10n.adminEditHint, style: context.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Switches this admin's own app between Chapter's catalogue and the existing
/// one. Other readers always use the existing one.
class _UseChapterTile extends ConsumerStatefulWidget {
  const _UseChapterTile();

  @override
  ConsumerState<_UseChapterTile> createState() => _UseChapterTileState();
}

class _UseChapterTileState extends ConsumerState<_UseChapterTile> {
  bool _saving = false;
  bool _retrying = false;

  Future<void> _set(bool on) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(usesChapterCatalogueProvider.notifier).set(on: on);
    } on CatalogRemoteException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.genericError)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Says so when it fails again: the tile would look as if nothing happened.
  Future<void> _retry() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _retrying = true);
    try {
      ref.invalidate(usesChapterCatalogueProvider);
      await ref.read(usesChapterCatalogueProvider.future);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.adminUseChapterStillError)));
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final setting = ref.watch(usesChapterCatalogueProvider);
    if (setting.hasError) {
      final error = setting.error;
      // Only a server without this function answers "not found".
      final outdated = error is CatalogRemoteException && error.code == 'not-found';
      return ListTile(
        key: const Key('admin-use-chapter-error'),
        leading: const Icon(Icons.auto_stories_outlined),
        title: Text(l10n.adminUseChapter),
        subtitle: Text(outdated ? l10n.adminUseChapterOutdated : l10n.adminUseChapterError),
        trailing: TextButton(
          onPressed: _retrying ? null : () => unawaited(_retry()),
          child: _retrying
              ? SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, semanticsLabel: l10n.loading),
                )
              : Text(l10n.retry),
        ),
      );
    }
    final on = setting.value ?? false;
    return SwitchListTile(
      key: const Key('admin-use-chapter'),
      secondary: const Icon(Icons.auto_stories_outlined),
      title: Text(l10n.adminUseChapter),
      subtitle: Text(on ? l10n.adminUseChapterOn : l10n.adminUseChapterOff),
      value: on,
      onChanged: setting.hasValue && !_saving ? (v) => unawaited(_set(v)) : null,
    );
  }
}

/// A part of your catalogue, with how many it holds.
class _CatalogueTile extends StatelessWidget {
  const _CatalogueTile({
    required this.tileKey,
    required this.icon,
    required this.title,
    required this.body,
    required this.count,
    required this.route,
  });

  final Key tileKey;
  final IconData icon;
  final String title;
  final String body;
  final int? count;
  final String route;

  @override
  Widget build(BuildContext context) => ListTile(
    key: tileKey,
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(body),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (count != null) Text('$count', style: context.textTheme.titleMedium),
        const Icon(Icons.chevron_right),
      ],
    ),
    onTap: () => context.push(route),
  );
}

/// The stats as tiles filling the width, two or three to a row. With no
/// [stats] yet it shows the same tiles as skeletons, so nothing moves when
/// they arrive.
class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final AdminStats? stats;

  static const _count = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = stats;
    final tiles = s == null
        ? null
        : [
            (l10n.adminStatUsers, s.users),
            (l10n.adminStatChapterBooks, s.chapterBooks),
            (l10n.adminStatBooks, s.catalogWorks),
            (l10n.adminStatAddedByAdmin, s.addedByAdmin),
            (l10n.adminStatOpenReports, s.openReports),
            (l10n.adminStatScans, s.isbnLookups),
            (l10n.adminStatSearches, s.searches),
            (l10n.adminStatFailures, s.providerFailures),
          ];
    final value = context.textTheme.headlineMedium;
    final label = context.textTheme.bodySmall;
    Widget tile(int i) => ChapterCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tiles case final t?) ...[
            Text('${t[i].$2}', style: value, maxLines: 1),
            Text(t[i].$1, style: label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ] else ...[
            SkeletonText(style: value, width: 56),
            SkeletonText(style: label, width: 88),
          ],
        ],
      ),
    );
    final grid = LayoutBuilder(
      builder: (context, constraints) {
        const gap = ChapterSpacing.sm;
        final columns = constraints.maxWidth >= 520 ? 3 : 2;
        // A hair under, so rounding never pushes a tile onto the next row.
        double widthFor(int perRow) => (constraints.maxWidth - gap * (perRow - 1)) / perRow - 0.01;
        // A short last row shares the width too, leaving no gap on the right.
        final lastRow = _count % columns == 0 ? columns : _count % columns;
        final lastStart = _count - lastRow;
        return Wrap(
          key: const Key('admin-stats'),
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < _count; i++)
              SizedBox(width: widthFor(i < lastStart ? columns : lastRow), child: tile(i)),
          ],
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tiles == null) SkeletonPulse(child: grid) else grid,
        const SizedBox(height: ChapterSpacing.xs),
        Text(l10n.adminStatsWeek, style: label),
      ],
    );
  }
}

/// Corrects a book of the Hardcover catalog. Corrections win over every
/// metadata provider from then on. (Books of your own catalogue have their
/// own form: ChapterBookScreen.)
class AdminBookFormScreen extends ConsumerWidget {
  const AdminBookFormScreen({required this.workId, super.key});

  final String workId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final id = workId;
    return ref
        .watch(existingWorkProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(l10n.adminEditBook)),
            body: SkeletonForm(label: l10n.loading),
          ),
          error: (_, _) => Scaffold(
            appBar: AppBar(title: Text(l10n.adminEditBook)),
            body: ErrorState(message: l10n.genericError),
          ),
          data: (work) => _BookForm(work: work),
        );
  }
}

class _BookForm extends ConsumerStatefulWidget {
  const _BookForm({required this.work});

  final CatalogWork work;

  @override
  ConsumerState<_BookForm> createState() => _BookFormState();
}

class _BookFormState extends ConsumerState<_BookForm> {
  late final Map<String, TextEditingController> _c;
  late final Map<String, String> _initial;
  String _format = 'paperback';
  bool _saving = false;
  String? _error;

  static const _fields = [
    'title',
    'subtitle',
    'authors',
    'seriesName',
    'seriesPosition',
    'pageCount',
    'firstPublishedDate',
    'language',
    'genres',
    'coverUrl',
    'description',
    'isbn',
    'publisher',
  ];

  @override
  void initState() {
    super.initState();
    final w = widget.work;
    final series = w.series.where((s) => s.isPrimary).firstOrNull ?? w.series.firstOrNull;
    _initial = {
      'title': w.title,
      'subtitle': w.subtitle ?? '',
      'authors': w.authors.map((a) => a.name).join(', '),
      'seriesName': series?.name ?? '',
      'seriesPosition': formatSeriesNumber(series?.position) ?? '',
      'pageCount': w.pageCount?.toString() ?? '',
      'firstPublishedDate': w.firstPublishedDate ?? '',
      // As a 2-letter code, so it matches the list ("eng" is "en").
      'language': languageCode(w.language),
      'genres': w.genres.join(', '),
      'coverUrl': w.coverUrl ?? '',
      'description': w.description ?? '',
      'isbn': '',
      'publisher': '',
    };
    _c = {for (final f in _fields) f: TextEditingController(text: _initial[f])};
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _v(String f) => _c[f]!.text.trim();
  bool _changed(String f) => _v(f) != _initial[f]!.trim();
  List<String> _list(String f) => [
    for (final p in _v(f).split(','))
      if (p.trim().isNotEmpty) p.trim(),
  ];

  /// Only what the admin changed. An emptied field is cleared. `null` when
  /// something is invalid; [_error] says what.
  AdminBookInput? _input(AppLocalizations l10n) {
    bool use(String f) => _changed(f);
    final clear = <String>{
      for (final f in ['subtitle', 'description', 'firstPublishedDate', 'language', 'coverUrl'])
        if (_changed(f) && _v(f).isEmpty) f,
    };
    if (_v('title').isEmpty) {
      _error = l10n.adminTitleNeeded;
      return null;
    }
    final pages = _v('pageCount');
    final pageCount = pages.isEmpty ? null : int.tryParse(pages);
    if (pages.isNotEmpty && (pageCount == null || pageCount < 1)) {
      _error = l10n.adminInvalidPages;
      return null;
    }
    if (_changed('pageCount') && pages.isEmpty) clear.add('pageCount');
    final position = _v('seriesPosition');
    final seriesPosition = position.isEmpty ? null : double.tryParse(position);
    if (position.isNotEmpty && (seriesPosition == null || seriesPosition < 0)) {
      _error = l10n.adminInvalidSeriesNumber;
      return null;
    }
    final date = _v('firstPublishedDate');
    if (date.isNotEmpty && !isValidPublishedDate(date)) {
      _error = l10n.adminInvalidDate;
      return null;
    }
    final cover = _v('coverUrl');
    if (cover.isNotEmpty && !cover.startsWith('https://')) {
      _error = l10n.adminInvalidCover;
      return null;
    }
    final seriesChanged = use('seriesName') || use('seriesPosition');
    if (seriesChanged && _v('seriesName').isEmpty) clear.add('series');
    _error = null;
    return AdminBookInput(
      title: use('title') ? _v('title') : null,
      subtitle: use('subtitle') && _v('subtitle').isNotEmpty ? _v('subtitle') : null,
      authors: use('authors') ? _list('authors') : null,
      description: use('description') && _v('description').isNotEmpty ? _v('description') : null,
      firstPublishedDate: use('firstPublishedDate') && date.isNotEmpty ? date : null,
      language: use('language') && _v('language').isNotEmpty ? _v('language') : null,
      genres: use('genres') ? _list('genres') : null,
      seriesName: seriesChanged && _v('seriesName').isNotEmpty ? _v('seriesName') : null,
      seriesPosition: seriesPosition,
      coverUrl: use('coverUrl') && cover.isNotEmpty ? cover : null,
      pageCount: use('pageCount') ? pageCount : null,
      isbn: _v('isbn').isEmpty ? null : _v('isbn'),
      publisher: _v('publisher').isEmpty ? null : _v('publisher'),
      format: _v('isbn').isEmpty ? null : _format,
      clear: clear,
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final input = _input(l10n);
    if (input == null) {
      setState(() {});
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(adminRepositoryProvider);
    final workId = widget.work.id;
    try {
      final id = await repo.correctBook(input, workId: workId);
      ref
        ..invalidate(workDetailProvider('id:$id'))
        ..invalidate(existingWorkProvider(id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminSaved)));
      context.pushReplacement(AppRoutes.book('id:$id'));
    } on CatalogRemoteException catch (e) {
      setState(() {
        _saving = false;
        _error = switch (e.code) {
          'already-exists' => l10n.adminIsbnTaken,
          _ => e.message ?? l10n.genericError,
        };
      });
    } on Object {
      setState(() {
        _saving = false;
        _error = l10n.genericError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget field(String f, String label, {String? hint, TextInputType? type, int lines = 1}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
          child: ChapterTextField(
            key: ValueKey('admin-field-$f'),
            controller: _c[f],
            label: label,
            hint: hint,
            keyboardType: type,
            maxLines: lines,
            enabled: !_saving,
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminEditBook)),
      body: ListView(
        padding: const EdgeInsets.all(ChapterSpacing.gutter),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
            child: Text(l10n.adminEditNote, style: context.textTheme.bodySmall),
          ),
          field('title', l10n.adminBookTitle),
          field('subtitle', l10n.adminSubtitle),
          field('authors', l10n.adminAuthors, hint: l10n.adminCommaHint),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: field('seriesName', l10n.adminSeries)),
              const SizedBox(width: ChapterSpacing.md),
              Expanded(
                flex: 2,
                child: field(
                  'seriesPosition',
                  l10n.adminSeriesNumber,
                  type: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: field('pageCount', l10n.adminPages, type: TextInputType.number)),
              const SizedBox(width: ChapterSpacing.md),
              Expanded(child: field('firstPublishedDate', l10n.adminPublished, hint: 'YYYY-MM-DD')),
            ],
          ),
          LanguageField(
            id: 'language',
            keyPrefix: 'admin-field',
            label: l10n.adminLanguage,
            emptyLabel: l10n.adminLanguageNotSet,
            value: _v('language'),
            onChanged: _saving ? null : (v) => setState(() => _c['language']!.text = v),
          ),
          field('genres', l10n.adminGenres, hint: l10n.adminCommaHint),
          field('coverUrl', l10n.adminCoverUrl, hint: 'https://', type: TextInputType.url),
          field('description', l10n.adminDescription, lines: 5),
          ChapterSectionHeader(title: l10n.adminAddEdition),
          field('isbn', 'ISBN', type: TextInputType.number),
          field('publisher', l10n.adminPublisher),
          DropdownButtonFormField<String>(
            key: const Key('admin-format'),
            initialValue: _format,
            decoration: InputDecoration(labelText: l10n.adminFormat),
            items: [
              for (final f in const ['paperback', 'hardcover', 'ebook', 'audiobook', 'other'])
                DropdownMenuItem(value: f, child: Text(f)),
            ],
            onChanged: _saving ? null : (v) => setState(() => _format = v ?? _format),
          ),
          if (_error != null) ...[
            const SizedBox(height: ChapterSpacing.md),
            Text(
              _error!,
              key: const Key('admin-error'),
              style: context.textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: ChapterSpacing.xl),
          ChapterButton(
            key: const Key('admin-save'),
            label: l10n.adminSave,
            expand: true,
            onPressed: _saving ? null : () => unawaited(_save()),
          ),
        ],
      ),
    );
  }
}

/// Readers' reports, open first; each opens its book or is closed.
class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  ReportStatus _status = ReportStatus.open;

  Future<void> _close(CatalogReport r, ReportStatus status) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(adminRepositoryProvider).resolveReport(r.id, status);
      ref
        ..invalidate(adminReportsProvider)
        ..invalidate(adminStatsProvider);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.genericError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reports = ref.watch(adminReportsProvider(_status));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminReports)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(ChapterSpacing.gutter),
            child: SegmentedButton<ReportStatus>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: ReportStatus.open, label: Text(l10n.adminReportsOpen)),
                ButtonSegment(value: ReportStatus.resolved, label: Text(l10n.adminReportsResolved)),
                ButtonSegment(
                  value: ReportStatus.dismissed,
                  label: Text(l10n.adminReportsDismissed),
                ),
              ],
              selected: {_status},
              onSelectionChanged: (s) => setState(() => _status = s.single),
            ),
          ),
          Expanded(
            child: reports.when(
              loading: () => SkeletonScreen(
                label: l10n.loading,
                padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(height: ChapterSpacing.sm),
                    ChapterCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonText(style: context.textTheme.titleMedium, widthFactor: 0.6),
                          SkeletonText(style: context.textTheme.labelMedium, widthFactor: 0.3),
                          SkeletonText(style: context.textTheme.bodyMedium, lines: 2),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              error: (_, _) => ErrorState(
                message: l10n.genericError,
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminReportsProvider(_status)),
              ),
              data: (list) => list.isEmpty
                  ? EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: l10n.adminReportsEmpty,
                      body: '',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: ChapterSpacing.sm),
                      itemBuilder: (context, i) {
                        final r = list[i];
                        return ChapterCard(
                          key: ValueKey('report-${r.id}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.workTitle, style: context.textTheme.titleMedium),
                              Text(
                                reportKindLabel(l10n, r.kind),
                                style: context.textTheme.labelMedium?.copyWith(
                                  color: context.chapterColors.highlight,
                                ),
                              ),
                              if (r.message.isNotEmpty) ...[
                                const SizedBox(height: ChapterSpacing.xs),
                                Text(r.message, style: context.textTheme.bodyMedium),
                              ],
                              const SizedBox(height: ChapterSpacing.sm),
                              Wrap(
                                spacing: ChapterSpacing.sm,
                                children: [
                                  TextButton(
                                    onPressed: () => context.push(AppRoutes.book('id:${r.workId}')),
                                    child: Text(l10n.scanViewBook),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        context.push(AppRoutes.adminBook(workId: r.workId)),
                                    child: Text(l10n.adminEditBook),
                                  ),
                                  if (r.kind == ReportKind.duplicate)
                                    TextButton(
                                      onPressed: () =>
                                          context.push(AppRoutes.adminMerge(duplicateId: r.workId)),
                                      child: Text(l10n.adminMerge),
                                    ),
                                  if (r.status == ReportStatus.open) ...[
                                    TextButton(
                                      key: ValueKey('resolve-${r.id}'),
                                      onPressed: () => unawaited(_close(r, ReportStatus.resolved)),
                                      child: Text(l10n.adminResolve),
                                    ),
                                    TextButton(
                                      onPressed: () => unawaited(_close(r, ReportStatus.dismissed)),
                                      child: Text(l10n.adminDismiss),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

String reportKindLabel(AppLocalizations l10n, ReportKind kind) => switch (kind) {
  ReportKind.wrongDetails => l10n.reportWrongDetails,
  ReportKind.wrongSeries => l10n.reportWrongSeries,
  ReportKind.wrongCover => l10n.reportWrongCover,
  ReportKind.duplicate => l10n.reportDuplicate,
  ReportKind.other => l10n.reportOther,
};

/// Book ids come from a book page's admin menu (Copy book id); a pasted
/// link to a book works too.
String? bookIdFrom(String text) {
  final match = RegExp(
    r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
    caseSensitive: false,
  ).firstMatch(text);
  return match?.group(0)?.toLowerCase();
}

/// Folds a duplicate into the book to keep, after showing both.
class AdminMergeScreen extends ConsumerStatefulWidget {
  const AdminMergeScreen({super.key, this.keepId, this.duplicateId});

  final String? keepId;
  final String? duplicateId;

  @override
  ConsumerState<AdminMergeScreen> createState() => _AdminMergeScreenState();
}

class _AdminMergeScreenState extends ConsumerState<AdminMergeScreen> {
  late final _keep = TextEditingController(text: widget.keepId ?? '');
  late final _duplicate = TextEditingController(text: widget.duplicateId ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _keep.dispose();
    _duplicate.dispose();
    super.dispose();
  }

  Future<void> _merge(String keepId, String duplicateId) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.adminMergeConfirmTitle),
        content: Text(l10n.adminMergeConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
          ),
          FilledButton(onPressed: () => Navigator.of(c).pop(true), child: Text(l10n.adminMerge)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(adminRepositoryProvider).mergeBooks(keepId: keepId, duplicateId: duplicateId);
      ref
        ..invalidate(workDetailProvider('id:$keepId'))
        ..invalidate(workDetailProvider('id:$duplicateId'))
        ..invalidate(existingWorkProvider(keepId))
        ..invalidate(existingWorkProvider(duplicateId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminMerged)));
      context.pushReplacement(AppRoutes.book('id:$keepId'));
    } on CatalogRemoteException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? l10n.genericError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final keepId = bookIdFrom(_keep.text);
    final duplicateId = bookIdFrom(_duplicate.text);
    Widget preview(String? id) {
      if (id == null) return const SizedBox.shrink();
      final work = ref.watch(existingWorkProvider(id));
      return Padding(
        padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
        child: work.when(
          loading: () =>
              const SkeletonPulse(child: SkeletonListTile(padding: EdgeInsets.zero, meta: true)),
          error: (_, _) => Text(l10n.adminBookNotFound),
          data: (w) => BookListTile(
            padding: EdgeInsets.zero,
            data: BookCardData(
              title: w.title,
              author: w.authorLine.isEmpty ? null : w.authorLine,
              coverUrl: w.coverUrl,
              caption: l10n.adminEditionsCount(w.editions.length),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminMerge)),
      body: ListView(
        padding: const EdgeInsets.all(ChapterSpacing.gutter),
        children: [
          Text(l10n.adminMergeHelp, style: context.textTheme.bodySmall),
          const SizedBox(height: ChapterSpacing.lg),
          ChapterTextField(
            key: const Key('merge-keep'),
            controller: _keep,
            label: l10n.adminMergeKeep,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: ChapterSpacing.sm),
          preview(keepId),
          ChapterTextField(
            key: const Key('merge-duplicate'),
            controller: _duplicate,
            label: l10n.adminMergeDuplicate,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: ChapterSpacing.sm),
          preview(duplicateId),
          const SizedBox(height: ChapterSpacing.lg),
          ChapterButton(
            key: const Key('merge-go'),
            label: l10n.adminMerge,
            expand: true,
            onPressed: _busy || keepId == null || duplicateId == null || keepId == duplicateId
                ? null
                : () => unawaited(_merge(keepId, duplicateId)),
          ),
        ],
      ),
    );
  }
}

/// A reader tells Chapter something about [work] is wrong.
Future<void> showReportIssueSheet(BuildContext context, WidgetRef ref, CatalogWork work) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final sent = await showChapterSheet<bool>(
    context: context,
    title: l10n.reportTitle,
    builder: (_) => _ReportForm(work: work),
  );
  if (sent ?? false) messenger.showSnackBar(SnackBar(content: Text(l10n.reportSent)));
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.work});

  final CatalogWork work;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  ReportKind _kind = ReportKind.wrongDetails;
  final _message = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _sending = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .reportIssue(widget.work.id, _kind, _message.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } on CatalogRemoteException catch (e) {
      setState(() {
        _sending = false;
        _error = e.code == 'resource-exhausted' ? l10n.reportTooMany : l10n.genericError;
      });
    } on Object {
      setState(() {
        _sending = false;
        _error = l10n.genericError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: const Key('report-form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<ReportKind>(
          groupValue: _kind,
          onChanged: (v) => setState(() => _kind = v ?? _kind),
          child: Column(
            children: [
              for (final k in ReportKind.values)
                RadioListTile<ReportKind>(
                  key: ValueKey('report-kind-${k.name}'),
                  contentPadding: EdgeInsets.zero,
                  value: k,
                  title: Text(reportKindLabel(l10n, k)),
                ),
            ],
          ),
        ),
        ChapterTextField(
          key: const Key('report-message'),
          controller: _message,
          hint: l10n.reportMessageHint,
          maxLines: 3,
        ),
        if (_error != null) ...[
          const SizedBox(height: ChapterSpacing.sm),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: ChapterSpacing.lg),
        ChapterButton(
          key: const Key('report-send'),
          label: l10n.reportSend,
          expand: true,
          onPressed: _sending ? null : () => unawaited(_send()),
        ),
      ],
    );
  }
}
