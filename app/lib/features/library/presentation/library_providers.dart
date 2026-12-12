import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../progress/domain/progress_event.dart';
import '../../reading/domain/reading_session.dart';
import '../domain/isbn_editions.dart';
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

/// Chapter's details for the books on the shelves, by work id, when an admin
/// uses that catalogue; empty for everyone else. Asked for again only when a
/// book or its edition changes.
final shelfDetailsProvider = StreamProvider<Map<String, ShelfDetails>>(
  (ref) => userScoped(ref, const {}, (library) async* {
    final catalog = ref.read(catalogRepositoryProvider);
    if (!await ref.read(authRepositoryProvider).isAdmin()) return;
    Map<String, String?>? asked;
    await for (final entries in library.watchEntriesIncludingRemoved()) {
      final books = {
        for (final e in entries)
          if (!isManualWork(e.workId)) e.workId: e.activeEditionId,
      };
      if (mapEquals(books, asked)) continue;
      final found = (await catalog.shelfDetails(books)).valueOrNull;
      // Offline with nothing saved: what the library has, until the next change.
      if (found == null) continue;
      asked = books;
      yield found;
    }
  }),
);

/// Each edition's page count and listening time in [work], by edition id
/// and by `isbn:<ISBN-13>` (a reader's copy may be known by its ISBN).
Map<String, ({int? pageCount, int? audioDurationSec})> editionLengths(CatalogWork work) => {
  for (final e in work.editions) ...{
    if (e.isbn13 case final isbn?)
      'isbn:$isbn': (pageCount: e.pageCount, audioDurationSec: e.audioDurationSec),
  },
  for (final e in work.editions)
    e.id: (pageCount: e.pageCount, audioDurationSec: e.audioDurationSec),
};

/// Brings the reader's copies of book [workId]'s editions up to date with the
/// catalogue (page counts and listening times an admin corrected), once while
/// it's watched: Home watches it for the books in progress.
final editionLengthRefreshProvider = FutureProvider.autoDispose.family<void, String>((
  ref,
  workId,
) async {
  if (isManualWork(workId)) return;
  final library = ref.read(libraryRepositoryProvider);
  final result = await ref
      .read(catalogRepositoryProvider)
      .getWork(WorkById(workId), forDisplay: true);
  final work = result.valueOrNull;
  if (work == null) return;
  await library.refreshEditionLengths(workId, editionLengths(work));
});

/// [userScoped] entries showing Chapter's details where there are any. Joined
/// in the stream, so new details never put the shelf back to loading.
Stream<T> shownEntries<T>(
  Ref ref,
  T empty,
  Stream<T> Function(LibraryRepository) build,
  T Function(T saved, Map<String, ShelfDetails> details) show,
) => userScoped(ref, empty, (library) {
  final out = StreamController<T>();
  var details = const <String, ShelfDetails>{};
  ({T value})? saved;
  void emit() {
    if (saved case (:final value) when !out.isClosed) out.add(show(value, details));
  }

  ref.listen(shelfDetailsProvider, fireImmediately: true, (_, next) {
    final now = next.value ?? const <String, ShelfDetails>{};
    if (mapEquals(now, details)) return;
    details = now;
    emit();
  });
  final sub = build(library).listen((value) {
    saved = (value: value);
    emit();
  }, onError: out.addError);
  ref.onDispose(() {
    unawaited(sub.cancel());
    unawaited(out.close());
  });
  return out.stream;
});

/// [shownEntries] for a list of books.
Stream<List<LibraryEntry>> shownList(
  Ref ref,
  Stream<List<LibraryEntry>> Function(LibraryRepository) build,
) => shownEntries(ref, const [], build, (saved, d) => [for (final e in saved) e.shownWith(d)]);

/// Safe to watch while signed out: emits nothing-in-library.
final libraryEntriesProvider = StreamProvider<List<LibraryEntry>>(
  (ref) => shownList(ref, (r) => r.watchEntries()),
);

final libraryEntryProvider = StreamProvider.family<LibraryEntry?, String>(
  (ref, workId) =>
      shownEntries(ref, null, (r) => r.watchEntry(workId), (saved, d) => saved?.shownWith(d)),
);

final readThroughsProvider = StreamProvider.family<List<ReadThrough>, String>(
  (ref, workId) => userScoped(ref, const [], (r) => r.watchReadThroughs(workId)),
);

