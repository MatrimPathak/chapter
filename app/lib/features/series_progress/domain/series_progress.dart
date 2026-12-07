import 'package:meta/meta.dart';

import '../../catalog/domain/catalog_models.dart';
import '../../library/domain/library_models.dart';

/// Where one book of a series stands for the reader.
enum SeriesBookState { read, reading, inLibrary, notInLibrary }

/// Which list a series belongs in.
enum SeriesKind {
  /// Read in order so far, with books left.
  inProgress,
  completed,

  /// In the library, but nothing started.
  notStarted,

  /// Read out of order: not shown anywhere.
  outOfOrder,
}

@immutable
class SeriesBook {
  const SeriesBook({
    required this.position,
    required this.title,
    required this.workId,
    required this.state,
    this.progress,
    this.coverUrl,
    this.workKey,
    this.releaseYear,
  });

  final int position;
  final String title;
  final String workId;
  final SeriesBookState state;

  /// The reader's own cover when the book is in the library, else the catalog's.
  final String? coverUrl;

  /// Opens the book page (`id:` or `ref:`); `null` when the catalog gave neither.
  final String? workKey;

  /// The year the catalog says it comes out; `null` when unknown.
  final int? releaseYear;

  /// Not out by [year] as far as the catalog knows. Only the year is known,
  /// so a book due later in [year] counts as released.
  bool isUnreleased(int year) => releaseYear != null && releaseYear! > year;

  /// 0-1 for a book being read, when known.
  final double? progress;
}

@immutable
class SeriesProgress {
  const SeriesProgress({
    required this.seriesId,
    required this.name,
    required this.books,
    this.asOfYear,
  });

  final String seriesId;
  final String name;

  /// The main numbered books, in reading order.
  final List<SeriesBook> books;

  /// The current year, to tell which books aren't out yet; `null` treats
  /// every book as out.
  final int? asOfYear;

  /// Not out yet as of [asOfYear]. A book already read or being read is out,
  /// whatever the catalog says.
  bool isUnreleased(SeriesBook b) =>
      asOfYear != null &&
      b.state != SeriesBookState.read &&
      b.state != SeriesBookState.reading &&
      b.isUnreleased(asOfYear!);

  /// Books out so far: what completion counts against.
  int get released => books.where((b) => !isUnreleased(b)).length;

  int get total => books.length;
  int get read => books.where((b) => b.state == SeriesBookState.read).length;

  /// Books in the library that aren't finished, including the one being read.
  int get inLibrary => books
      .where((b) => b.state == SeriesBookState.inLibrary || b.state == SeriesBookState.reading)
      .length;

  /// The first book not yet read, if any.
  SeriesBook? get frontier => books.where((b) => b.state != SeriesBookState.read).firstOrNull;

  /// The book being read, wherever it is in the series.
  SeriesBook? get current => books.where((b) => b.state == SeriesBookState.reading).firstOrNull;

  /// The book to read next, when nothing in the series is being read.
  SeriesBook? get next => current == null ? frontier : null;

  /// How far through the series the reader is, 0-1: books read, plus the
  /// share read of the one being read, out of the books released so far.
  /// Books not out yet stay in the series but don't count.
  double get completion {
    if (books.isEmpty) return 0;
    final partial = (current?.progress ?? 0).clamp(0.0, 1.0);
    final out = released;
    return out == 0 ? 0 : (read + partial) / out;
  }

  /// The next part of the series after the latest book read or being read.
  /// A book the reader owns comes first: the first later book in the library,
  /// even if one before it isn't. Only when no later book is in the library,
  /// the next book from the catalog. Books not out by [year] are never
  /// offered. `null` when the series has no more.
  SeriesBook? upcoming(int year) {
    final reading = current;
    final start = reading != null
        ? books.indexOf(reading) + 1
        : frontier == null
        ? books.length
        : books.indexOf(frontier!);
    final rest = books.skip(start).where((b) => !b.isUnreleased(year));
    return rest.where((b) => b.state == SeriesBookState.inLibrary).firstOrNull ??
        rest.where((b) => b.state == SeriesBookState.notInLibrary).firstOrNull;
  }

  /// Every book out so far is read, with more still to come: waiting for
  /// the next release rather than partway through.
  bool get caughtUp => read < total && read == released;

