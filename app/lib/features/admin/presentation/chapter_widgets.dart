import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/data/catalog_remote.dart';
import '../../catalog/domain/book_language.dart';
import '../domain/chapter_catalogue.dart';
import '../domain/chapter_forms.dart';
import 'admin_providers.dart';
import 'chapter_people_screens.dart';

/// Widgets shared by the app's forms for Chapter's own catalogue.

/// A labelled text field for the catalogue forms.
class CatalogueField extends StatelessWidget {
  const CatalogueField({
    required this.id,
    required this.controller,
    required this.label,
    super.key,
    this.hint,
    this.type,
    this.lines = 1,
    this.enabled = true,
    this.onChanged,
  });

  final String id;
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? type;
  final int lines;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
    child: ChapterTextField(
      key: ValueKey('chapter-field-$id'),
      controller: controller,
      label: label,
      hint: hint,
      keyboardType: type ?? (lines > 1 ? TextInputType.multiline : null),
      // Long text grows the box instead of scrolling inside it.
      minLines: lines > 1 ? lines : null,
      maxLines: lines > 1 ? null : 1,
      enabled: enabled,
      onChanged: onChanged,
      labelAbove: hint != null,
    ),
  );
}

/// The words for a [FormError] on [field].
String formErrorText(AppLocalizations l10n, FormError error, String field) => switch (error) {
  FormError.required => field.endsWith('title') ? l10n.adminTitleNeeded : l10n.adminNameNeeded,
  FormError.translatedTitle => l10n.adminTranslatedTitleNeeded,
  FormError.wholeNumber => l10n.adminInvalidNumber,
  FormError.date => l10n.adminInvalidDate,
  FormError.link => l10n.adminInvalidLink,
  FormError.seriesNumber => l10n.adminInvalidSeriesNumber,
  FormError.seriesNotChosen => l10n.adminSeriesNotChosen,
  FormError.audioLength => l10n.adminInvalidAudio,
  FormError.partNumber => l10n.adminInvalidPartNumber,
};

/// The red line under a form saying what's wrong.
class FormErrorText extends StatelessWidget {
  const FormErrorText(this.text, {super.key});

  final String? text;

  @override
  Widget build(BuildContext context) {
    final t = text;
    if (t == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: ChapterSpacing.md),
      child: Text(
        t,
        key: const Key('chapter-error'),
        style: context.textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

/// Pills: typing ";" or pressing Enter makes one; × removes it. [text] is
/// the typing box, kept by the form so [withPending] can add what's still
/// being typed when it saves.
class ChipListField extends StatelessWidget {
  const ChipListField({
    required this.id,
    required this.label,
    required this.values,
    required this.text,
    required this.onChanged,
    super.key,
    this.hint,
    this.quiet = false,
  });

  final String id;
  final String label;
  final String? hint;
  final List<String> values;
  final TextEditingController text;
  final ValueChanged<List<String>> onChanged;
  final bool quiet;

  void _take(String typed, {bool all = false}) {
    final parts = typed.split(';');
    // What's after the last ";" is still being typed.
    final rest = all ? '' : parts.last;
    final next = withPending(values, all ? typed : parts.sublist(0, parts.length - 1).join(';'));
    if (next.length != values.length) onChanged(next);
    if (text.text != rest) text.text = rest;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.chapterColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (values.isNotEmpty) ...[
            Wrap(
              spacing: ChapterSpacing.xs,
              runSpacing: ChapterSpacing.xs,
              children: [
                for (final v in values)
                  InputChip(
                    key: ValueKey('chip-$id-$v'),
                    label: Text(v),
                    backgroundColor: quiet ? colors.surfaceMuted : colors.accentSoft,
                    onDeleted: () => onChanged([...values]..remove(v)),
                  ),
              ],
            ),
            const SizedBox(height: ChapterSpacing.xs),
          ],
          ChapterTextField(
            key: ValueKey('chapter-field-$id'),
            controller: text,
            label: label,
            hint: hint,
            textInputAction: TextInputAction.done,
            labelAbove: hint != null,
            onChanged: (v) {
              if (v.contains(';')) _take(v);
            },
            onSubmitted: (v) => _take(v, all: true),
          ),
        ],
      ),
    );
  }
}

/// A cover link's picture beside its field, updating as it's typed.
class CoverPreview extends StatelessWidget {
  const CoverPreview({
    required this.controller,
    required this.title,
    super.key,
    this.fallback,
    this.square = false,
    this.fallbackSquare = false,
  });

