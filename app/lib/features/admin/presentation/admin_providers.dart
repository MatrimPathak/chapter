import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../app/providers.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../../catalog/presentation/catalog_detail_providers.dart';
import '../../catalog/presentation/search_controller.dart';
import '../../discover/presentation/discover_providers.dart';
import '../../library/presentation/library_providers.dart';
import '../../series_progress/presentation/series_progress_section.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';
import '../domain/chapter_catalogue.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(catalogRemoteProvider)),
);

/// Whether the signed-in account is an admin. Asks for a fresh token once per
/// sign-in, so a claim granted since the last sign-in shows.
final isAdminProvider = FutureProvider<bool>((ref) async {
  if (ref.watch(currentUserIdProvider) == null) return false;
  return ref.read(authRepositoryProvider).isAdmin(refresh: true);
});

final adminStatsProvider = FutureProvider.autoDispose<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).stats(),
);

final adminReportsProvider = FutureProvider.autoDispose.family<List<CatalogReport>, ReportStatus>(
  (ref, status) => ref.watch(adminRepositoryProvider).reports(status),
);

// ─── Chapter's own catalogue ───

/// Whether this admin's own searches, scans and book pages look in Chapter's
/// catalogue first. Kept on the server, so it follows the account.
final usesChapterCatalogueProvider = AsyncNotifierProvider<UsesChapterCatalogue, bool>(
  UsesChapterCatalogue.new,
);

class UsesChapterCatalogue extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    if (!await ref.watch(isAdminProvider.future)) return false;
    return ref.watch(adminRepositoryProvider).usesChapterCatalogue();
  }

  /// Throws, leaving the setting as it was, when it can't be saved.
  Future<void> set({required bool on}) async {
    await ref.read(adminRepositoryProvider).setUsesChapterCatalogue(on: on);
    if (!ref.mounted) return;
    state = AsyncData(on);
    // What's already on screen came from the other catalogue.
    final catalog = ref.read(catalogRepositoryProvider);
    ref.invalidate(searchControllerProvider);
    await _refreshShownBooks(catalog, ref.invalidate);
  }
}

/// Everything that shows Chapter's details asks for them again.
Future<void> _refreshShownBooks(
  CatalogRepository catalog,
  void Function(ProviderOrFamily) invalidate,
) async {
  final lists = catalog.forgetLists();
  <ProviderOrFamily>[workDetailProvider, shelfDetailsProvider].forEach(invalidate);
  await lists;
  <ProviderOrFamily>[
    trendingProvider,
    similarBooksProvider,
    discoverSeriesProvider,
    seriesCatalogProvider,
    seriesDetailProvider,
    authorDetailProvider,
  ].forEach(invalidate);
}

/// Your books matching the text; the newest when it's empty.
final chapterBooksProvider = FutureProvider.autoDispose.family<List<ChapterBook>, String>(
  (ref, text) => ref.watch(adminRepositoryProvider).findBooks(text),
);

final chapterAuthorsProvider = FutureProvider.autoDispose.family<List<ChapterAuthor>, String>(
  (ref, text) => ref.watch(adminRepositoryProvider).findAuthors(text),
);

final chapterSeriesListProvider = FutureProvider.autoDispose.family<List<ChapterSeries>, String>(
  (ref, text) => ref.watch(adminRepositoryProvider).findSeries(text),
);

final chapterBookProvider = FutureProvider.autoDispose.family<ChapterBook, String>(
  (ref, id) => ref.watch(adminRepositoryProvider).chapterBook(id),
);

final chapterAuthorPageProvider = FutureProvider.autoDispose.family<ChapterAuthorPage, String>(
  (ref, id) => ref.watch(adminRepositoryProvider).authorPage(id),
);

final chapterSeriesPageProvider = FutureProvider.autoDispose.family<ChapterSeriesPage, String>(
  (ref, id) => ref.watch(adminRepositoryProvider).seriesPage(id),
);

/// After a save or delete: every list, and the counts, show it.
void refreshChapterCatalogue(WidgetRef ref) {
  ref
    ..invalidate(chapterBooksProvider)
    ..invalidate(chapterAuthorsProvider)
    ..invalidate(chapterSeriesListProvider)
    ..invalidate(chapterBookProvider)
    ..invalidate(chapterAuthorPageProvider)
    ..invalidate(chapterSeriesPageProvider)
    ..invalidate(adminStatsProvider);
  // The app's own pages and shelves may be showing what was just changed.
  // The container outlives the form, which closes after a save.
  final container = ProviderScope.containerOf(ref.context, listen: false);
  unawaited(_refreshShownBooks(ref.read(catalogRepositoryProvider), container.invalidate));
}
