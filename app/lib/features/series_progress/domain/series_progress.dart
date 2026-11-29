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
  });

  final int position;
  final String title;
  final String workId;
  final SeriesBookState state;

  /// 0-1 for a book being read, when known.
  final double? progress;
}

@immutable
class SeriesProgress {
  const SeriesProgress({required this.seriesId, required this.name, required this.books});

  final String seriesId;
  final String name;

  /// The main numbered books, in reading order.
  final List<SeriesBook> books;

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
  static SeriesProgress? from(CatalogSeries series, Iterable<SeriesShelfBook> mine) {
    final main = series.entries
        .where((e) => e.isPrimary && e.position != null && e.position! >= 1)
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
        ),
      );
    }
    if (!books.any((b) => b.state != SeriesBookState.notInLibrary)) return null;
    return SeriesProgress(seriesId: series.id, name: series.name, books: books);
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
  );

  final String workId;
  final String? seriesId;
  final double? position;
  final SeriesBookState state;
  final double? progress;
}