final userEditionsProvider = StreamProvider.family<List<UserEdition>, String>(
  (ref, workId) => userScoped(ref, const [], (r) => r.watchEditions(workId)),
);

/// Each read-through's progress: its furthest edition (TD-75).
final latestProgressProvider = StreamProvider<Map<String, ProgressEvent>>(
  (ref) => userScoped(ref, const {}, (r) => r.watchLatestProgress()),
);

/// Each read-through's current position per edition, newest first.
final editionProgressProvider = StreamProvider<Map<String, List<ProgressEvent>>>(
  (ref) => userScoped(ref, const {}, (r) => r.watchEditionProgress()),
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
  const ShelfItem(this.entry, this.progress, {this.editions = const []});

  final LibraryEntry entry;

  /// The furthest of [editions] (TD-75).
  final ProgressEvent? progress;

  /// The current position in each edition read in this read-through,
  /// newest first.
  final List<ProgressEvent> editions;

  /// Most recent activity: progress or a status change.
  DateTime get lastActivity {
    final p = (editions.firstOrNull ?? progress)?.recordedAt;
    final s = entry.statusChangedAt ?? entry.addedAt;
    return p != null && p.isAfter(s) ? p : s;
  }
}

/// Joins entries with their active read-through's progress per edition. A function, not
/// a derived provider: chained providers re-notifying during a widget build
/// trip Riverpod's "markNeedsBuild during build" assertion on sign-out.
AsyncValue<List<ShelfItem>> joinShelf(
  AsyncValue<List<LibraryEntry>> entries,
  AsyncValue<Map<String, List<ProgressEvent>>> progress,
) => switch ((entries, progress)) {
  (AsyncData(value: final e), AsyncData(value: final p)) => AsyncData([
    for (final entry in e)
      if (p[entry.activeReadThroughId] ?? const <ProgressEvent>[] case final editions)
        ShelfItem(entry, ProgressEvent.furthest(editions), editions: editions),
  ]),
  (AsyncError(:final error, :final stackTrace), _) ||
  (_, AsyncError(:final error, :final stackTrace)) => AsyncError(error, stackTrace),
  _ => const AsyncLoading(),
};

/// Watches the whole shelf (entries + progress).
AsyncValue<List<ShelfItem>> watchShelf(WidgetRef ref) =>
    joinShelf(ref.watch(libraryEntriesProvider), ref.watch(editionProgressProvider));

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
  if (position != 0) return position;
  // The single volume, then its parts in order.
  final part = (a.partNumber ?? 0).compareTo(b.partNumber ?? 0);
  return part != 0 ? part : byTitle();
}

/// Library summary of a catalog work (denormalized onto the entry).
/// [edition] is the copy being added: its cover is the one the reader sees.
BookSummary bookSummaryOf(CatalogWork w, {CatalogEdition? edition}) {
  final series = w.series.where((s) => s.isPrimary).firstOrNull ?? w.series.firstOrNull;
  final year = int.tryParse(
    RegExp(r'\d{4}').firstMatch(w.firstPublishedDate ?? '')?.group(0) ?? '',
  );
  return BookSummary(
    title: w.inEdition(edition).title,
    subtitle: w.inEdition(edition).subtitle,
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

/// The ids of the books in the library. Call from `build`.
Set<String> watchShelfIds(WidgetRef ref) => {
  for (final e in ref.watch(libraryEntriesProvider).value ?? const <LibraryEntry>[]) e.workId,
};

/// The shelf's id for each book it has under another id than Chapter's
/// catalogue does, by Chapter's id: Chapter's series list a book saved from
/// the existing catalogue by Chapter's id alone.
final shelfAliasesProvider = Provider<Map<String, String>>(
  (ref) => shelfAliases(
    ref.watch(shelfDetailsProvider).value?.values ?? const [],
    active: {
      for (final e in ref.watch(libraryEntriesProvider).value ?? const <LibraryEntry>[]) e.workId,
    },
  ),
);

/// Chapter's id to the shelf's id, for books in [active] only: a removed copy
/// never redirects, nor does a Chapter id that is itself on the shelf.
Map<String, String> shelfAliases(Iterable<ShelfDetails> details, {required Set<String> active}) => {
  for (final d in details)
    if (d.chapterId case final id?
        when id != d.workId && active.contains(d.workId) && !active.contains(id))
      id: d.workId,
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
