import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/account_actions.dart';
import '../application/data_exporter.dart';

/// Lets the reader choose which export files to make, then save them on the
/// device or share them (docs/05 §1.5). Everything is built offline.
class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

enum _Busy { none, saving, sharing }

class _ExportScreenState extends ConsumerState<ExportScreen> {
  final _chosen = ExportKind.values.toSet();
  _Busy _busy = _Busy.none;

  Future<void> _run(_Busy what) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(accountActionsProvider);
    final kinds = {..._chosen};
    setState(() => _busy = what);
    try {
      if (what == _Busy.saving) {
        final saved = await actions.saveExport(kinds);
        // Backing out of the first dialog isn't worth a message.
        if (saved > 0) messenger.showSnackBar(SnackBar(content: Text(l10n.exportSaved(saved))));
      } else {
        await actions.shareExport(kinds);
      }
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportFailed)));
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final idle = _busy == _Busy.none;
    final ready = idle && _chosen.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.exportTitle)),
      body: ListView(
        padding: const EdgeInsets.all(ChapterSpacing.gutter),
        children: [
          Text(l10n.exportIntro, style: context.textTheme.bodyMedium),
          const SizedBox(height: ChapterSpacing.lg),
          ChapterCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final kind in ExportKind.values)
                  CheckboxListTile(
                    key: Key('export-${kind.name}'),
                    value: _chosen.contains(kind),
                    onChanged: idle
                        ? (on) => setState(() => on! ? _chosen.add(kind) : _chosen.remove(kind))
                        : null,
                    secondary: Icon(switch (kind) {
                      ExportKind.everything => Icons.inventory_2_outlined,
                      ExportKind.library => Icons.menu_book_outlined,
                      ExportKind.sessions => Icons.timer_outlined,
                      ExportKind.notes => Icons.sticky_note_2_outlined,
                    }),
                    title: Text(switch (kind) {
                      ExportKind.everything => l10n.exportEverythingTitle,
                      ExportKind.library => l10n.exportLibraryTitle,
                      ExportKind.sessions => l10n.exportSessionsTitle,
                      ExportKind.notes => l10n.exportNotesTitle,
                    }),
                    subtitle: Text(
                      '${kind == ExportKind.everything ? 'JSON' : 'CSV'} · ${switch (kind) {
                        ExportKind.everything => l10n.exportEverythingBody,
                        ExportKind.library => l10n.exportLibraryBody,
                        ExportKind.sessions => l10n.exportSessionsBody,
                        ExportKind.notes => l10n.exportNotesBody,
                      }}',
                    ),
                  ),
              ],
            ),
          ),
          if (_chosen.isEmpty) ...[
            const SizedBox(height: ChapterSpacing.sm),
            Text(
              l10n.exportPickOne,
              key: const Key('export-pick-one'),
              style: context.textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: ChapterSpacing.lg),
          ChapterButton(
            key: const Key('export-save'),
            label: l10n.exportSave,
            icon: const Icon(Icons.download_rounded),
            expand: true,
            isLoading: _busy == _Busy.saving,
            onPressed: ready ? () => _run(_Busy.saving) : null,
          ),
          const SizedBox(height: ChapterSpacing.sm),
          ChapterButton(
            key: const Key('export-share'),
            label: l10n.exportShare,
            icon: const Icon(Icons.ios_share_outlined),
            variant: ChapterButtonVariant.secondary,
            expand: true,
            isLoading: _busy == _Busy.sharing,
            onPressed: ready ? () => _run(_Busy.sharing) : null,
          ),
        ],
      ),
    );
  }
}