  SeriesKind get kind {
    if (books.isEmpty) return SeriesKind.outOfOrder;
    if (read == total) return SeriesKind.completed;
    final started = books.any(
      (b) => b.state == SeriesBookState.read || b.state == SeriesBookState.reading,
    );
    if (!started) return SeriesKind.notStarted;
    // In order: everything before the first unread book is read, and nothing
    // after it has been started.
    final f = books.indexOf(frontier!);
    final later = books
        .skip(f + 1)
        .any((b) => b.state == SeriesBookState.read || b.state == SeriesBookState.reading);
    return later ? SeriesKind.outOfOrder : SeriesKind.inProgress;
  }

  /// Matches the reader's books to [series]' main books, by catalog id and
  /// then by series position. `null` when the series has no numbered books or
  /// none of them are in the library.
  static SeriesProgress? from(
    CatalogSeries series,
    Iterable<SeriesShelfBook> mine, {
    int? asOfYear,
  }) {
    // A prequel numbered 0 counts when the catalog calls it a main book.
    final main = series.entries
        .where((e) => e.isPrimary && e.position != null && e.position! >= 0)
        .toList();
    if (main.isEmpty) return null;
    final byWork = <String, SeriesShelfBook>{};
    final byPosition = <int, SeriesShelfBook>{};
    for (final b in mine) {
      _keepBest(byWork, b.workId, b);
      final p = b.position;
      if (b.seriesId == series.id && p != null && p == p.roundToDouble()) {
        _keepBest(byPosition, p.round(), b);
      }
    }
    final books = <SeriesBook>[];
    final seen = <int>{};
    for (final e in main) {
      final position = e.position!.round();
      if (!seen.add(position)) continue;
      // Both a copy with this exact id and one at this position may exist:
      // the further along wins.
      final candidates = [?byWork[e.work.id], ?byPosition[position]];
      final mineHere = candidates.isEmpty
          ? null
          : candidates.reduce((a, b) => b.state.index < a.state.index ? b : a);
      books.add(
        SeriesBook(
          position: position,
          title: e.work.title,
          workId: mineHere?.workId ?? e.work.id ?? '',
          state: mineHere?.state ?? SeriesBookState.notInLibrary,
          progress: mineHere?.progress,
          coverUrl: mineHere?.coverUrl ?? e.work.coverUrl,
          // The catalog's year, else the one the reader's own copy carries.
          releaseYear: e.work.firstPublishedYear ?? mineHere?.releaseYear,
          workKey: mineHere != null
              ? 'id:${mineHere.workId}'
              : e.work.id != null
              ? 'id:${e.work.id}'
              : 'ref:${e.work.ref.provider.name}:${e.work.ref.externalId}',
        ),
      );
    }
    if (!books.any((b) => b.state != SeriesBookState.notInLibrary)) return null;
    return SeriesProgress(seriesId: series.id, name: series.name, books: books, asOfYear: asOfYear);
  }

  static void _keepBest<K>(Map<K, SeriesShelfBook> map, K key, SeriesShelfBook b) {
    final had = map[key];
    if (had == null || b.state.index < had.state.index) map[key] = b;
  }
}

/// A library book as series progress sees it.
@immutable
class SeriesShelfBook {
  const SeriesShelfBook({
    required this.workId,
    required this.seriesId,
    required this.position,
    required this.state,
    this.progress,
    this.coverUrl,
    this.releaseYear,
  });

  /// Read, reading or in the library (want to read, did not finish).
  factory SeriesShelfBook.of(LibraryEntry entry, {double? progress}) => SeriesShelfBook(
    workId: entry.workId,
    seriesId: entry.book.seriesId,
    position: entry.book.seriesPosition,
    state: switch (entry.status) {
      ReadingStatus.read => SeriesBookState.read,
      ReadingStatus.reading => SeriesBookState.reading,
      _ => SeriesBookState.inLibrary,
    },
    progress: progress,
    coverUrl: entry.book.coverUrl,
    releaseYear: entry.book.firstPublishedYear,
  );

  final String workId;
  final String? seriesId;
  final double? position;
  final SeriesBookState state;
  final double? progress;
  final String? coverUrl;
  final int? releaseYear;
}

/// Home's Continue your series: the next released book of each series in
/// [inProgress] (already in the order to show) as of [year], at most [limit].
/// Only series with at least one book read: a series merely started (one
/// book being read, none finished) isn't "continued" yet.
List<(SeriesProgress, SeriesBook)> continueYourSeries(
  Iterable<SeriesProgress> inProgress, {
  required int year,
  int limit = 3,
}) => [
  for (final s in inProgress)
    if (s.books.any((b) => b.state == SeriesBookState.read))
      if (s.upcoming(year) case final next?) (s, next),
].take(limit).toList();
