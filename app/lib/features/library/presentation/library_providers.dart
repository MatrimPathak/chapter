import 'dart:async';

import 'package:flutter/foundation.dart';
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

/// What Chapter's catalogue says about the books on the shelves (TD-77):
/// its details, and which books it hasn't (hidden). The answer saved on the
/// device comes first, so hidden books never flash in; then the server's.
/// Asked for again only when a book or its edition changes.
final shelfDetailsProvider = StreamProvider<ShelfCatalog>(
  (ref) => userScoped(ref, ShelfCatalog.unknown, (library) async* {
    final catalog = ref.read(catalogRepositoryProvider);
    Map<String, String?>? asked;
    var first = true;
    await for (final entries in library.watchEntriesIncludingRemoved()) {
      final books = {for (final e in entries) e.workId: e.activeEditionId};
      if (mapEquals(books, asked)) continue;
      if (first) {
        first = false;
        yield await catalog.savedShelf().catchError((Object _) => null) ?? ShelfCatalog.unknown;
      }
      final byHand = <String, ShelfHand>{
        for (final e in entries)
          if (e.workId.startsWith('manual-'))
            e.workId: (title: e.book.title, authors: e.book.authorNames),
      };
      final found = (await catalog.shelfDetails(books, byHand: byHand)).valueOrNull;
      // Offline: what was saved (or nothing hidden), until the next change.
      if (found == null) continue;
      asked = books;
      yield found;
    }
  }),
);

/// The ids of the shelf books Chapter's catalogue doesn't have: hidden
/// everywhere, with their sessions and progress (TD-77).
final hiddenWorkIdsProvider = Provider<Set<String>>(
  (ref) => ref.watch(shelfDetailsProvider.select((s) => s.value?.missing ?? const <String>{})),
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
  final library = ref.read(libraryRepositoryProvider);
  final result = await ref
      .read(catalogRepositoryProvider)
      .getWork(WorkById(workId), forDisplay: true);
  final work = result.valueOrNull;
  if (work == null) return;
  await library.refreshEditionLengths(workId, editionLengths(work));
});

/// [userScoped] entries showing Chapter's details, without the books it
/// doesn't have (TD-77). Joined in the stream, so new details never put the
/// shelf back to loading; nothing is shown before the first shelf answer
/// (the saved one, at once), so hidden books never flash in.
Stream<T> shownEntries<T>(
  Ref ref,
  T empty,
  Stream<T> Function(LibraryRepository) build,
  T Function(T saved, ShelfCatalog shelf) show,
) => userScoped(ref, empty, (library) {
  final out = StreamController<T>();
  ShelfCatalog? shelf;
  ({T value})? saved;
  void emit() {
    if ((saved, shelf) case ((:final value), final s?) when !out.isClosed) out.add(show(value, s));
  }

  ref.listen(shelfDetailsProvider, fireImmediately: true, (_, next) {
    final now = switch (next) {
      AsyncData(:final value) => value,
      AsyncError() => shelf ?? ShelfCatalog.unknown,
      _ => null,
    };
    if (now == null || now == shelf) return;
    shelf = now;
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
) => shownEntries(
  ref,
  const [],
  build,
  (saved, s) => [
    for (final e in saved)
      if (!s.hides(e.workId)) e.shownWith(s.details),
  ],
);

/// Safe to watch while signed out: emits nothing-in-library.
final libraryEntriesProvider = StreamProvider<List<LibraryEntry>>(
  (ref) => shownList(ref, (r) => r.watchEntries()),
);

final libraryEntryProvider = StreamProvider.family<LibraryEntry?, String>(
  (ref, workId) => shownEntries(
    ref,
    null,
    (r) => r.watchEntry(workId),
    (saved, s) => saved == null || s.hides(saved.workId) ? null : saved.shownWith(s.details),
  ),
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

/// Recent sessions across all books, newest first; none of a hidden book's.
final recentSessionsProvider = StreamProvider<List<ReadingSession>>((ref) {
  final hidden = ref.watch(hiddenWorkIdsProvider);
  return userScoped(
    ref,
    const [],
    (r) => r
        .watchSessions(limit: 20 + hidden.length)
        .map((all) => [...all.where((s) => !hidden.contains(s.workId)).take(20)]),
  );
});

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

/// The cover badge for a library status: read or reading only. For the
/// Library tab, where every book is in the library.
BookMark? bookMarkOf(ReadingStatus? status) => switch (status) {
  ReadingStatus.read => BookMark.read,
  ReadingStatus.reading => BookMark.reading,
  _ => null,
};

/// The cover badge for a book seen outside the Library tab: read, reading,
/// or in the library with any other status; `null` when it isn't there.
BookMark? libraryMarkOf(ReadingStatus? status) => switch (status) {
  null || ReadingStatus.none => null,
  ReadingStatus.read => BookMark.read,
  ReadingStatus.reading => BookMark.reading,
  ReadingStatus.wantToRead || ReadingStatus.dnf => BookMark.inLibrary,
};

/// The cover the reader has for each book in their library (the one they
/// chose, or the one their edition came with), by work id. Call from `build`.
Map<String, String> watchLibraryCovers(WidgetRef ref) => _withChapterIds(ref, {
  for (final e in ref.watch(libraryEntriesProvider).value ?? const <LibraryEntry>[])
    if (e.book.coverUrl case final url? when url.isNotEmpty) e.workId: url,
});

/// The ids of the books in the library, and Chapter's ids for those it has
/// under another. Call from `build`.
Set<String> watchShelfIds(WidgetRef ref) => _withChapterIds(ref, {
  for (final e in ref.watch(libraryEntriesProvider).value ?? const <LibraryEntry>[]) e.workId: true,
}).keys.toSet();

/// [byShelfId] also keyed by Chapter's id of each book the shelf has under
/// another: search and Discover list Chapter's books by Chapter's id (TD-77).
Map<String, V> _withChapterIds<V>(WidgetRef ref, Map<String, V> byShelfId) {
  final aliases = ref.watch(shelfAliasesProvider);
  if (aliases.isEmpty) return byShelfId;
  return {
    ...byShelfId,
    for (final MapEntry(key: chapterId, value: shelfId) in aliases.entries)
      chapterId: ?byShelfId[shelfId],
  };
}

/// The shelf's id for each book it has under another id than Chapter's
/// catalogue does, by Chapter's id: Chapter's series list a book saved from
/// the existing catalogue by Chapter's id alone.
final shelfAliasesProvider = Provider<Map<String, String>>(
  (ref) => shelfAliases(
    ref.watch(shelfDetailsProvider).value?.details.values ?? const [],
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
Map<String, (BookMark, String)> watchLibraryMarks(WidgetRef ref, AppLocalizations l10n) =>
    _withChapterIds(ref, {
      for (final e in ref.watch(libraryEntriesProvider).value ?? const <LibraryEntry>[])
        if (libraryMarkOf(e.status) case final mark?) e.workId: (mark, statusLabel(l10n, e.status)),
    });