  final TextEditingController controller;
  final String title;

  /// Shown when the field is empty (e.g. the book's cover for an edition).
  final String? fallback;

  /// A typed cover is square: the edition is an audiobook.
  final bool square;

  /// [fallback] is square: it's an audiobook edition's.
  final bool fallbackSquare;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final typed = controller.text.trim();
      final url = typed.startsWith('https://') ? typed : (typed.isEmpty ? fallback : null);
      return BookCover(
        title: title.isEmpty ? '?' : title,
        imageUrl: url,
        width: 64,
        square: typed.isEmpty ? fallbackSquare : square,
      );
    },
  );
}

/// A round author photo, or their initial.
class AuthorPhoto extends StatelessWidget {
  const AuthorPhoto({required this.url, required this.name, super.key, this.radius = 32});

  final String? url;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final u = url;
    final valid = u != null && u.startsWith('https://');
    return CircleAvatar(
      radius: radius,
      backgroundColor: context.chapterColors.surfaceMuted,
      foregroundImage: valid
          ? (ChapterImages.maybeOf(context) ?? CachedNetworkImageProvider.new)(u)
          : null,
      // A photo that won't load leaves the initial, quietly.
      onForegroundImageError: valid ? (_, _) {} : null,
      child: Text(
        name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
        style: context.textTheme.titleLarge,
      ),
    );
  }
}

/// Which kind of record a [showRecordPicker] chooses.
enum PickerKind { author, series, book }

/// Searches your catalogue's authors or series as you type; the last
/// option adds a new one with the full form. For a book, those that can
/// become a part of [partOf], or, with [collectedBy], any book but that one
/// and those in [exclude]. Returns the record picked.
Future<PickedRecord?> showRecordPicker(
  BuildContext context,
  PickerKind kind, {
  String? partOf,
  String? collectedBy,
  Set<String> exclude = const {},
}) {
  final l10n = AppLocalizations.of(context);
  return showChapterSheet<PickedRecord>(
    context: context,
    title: switch (kind) {
      PickerKind.author => l10n.adminChooseAuthor,
      PickerKind.series => l10n.adminChooseSeries,
      PickerKind.book when collectedBy != null => l10n.adminAddContained,
      PickerKind.book => l10n.adminLinkPart,
    },
    builder: (_) =>
        _RecordPicker(kind: kind, partOf: partOf, collectedBy: collectedBy, exclude: exclude),
  );
}

class _RecordPicker extends ConsumerStatefulWidget {
  const _RecordPicker({required this.kind, this.partOf, this.collectedBy, this.exclude = const {}});

  final PickerKind kind;
  final String? partOf;
  final String? collectedBy;
  final Set<String> exclude;

  @override
  ConsumerState<_RecordPicker> createState() => _RecordPickerState();
}

