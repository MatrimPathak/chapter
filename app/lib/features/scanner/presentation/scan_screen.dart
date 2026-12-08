import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../app/providers.dart';
import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/presentation/book_detail_screen.dart'
    show NotInChapterNotice, OtherVersionNotice;
import '../../catalog/presentation/catalog_error.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_sheets.dart';
import '../../library/presentation/progress_format.dart';
import '../domain/isbn.dart';
import 'scan_controller.dart';

/// ISBN barcode scanner (brief §7). Camera permission is requested by
/// `mobile_scanner` when the preview starts; denial falls back to typing.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, this.cameraBuilder, this.pickOnly = false});

  /// Returns the scanned or typed ISBN-13 instead of looking it up: the add
  /// sheet uses it to check which edition the reader holds.
  final bool pickOnly;

  /// Test seam: replaces the live camera preview.
  final Widget Function(BuildContext context, void Function(String raw) onDetect)? cameraBuilder;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  MobileScannerController? _camera;

  @override
  void initState() {
    super.initState();
    if (widget.cameraBuilder == null) {
      _camera = MobileScannerController(
        formats: const [BarcodeFormat.ean13],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    unawaited(_camera?.dispose());
    super.dispose();
  }

  bool _picked = false;

  /// The typed-ISBN sheet is open: the camera mustn't answer for it.
  bool _typing = false;

  void _onDetect(String raw) {
    if (!widget.pickOnly) {
      unawaited(ref.read(scanControllerProvider.notifier).onBarcode(raw));
      return;
    }
    if (_typing) return;
    final isbn = Isbn.fromBarcode(raw);
    if (isbn == null) {
      _snack(AppLocalizations.of(context).scanNotBook);
    } else {
      _pick(isbn);
    }
  }

  void _pick(String isbn) {
    if (_picked) return;
    _picked = true;
    Navigator.of(context).pop(isbn);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(scanControllerProvider);

    ref.listen(scanControllerProvider, (_, next) {
      switch (next) {
        case ScanFound(:final isbn, :final lookup):
          unawaited(_camera?.stop());
          unawaited(_showFound(isbn, lookup));
        case ScanNotABook():
          _snack(l10n.scanNotBook);
          ref.read(scanControllerProvider.notifier).reset();
        case ScanNotFound(:final isbn):
          unawaited(_camera?.stop());
          unawaited(_showNotFound(isbn));
        case ScanFailed(:final failure):
          // Busy or unreachable is not "no such book": say so, so the
          // reader tries again instead of adding the book by hand.
          _snack(catalogErrorMessage(l10n, failure));
        case ScanIdle() || ScanLookingUp():
          break;
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pickOnly ? l10n.scanPickTitle : l10n.scanTitle),
        actions: [
          if (_camera != null)
            IconButton(
              tooltip: l10n.scanTorch,
              icon: const Icon(Icons.flashlight_on_outlined),
              onPressed: () => unawaited(_camera!.toggleTorch()),
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(ChapterSpacing.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ChapterRadius.lg),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: Colors.black),
                      if (widget.cameraBuilder != null)
                        widget.cameraBuilder!(context, _onDetect)
                      else
                        MobileScanner(
                          controller: _camera,
                          onDetect: (capture) {
                            final raw = capture.barcodes.firstOrNull?.rawValue;
                            if (raw != null) _onDetect(raw);
                          },
                          errorBuilder: (context, error) => _CameraUnavailable(
                            permissionDenied:
                                error.errorCode == MobileScannerErrorCode.permissionDenied,
                            onManual: _enterManually,
                          ),
                        ),
                      const _Viewfinder(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ChapterSpacing.lg),
              // Scrolls when large text wouldn't otherwise leave room for it.
              Flexible(
                flex: 2,
                child: SingleChildScrollView(
                  child: ChapterCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            state is ScanLookingUp
                                ? l10n.scanLookingUp(state.isbn)
                                : l10n.scanInstructions,
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodyLarge,
                          ),
                        ),
                        if (state is ScanLookingUp) ...[
                          const SizedBox(height: ChapterSpacing.md),
                          // The book is on its way: a book-shaped placeholder.
                          const SkeletonPulse(
                            key: Key('scan-looking-up'),
                            child: SkeletonBookTile(coverWidth: 56),
                          ),
                        ],
                        const SizedBox(height: ChapterSpacing.lg),
                        ChapterButton(
                          label: l10n.scanEnterManually,
                          variant: ChapterButtonVariant.secondary,
                          onPressed: state is ScanLookingUp ? null : _enterManually,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _enterManually() async {
    // Validate inside the sheet, close it, *then* look up — otherwise the
    // "found" sheet would open on top of this one and be dismissed with it.
    _typing = true;
    final isbn = await askTypedIsbn(context);
    _typing = false;
    if (isbn == null || !mounted) return;
    if (widget.pickOnly) {
      _pick(isbn);
    } else {
      await ref.read(scanControllerProvider.notifier).onTyped(isbn);
    }
  }

  /// No catalog knows this ISBN: offer to add the book by hand under it.
  Future<void> _showNotFound(String isbn) async {
    final l10n = AppLocalizations.of(context);
    final add = await showChapterSheet<bool>(
      context: context,
      title: l10n.scanNotFound(isbn),
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.scanNotFoundBody, style: sheetContext.textTheme.bodyMedium),
          const SizedBox(height: ChapterSpacing.xl),
          ChapterButton(
            key: const Key('scan-add-manually'),
            label: l10n.manualBookAdd,
            expand: true,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
          const SizedBox(height: ChapterSpacing.sm),
          ChapterButton(
            label: l10n.scanAgain,
            expand: true,
            variant: ChapterButtonVariant.text,
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (add ?? false) {
      final workId = await showManualBookSheet(context, ref, isbn: isbn);
      if (!mounted) return;
      if (workId != null) {
        context.pushReplacement(AppRoutes.book('id:$workId'));
        return;
      }
    }
    ref.read(scanControllerProvider.notifier).reset();
    unawaited(_camera?.start());
  }

  Future<void> _showFound(String isbn, WorkLookup lookup) async {
    final l10n = AppLocalizations.of(context);
    final edition = lookup.work.editions.where((e) => e.id == lookup.editionId).firstOrNull;
    final work = lookup.work.inEdition(edition);
    // Already on the shelves: there's nothing to add, only the book to open.
    // Signed out (only during sign-out), there is no library to look in.
    final signedIn = ref.read(currentUserIdProvider) != null;
    final repo = signedIn ? ref.read(libraryRepositoryProvider) : null;
    final entry = await repo?.watchEntry(work.id).first;
    final wished = (await repo?.watchWishlist().first)?.any((e) => e.workId == work.id) ?? false;
    // The same story, as one volume or in parts: adding this one is fine, but
    // worth knowing first.
    var hasOther = false;
    if (repo != null && entry == null && work.otherVersions.isNotEmpty) {
      final shelf = {for (final e in await repo.watchEntries().first) e.workId};
      hasOther = work.otherVersions.any((v) => v.isOn(shelf));
    }
    if (!mounted) return;
    final action = await showChapterSheet<_FoundAction>(
      context: context,
      title: l10n.scanFound,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(
                title: work.title,
                author: work.authors.firstOrNull?.name,
                imageUrl: edition?.coverUrl ?? work.coverUrl,
                width: 84,
              ),
              const SizedBox(width: ChapterSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(work.title, style: sheetContext.textTheme.headlineSmall),
                    if (work.authors.isNotEmpty)
                      Text(work.authorLine, style: sheetContext.textTheme.bodyMedium),
                    const SizedBox(height: ChapterSpacing.xs),
                    Text(
                      [
                        ?edition?.publisher,
                        if ((edition?.pageCount ?? work.pageCount) != null)
                          l10n.bookPages((edition?.pageCount ?? work.pageCount)!),
                        ?edition?.isbn13,
                      ].join(' · '),
                      style: sheetContext.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (work.chapter == ChapterMatch.missing) ...[
            const SizedBox(height: ChapterSpacing.md),
            const NotInChapterNotice(),
          ],
          if (hasOther) ...[
            const SizedBox(height: ChapterSpacing.md),
            OtherVersionNotice(work: work),
          ],
          if (entry != null) ...[
            const SizedBox(height: ChapterSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ChapterPill(
                key: const Key('scan-in-library'),
                label: l10n.scanInLibrary(statusLabel(l10n, entry.status)),
                icon: Icons.check_circle_outline_rounded,
                tone: ChapterPillTone.highlight,
              ),
            ),
          ],
          const SizedBox(height: ChapterSpacing.xl),
          if (entry == null) ...[
            ChapterButton(
              key: const Key('scan-add'),
              label: l10n.scanAddToLibrary,
              expand: true,
              icon: const Icon(Icons.add),
              onPressed: () => Navigator.of(sheetContext).pop(_FoundAction.add),
            ),
            const SizedBox(height: ChapterSpacing.sm),
            ChapterButton(
              key: const Key('scan-wishlist'),
              label: wished ? l10n.wishlistLabel : l10n.wishlistAdd,
              expand: true,
              variant: ChapterButtonVariant.secondary,
              icon: Icon(wished ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined),
              onPressed: wished
                  ? null
                  : () => Navigator.of(sheetContext).pop(_FoundAction.wishlist),
            ),
            const SizedBox(height: ChapterSpacing.sm),
          ],
          ChapterButton(
            key: const Key('scan-view'),
            label: l10n.scanViewBook,
            expand: true,
            variant: entry == null ? ChapterButtonVariant.text : ChapterButtonVariant.primary,
            onPressed: () => Navigator.of(sheetContext).pop(_FoundAction.view),
          ),
          const SizedBox(height: ChapterSpacing.sm),
          ChapterButton(
            label: l10n.scanAgain,
            expand: true,
            variant: ChapterButtonVariant.text,
            onPressed: () => Navigator.of(sheetContext).pop(_FoundAction.again),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == _FoundAction.wishlist) {
      await ref
          .read(libraryRepositoryProvider)
          .addToWishlist(
            workId: work.id,
            book: bookSummaryOf(work, edition: edition),
          );
      if (!mounted) return;
      _snack(l10n.wishlistAdded);
    }
    if (action == _FoundAction.add) {
      // A scanned copy is usually one the user holds: default to owned.
      await showAddToLibrarySheet(
        context,
        ref,
        work,
        scanned: true,
        isbn: isbn,
        editionId: lookup.editionId,
        owned: true,
      );
      if (!mounted) return;
    }
    if (action == _FoundAction.view) {
      context.pushReplacement(
        AppRoutes.book('id:${work.id}', editionId: lookup.editionId, isbn: isbn),
      );
    } else {
      ref.read(scanControllerProvider.notifier).reset();
      unawaited(_camera?.start());
    }
  }
}

enum _FoundAction { add, wishlist, view, again }

/// Asks for an ISBN-10 or -13; the ISBN-13, or `null` if the reader backs out.
Future<String?> askTypedIsbn(BuildContext context) => showChapterSheet<String>(
  context: context,
  title: AppLocalizations.of(context).scanManualTitle,
  builder: (sheetContext) => _ManualIsbnForm(
    onSubmit: (value) {
      final normalized = Isbn.normalize(value);
      if (normalized != null) Navigator.of(sheetContext).pop(normalized);
      return normalized != null;
    },
  ),
);

/// Opens the camera to read one ISBN barcode (or type one); the ISBN-13.
Future<String?> scanIsbn(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push<String>(MaterialPageRoute(builder: (_) => const ScanScreen(pickOnly: true)));

class _ManualIsbnForm extends StatefulWidget {
  const _ManualIsbnForm({required this.onSubmit});

  /// Returns false when the input is not a valid ISBN.
  final bool Function(String value) onSubmit;

  @override
  State<_ManualIsbnForm> createState() => _ManualIsbnFormState();
}

class _ManualIsbnFormState extends State<_ManualIsbnForm> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final ok = widget.onSubmit(_text.text);
    if (!ok && mounted) {
      setState(() => _error = AppLocalizations.of(context).scanManualInvalid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapterTextField(
          controller: _text,
          autofocus: true,
          label: l10n.bookIsbn,
          hint: l10n.scanManualHint,
          errorText: _error,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: ChapterSpacing.lg),
        ChapterButton(label: l10n.scanLookUp, expand: true, onPressed: _submit),
      ],
    );
  }
}

class _Viewfinder extends StatelessWidget {
  const _Viewfinder();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Center(
      child: Container(
        width: 240,
        height: 140,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white70, width: 2),
          borderRadius: BorderRadius.circular(ChapterRadius.md),
        ),
      ),
    ),
  );
}

class _CameraUnavailable extends StatelessWidget {
  const _CameraUnavailable({required this.permissionDenied, required this.onManual});

  final bool permissionDenied;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ColoredBox(
      color: context.chapterColors.paper,
      child: EmptyState(
        icon: Icons.no_photography_outlined,
        title: permissionDenied ? l10n.scanPermissionTitle : l10n.scanCameraError,
        body: l10n.scanPermissionBody,
        actionLabel: l10n.scanEnterManually,
        onAction: onManual,
      ),
    );
  }
}
