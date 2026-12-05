import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../progress/domain/progress_event.dart';
import '../../reading/domain/reading_session.dart';
import '../domain/library_models.dart';
import '../domain/library_repository.dart';
import 'progress_format.dart';

/// Runs [build] with the user's repository, or returns [empty] when signed
/// out. Watches only the uid and *reads* the repository: watching the
/// user-scoped chain would make it throw (no uid) while screens are still
/// mounted during the sign-out transition.
Stream<T> userScoped<T>(Ref ref, T empty, Stream<T> Function(LibraryRepository) build) {
  if (ref.watch(currentUserIdProvider) == null) return Stream.value(empty);
  return build(ref.read(libraryRepositoryProvider));
}

/// Safe to watch while signed out: emits nothing-in-library.
final libraryEntriesProvider = StreamProvider<List<LibraryEntry>>(
  (ref) => userScoped(ref, const [], (r) => r.watchEntries()),
);

final libraryEntryProvider = StreamProvider.family<LibraryEntry?, String>(
  (ref, workId) => userScoped(ref, null, (r) => r.watchEntry(workId)),
);

final readThroughsProvider = StreamProvider.family<List<ReadThrough>, String>(
  (ref, workId) => userScoped(ref, const [], (r) => r.watchReadThroughs(workId)),
);

final userEditionsProvider = StreamProvider.family<List<UserEdition>, String>(
  (ref, workId) => userScoped(ref, const [], (r) => r.watchEditions(workId)),
);

/// Latest progress event per read-through id.
final latestProgressProvider = StreamProvider<Map<String, ProgressEvent>>(
  (ref) => userScoped(ref, const {}, (r) => r.watchLatestProgress()),
);

/// Progress log of one read-through, oldest first.
final progressLogProvider = StreamProvider.family<List<ProgressEvent>, String>(
  (ref, readThroughId) => userScoped(ref, const [], (r) => r.watchProgress(readThroughId)),
);

/// Recent sessions across all books, newest first.
final recentSessionsProvider = StreamProvider<List<ReadingSession>>(
  (ref) => userScoped(ref, const [], (r) => r.watchSessions(limit: 20)),
);

/// Sessions of one book, newest first.
final bookSessionsProvider = StreamProvider.family<List<ReadingSession>, String>(
  (ref, workId) => userScoped(ref, const [], (r) => r.watchSessions(workId: workId)),
);

/// An entry with its current progress (if any).
class ShelfItem {
  const ShelfItem(this.entry, this.progress);

  final LibraryEntry entry;
  final ProgressEvent? progress;

  /// Most recent activity: progress or a status change.
  DateTime get lastActivity {
    final p = progress?.recordedAt;
    final s = entry.statusChangedAt ?? entry.addedAt;
    return p != null && p.isAfter(s) ? p : s;
  }
}

/// Joins entries with their active read-through's progress. A function, not
/// a derived provider: chained providers re-notifying during a widget build
/// trip Riverpod's "markNeedsBuild during build" assertion on sign-out.
AsyncValue<List<ShelfItem>> joinShelf(
  AsyncValue<List<LibraryEntry>> entries,
  AsyncValue<Map<String, ProgressEvent>> progress,
) => switch ((entries, progress)) {
  (AsyncData(value: final e), AsyncData(value: final p)) => AsyncData([
    for (final entry in e)
      ShelfItem(entry, entry.activeReadThroughId == null ? null : p[entry.activeReadThroughId]),
  ]),
  (AsyncError(:final error, :final stackTrace), _) ||
  (_, AsyncError(:final error, :final stackTrace)) => AsyncError(error, stackTrace),
  _ => const AsyncLoading(),
};

/// Watches the whole shelf (entries + progress).
AsyncValue<List<ShelfItem>> watchShelf(WidgetRef ref) =>
    joinShelf(ref.watch(libraryEntriesProvider), ref.watch(latestProgressProvider));

/// Home's Continue Reading: books being read, most recent activity first.
List<ShelfItem> continueReading(List<ShelfItem> items) =>
    items.where((i) => i.entry.status == ReadingStatus.reading).toList()
      ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));

/// Each series together in reading order; books outside a series come last.
int compareBySeriesOrder(BookSummary a, BookSummary b) {
  int byTitle() => a.title.toLowerCase().compareTo(b.title.toLowerCase());
  final seriesA = a.seriesName?.toLowerCase();
  final seriesB = b.seriesName?.toLowerCase();
  if (seriesA == null || seriesB == null) {
    if (seriesA != seriesB) return seriesA == null ? 1 : -1;
    return byTitle();
  }
  final series = seriesA.compareTo(seriesB);
  if (series != 0) return series;
  final positionA = a.seriesPosition ?? double.infinity;
  final positionB = b.seriesPosition ?? double.infinity;
  final position = positionA.compareTo(positionB);
  return position != 0 ? position : byTitle();
}

/// Library summary of a catalog work (denormalized onto the entry).
/// [edition] is the copy being added: its cover is the one the reader sees.
BookSummary bookSummaryOf(CatalogWork w, {CatalogEdition? edition}) {
  final series = w.series.where((s) => s.isPrimary).firstOrNull ?? w.series.firstOrNull;
  final year = int.tryParse(
    RegExp(r'\d{4}').firstMatch(w.firstPublishedDate ?? '')?.group(0) ?? '',
  );
  return BookSummary(
    title: w.title,
    subtitle: w.subtitle,
    authorNames: [for (final a in w.authors) a.name],
    coverUrl: edition?.coverUrl ?? w.coverUrl,
    // The copy being read sets the page count shown everywhere.
    pageCount: edition?.pageCount ?? w.pageCount,
    seriesId: series?.seriesId,
    seriesName: series?.name,
    seriesPosition: series?.position,
    genres: w.genres,
    // Ignores catalog typos such as 0027 for 2027.
    firstPublishedYear: year != null && year >= 1450 ? year : null,
  );
}

UserEdition userEditionOf(CatalogEdition e, {bool owned = false}) => UserEdition(
  editionId: e.id,
  workId: e.workId,
  format: e.format,
  owned: owned,
  isbn13: e.isbn13,
  publisher: e.publisher,
  coverUrl: e.coverUrl,
  pageCount: e.pageCount,
  audioDurationSec: e.audioDurationSec,
);

/// The cover badge for a library status: read or reading only.
BookMark? bookMarkOf(ReadingStatus? status) => switch (status) {
  ReadingStatus.read => BookMark.read,
  ReadingStatus.reading => BookMark.reading,
  _ => null,
};

/// The cover the reader has for each book in their library (the one they
/// chose, or the one their edition came with), by work id. Call from `build`.
Map<String, String> watchLibraryCovers(WidgetRef ref) => {
  for (final e in ref.watch(libraryEntriesProvider).value ?? const <LibraryEntry>[])
    if (e.book.coverUrl case final url? when url.isNotEmpty) e.workId: url,
};

/// [work]'s cover as the reader knows it: theirs when it's in their library,
/// else the catalog's.
String? coverOf(WorkSummary work, Map<String, String> covers) =>
    (work.id == null ? null : covers[work.id]) ?? work.coverUrl;

/// Badges for catalog books (search, series, authors), by work id, from
/// what's in the library. Call from `build`.
Map<String, (BookMark, String)> watchLibraryMarks(WidgetRef ref, AppLocalizations l10n) => {
  for (final e in ref.watch(libraryEntriesProvider).value ?? const <LibraryEntry>[])
    if (bookMarkOf(e.status) case final mark?) e.workId: (mark, statusLabel(l10n, e.status)),
};