class _RecordPickerState extends ConsumerState<_RecordPicker> {
  final _text = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _addNew() async {
    final name = _text.text.trim();
    final navigator = Navigator.of(context);
    final PickedRecord? made = await Navigator.of(context).push<PickedRecord>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => widget.kind == PickerKind.author
            ? ChapterAuthorScreen(id: null, startName: name, returnOnSave: true)
            : ChapterSeriesScreen(id: null, startName: name, returnOnSave: true),
      ),
    );
    if (made != null && mounted) navigator.pop(made);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAuthor = widget.kind == PickerKind.author;
    final AsyncValue<List<({PickedRecord record, String? detail})>> results = switch (widget.kind) {
      PickerKind.author =>
        ref
            .watch(chapterAuthorsProvider(_query))
            .whenData((l) => [for (final a in l) (record: a.picked, detail: a.disambiguation)]),
      PickerKind.series =>
        ref
            .watch(chapterSeriesListProvider(_query))
            .whenData((l) => [for (final s in l) (record: s.picked, detail: null)]),
      PickerKind.book =>
        ref
            .watch(chapterBooksProvider(_query))
            .whenData(
              (l) => [
                for (final b in l)
                  if (widget.collectedBy != null
                      ? b.id != widget.collectedBy && !widget.exclude.contains(b.id)
                      : b.id != widget.partOf && b.partOf == null)
                    (
                      record: PickedRecord(id: b.id, name: b.title),
                      detail: b.authorLine.isEmpty ? null : b.authorLine,
                    ),
              ],
            ),
    };
    final name = _text.text.trim();
    return Column(
      key: const Key('record-picker'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapterTextField(
          key: const Key('record-picker-search'),
          controller: _text,
          autofocus: true,
          hint: switch (widget.kind) {
            PickerKind.author => l10n.adminSearchAuthorsHint,
            PickerKind.series => l10n.adminSearchSeriesHint,
            PickerKind.book => l10n.adminSearchBooksHint,
          },
          prefixIcon: const Icon(Icons.search_rounded),
          onChanged: (v) {
            setState(() {});
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 250), () {
              if (mounted) setState(() => _query = v.trim());
            });
          },
        ),
        const SizedBox(height: ChapterSpacing.sm),
        ...results.when(
          loading: () => [
            SkeletonPulse(
              key: const Key('pick-loading'),
              child: Column(
                children: [
                  for (var i = 0; i < 3; i++)
                    const SkeletonListRow(leading: true, horizontalPadding: 0, titleFactor: 0.5),
                ],
              ),
            ),
          ],
          error: (_, _) => [Text(l10n.genericError)],
          data: (list) => [
            for (final (record: r, :detail) in list)
              ListTile(
                key: ValueKey('pick-${r.id}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(switch (widget.kind) {
                  PickerKind.author => Icons.person_outline_rounded,
                  PickerKind.series => Icons.layers_outlined,
                  PickerKind.book => Icons.menu_book_outlined,
                }),
                title: Text(r.name),
                subtitle: detail == null ? null : Text(detail),
                onTap: () => Navigator.of(context).pop(r),
              ),
            if (list.isEmpty && name.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.sm),
                child: Text(l10n.adminNoMatches, style: context.textTheme.bodySmall),
              ),
          ],
        ),
        if (widget.kind != PickerKind.book)
          ListTile(
            key: const Key('pick-add-new'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.add_rounded),
            title: Text(switch ((isAuthor, name.isEmpty)) {
              (true, true) => l10n.adminAddAuthor,
              (true, false) => l10n.adminAddNewAuthor(name),
              (false, true) => l10n.adminAddSeries,
              (false, false) => l10n.adminAddNewSeries(name),
            }),
            onTap: () => unawaited(_addNew()),
          ),
      ],
    );
  }
}

/// A delete button's confirmation, then the call; true when deleted.
Future<bool> confirmAndDelete(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String body,
  required Future<void> Function() delete,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showChapterConfirmDialog(
    context: context,
    title: title,
    body: body,
    confirmLabel: l10n.adminDelete,
    cancelLabel: MaterialLocalizations.of(context).cancelButtonLabel,
    destructive: true,
  );
  if (!ok) return false;
  try {
    await delete();
    refreshChapterCatalogue(ref);
    messenger.showSnackBar(SnackBar(content: Text(l10n.adminDeleted)));
    return true;
  } on Object catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(remoteMessage(l10n, e))));
    return false;
  }
}

/// The server's words for a failed call, or a generic message.
String remoteMessage(AppLocalizations l10n, Object error) => switch (error) {
  CatalogRemoteException(:final message?) when message.isNotEmpty => message,
  _ => l10n.genericError,
};

/// A language picked from a list by name, English first; '' is [emptyLabel].
/// Used wherever an admin sets a language, so none of them asks for a code.
class LanguageField extends StatelessWidget {
  const LanguageField({
    required this.id,
    required this.label,
    required this.emptyLabel,
    required this.value,
    required this.onChanged,
    super.key,
    this.helper,
    this.keyPrefix = 'chapter-field',
  });

  final String id;
  final String label;
  final String emptyLabel;
  final String? helper;
  final String value;
  final ValueChanged<String>? onChanged;

  /// The field's key is `$keyPrefix-$id`.
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    String nameOf(String code) => languageName(code) ?? code;
    final codes = {...knownLanguageCodes, if (value.isNotEmpty) value}.toList()
      ..sort((a, b) => nameOf(a).compareTo(nameOf(b)));
    codes
      ..remove('en')
      ..insert(0, 'en');
    return Padding(
      padding: const EdgeInsets.only(bottom: ChapterSpacing.md),
      child: DropdownButtonFormField<String>(
        key: ValueKey('$keyPrefix-$id'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, helperText: helper, helperMaxLines: 3),
        items: [
          DropdownMenuItem(value: '', child: Text(emptyLabel)),
          for (final code in codes) DropdownMenuItem(value: code, child: Text(nameOf(code))),
        ],
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? ''),
      ),
    );
  }
}
