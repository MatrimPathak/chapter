import 'package:meta/meta.dart';

import '../../catalog/domain/catalog_models.dart';
import '../../catalog/domain/series_titles.dart';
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
    this.part,
    this.partsRead = 0,
    this.upNext,
    this.betweenParts = false,
    this.pieces = const [],
  });

  /// The parts of a book published in parts, in order, each as far as the
  /// reader is: drawn as one segment split into them. Empty for a book in one
  /// volume. With the single volume on the shelf, it fills them in turn.
  final List<SeriesPiece> pieces;

  /// Its number in the series: whole for a main book, or as listed (4.5) for
  /// a main book between two others.
  final num position;

  /// Which part [title] and [workKey] are, when the reader has it in parts.
  final int? part;

  /// Parts finished of a book read in parts and not finished.
  final int partsRead;

  /// The part to read before the next book, as a book of its own.
  final SeriesBook? upNext;

  /// Some parts are read and none is being read.
  final bool betweenParts;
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

  /// 0-1 for a book being read, when known; of the whole book for a part.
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

  /// The books in reading order. A book 0 (a prequel) and a book between two
  /// others (a novella at 0.5 or 4.5) can be read at any time: once a book at
  /// a whole number above 0 is started, an unstarted one neither puts the
  /// reader out of order nor becomes the next book, and reading one early
  /// doesn't either. They still count towards the series' total.
  List<SeriesBook> get _inOrder {
    final order = _withoutUnreadSkippable;
    // Every other book read: what was skipped is what's left to read.
    return order.every((b) => b.state == SeriesBookState.read) ? books : order;
  }

  /// A book that can be read whenever: book 0, or one at a fraction.
  static bool _skippable(SeriesBook b) => b.position == 0 || b.position != b.position.round();

  List<SeriesBook> get _withoutUnreadSkippable {
    final numberedStarted = books.any((b) => !_skippable(b) && _isStarted(b));
    if (!numberedStarted) return books;
    return [
      for (final b in books)
        if (!(_skippable(b) && !_isStarted(b))) b,
    ];
  }

  static bool _isStarted(SeriesBook b) =>
      b.state == SeriesBookState.read || b.state == SeriesBookState.reading;

  /// The first book not yet read, if any.
  SeriesBook? get frontier => _inOrder.where((b) => b.state != SeriesBookState.read).firstOrNull;

  /// The book being read, wherever it is in the series.
  SeriesBook? get current =>
      books.where((b) => b.state == SeriesBookState.reading && !b.betweenParts).firstOrNull;

  /// The book to read next, when nothing in the series is being read.
  SeriesBook? get next => current == null ? frontier : null;

  /// How far through the series the reader is, 0-1: books read, plus the
  /// share read of the one being read, out of the books released so far.
  /// Books not out yet stay in the series but don't count.
  double get completion {
    if (books.isEmpty) return 0;
    final partial = [
      ?current,
      ...books.where((b) => b.betweenParts),
    ].fold(0.0, (sum, b) => sum + (b.progress ?? 0).clamp(0.0, 1.0));
    final out = released;
    return out == 0 ? 0 : (read + partial) / out;
  }

  /// The next part of the series after the latest book read or being read.
  /// A book the reader owns comes first: the first later book in the library,
  /// even if one before it isn't. Only when no later book is in the library,
  /// the next book from the catalog. Books not out by [year] are never
  /// offered. `null` when the series has no more. The rest of a book read in
  /// parts comes before any other.
  SeriesBook? upcoming(int year) {
    final reading = current;
    final started = reading ?? frontier;
    if (started != null && started.state == SeriesBookState.reading) {
      if (started.upNext case final part?) return part.isUnreleased(year) ? null : part;
    }
    final start = reading != null
        ? books.indexOf(reading) + 1
        : frontier == null
        ? books.length
        : books.indexOf(frontier!);
    final rest = books.skip(start).where((b) => !b.isUnreleased(year));
    final book =
        rest.where((b) => b.state == SeriesBookState.inLibrary).firstOrNull ??
        rest.where((b) => b.state == SeriesBookState.notInLibrary).firstOrNull;
    return book?.upNext ?? book;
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
    // A book that can be read whenever, read early, doesn't count as later.
    final order = _withoutUnreadSkippable;
    final first = order.where((b) => b.state != SeriesBookState.read).firstOrNull;
    if (first == null) return SeriesKind.inProgress;
    final f = order.indexOf(first);
    final later = order.skip(f + 1).any((b) => !_skippable(b) && _isStarted(b));
    return later ? SeriesKind.outOfOrder : SeriesKind.inProgress;
  }

  /// Matches the reader's books to [series]' main books, by catalog id and
  /// then by series position. A book and its parts are one: read when the
  /// single volume or every part is. A book that collects others (Find Me,
  /// holding 4.5 and 5.5) stands for each of them in its own place, and isn't
  /// a book of its own on the bar. [aliases]: the shelf's id for a book by
  /// its id in Chapter's catalogue, when the shelf has it under another.
  /// `null` when the series has no numbered books or none of them are in the
  /// library.
  static SeriesProgress? from(
    CatalogSeries series,
    Iterable<SeriesShelfBook> mine, {
    int? asOfYear,
    Map<String, String> aliases = const {},
  }) {
    final collections = {for (final e in series.entries) ...e.collectedIn};
    // A prequel numbered 0 counts when the catalog calls it a main book.
    final main = seriesTitles(series.entries, shelf: {for (final b in mine) b.workId})
        .where(
          (t) =>
              t.single.position != null &&
              t.single.position! >= 0 &&
              t.single.partOf == null &&
              !t.single.ids.any(collections.contains),
        )
        .toList();
    // In reading order; books at one number keep the catalog's order.
    final at = {for (final (i, t) in main.indexed) t: i};
    main.sort((a, b) {
      final c = a.single.position!.compareTo(b.single.position!);
      return c != 0 ? c : at[a]!.compareTo(at[b]!);
    });
    if (main.isEmpty) return null;
    final grouped = _books(main);
    // A part has its book's position, but isn't the whole of it.
    final partIds = {
      for (final b in grouped)
        for (final p in b.title.parts) ...p.ids,
    };
    final byWork = <String, SeriesShelfBook>{};
    final byPosition = <int, SeriesShelfBook>{};
    for (final b in mine) {
      _keepBest(byWork, b.workId, b);
      final p = b.position;
      if (b.seriesId == series.id &&
          p != null &&
          p == p.roundToDouble() &&
          !partIds.contains(b.workId)) {
        _keepBest(byPosition, p.round(), b);
      }
    }
    // Each collection's books in this series, in reading order.
    final collected = <String, List<num>>{};
    for (final (:position, :title, partsOnly: _) in grouped) {
      for (final c in title.single.collectedIn) {
        (collected[c] ??= []).add(position);
      }
    }
    final books = <SeriesBook>[];
    for (final (:position, title: t, :partsOnly) in grouped) {
      final e = t.single;
      // Both a copy with this exact id and one at this position may exist:
      // the further along wins. Parts listed as main books have no single
      // volume in the catalog, but the reader may have one at that number.
      // A copy of a book that collects this one counts too.
      final candidates = [
        if (!partsOnly) ?byWork[e.work.id],
        if (position is int) ?byPosition[position],
        for (final c in e.collectedIn)
          if (byWork[aliases[c] ?? c] ?? byWork[c] case final copy?)
            _throughCollection(copy, e, collected[c]!.indexOf(position), collected[c]!.length),
      ];
      final mineHere = candidates.isEmpty
          ? null
          : candidates.reduce((a, b) => b.state.index < a.state.index ? b : a);
      final name = partsOnly ? _stem(e.work.title, keepCase: true) : null;
      books.add(
        _inParts(t, position, mineHere, byWork, partsOnly: partsOnly) ??
            _withPieces(
              _bookOf(e, position, mineHere, releaseYear: t.firstPublishedYear, title: name),
              t.parts.length,
            ),
      );
    }
    if (!books.any((b) => b.state != SeriesBookState.notInLibrary)) return null;
    return SeriesProgress(seriesId: series.id, name: series.name, books: books, asOfYear: asOfYear);
  }

  /// [main], every numbered book of the series in reading order, as the
  /// books that count: main books, and novellas and extras with a number. A
  /// book at a whole number is one book; a main book wins over an extra at the
  /// same number. Main books at fractions of the same number, with no book at
  /// that number and titles alike before the colon (A Storm of Swords: Steel
  /// and Snow, 3.1, and: Blood and Gold, 3.2), are the parts of one book. Any
  /// other book at a fraction (a novella at 4.5) is a book in its own place,
  /// never taken for the next whole one.
  static List<({num position, SeriesTitle title, bool partsOnly})> _books(List<SeriesTitle> main) {
    bool whole(SeriesTitle t) => t.single.position! == t.single.position!.roundToDouble();
    final wholes = {
      for (final t in main)
        if (whole(t)) t.single.position!.round(),
    };
    final mainWholes = {
      for (final t in main)
        if (whole(t) && t.single.isPrimary) t.single.position!.round(),
    };
    final out = <({num position, SeriesTitle title, bool partsOnly})>[];
    final seen = <num>{};
    for (final t in main) {
      final at = t.single.position!;
      if (whole(t)) {
        if (!t.single.isPrimary && mainWholes.contains(at.round())) continue;
        if (seen.add(at.round())) out.add((position: at.round(), title: t, partsOnly: false));
        continue;
      }
      final n = at.floor();
      final stem = _stem(t.single.work.title);
      final siblings = wholes.contains(n) || !t.single.isPrimary
          ? [t]
          : main
                .where(
                  (o) =>
                      o.single.isPrimary &&
                      !whole(o) &&
                      o.single.position!.floor() == n &&
                      _stem(o.single.work.title) == stem,
                )
                .toList();
      if (siblings.length < 2) {
        if (seen.add(at)) out.add((position: at, title: t, partsOnly: false));
        continue;
      }
      if (!seen.add(n)) continue;
      siblings.sort((a, b) => a.single.position!.compareTo(b.single.position!));
      final parts = [
        for (final s in siblings) ...(s.parts.isEmpty ? [s.single] : s.parts),
      ];
      out.add((
        position: n,
        title: SeriesTitle(parts.first, [
          for (final (i, p) in parts.indexed)
            p.partNumber == null ? p.copyWith(partNumber: i + 1) : p,
        ]),
        partsOnly: true,
      ));
    }
    return out;
  }

  /// The reader's [copy] of a book that collects [e], as a copy of [e]: the
  /// [index]th of the [count] books it collects in this series. Read or in
  /// the library as the copy is; being read, its books fill in turn by its
  /// progress (the first, when its progress isn't known).
  static SeriesShelfBook _throughCollection(
    SeriesShelfBook copy,
    SeriesEntry e,
    int index,
    int count,
  ) {
    var state = copy.state;
    double? progress;
    final p = copy.progress;
    if (state == SeriesBookState.reading) {
      final fill = p == null ? (index == 0 ? 0.5 : 0.0) : p * count - index;
      if (fill >= 1) {
        state = SeriesBookState.read;
      } else if (fill > 0) {
        progress = p == null ? null : fill;
      } else {
        state = SeriesBookState.inLibrary;
      }
    }
    return SeriesShelfBook(
      workId: e.work.id ?? copy.workId,
      seriesId: copy.seriesId,
      position: e.position,
      state: state,
      progress: progress,
      releaseYear: copy.releaseYear,
    );
  }

  /// [title] before its colon, without a trailing "Part 2": what the parts of
  /// one book share. Lower case unless [keepCase], to compare.
  static String _stem(String title, {bool keepCase = false}) {
    final before = title.split(':').first;
    final stem = before
        .replaceFirst(RegExp(r',?\s*part\s*\d+\s*$', caseSensitive: false), '')
        .trim();
    return keepCase ? stem : stem.toLowerCase();
  }

  static SeriesBook _bookOf(
    SeriesEntry e,
    num position,
    SeriesShelfBook? mine, {
    int? releaseYear,
    String? title,
  }) => SeriesBook(
    position: position,
    part: title == null ? e.partNumber : null,
    title: title ?? e.work.title,
    workId: mine?.workId ?? e.work.id ?? '',
    state: mine?.state ?? SeriesBookState.notInLibrary,
    progress: mine?.progress,
    coverUrl: mine?.coverUrl ?? e.work.coverUrl,
    // The catalog's year, else the one the reader's own copy carries.
    releaseYear: e.work.firstPublishedYear ?? releaseYear ?? mine?.releaseYear,
    workKey: mine != null
        ? 'id:${mine.workId}'
        : e.work.id != null
        ? 'id:${e.work.id}'
        : 'ref:${e.work.ref.provider.name}:${e.work.ref.externalId}',
  );

  /// [title] as the reader has it in parts; `null` when the single volume
  /// ([single], their copy of it) says where they are.
  /// [partsOnly]: the catalog lists only the parts, as main books.
  static SeriesBook? _inParts(
    SeriesTitle title,
    num position,
    SeriesShelfBook? single,
    Map<String, SeriesShelfBook> byWork, {
    bool partsOnly = false,
  }) {
    if (title.parts.isEmpty) return null;
    if (single?.state == SeriesBookState.read) return null;
    final parts = [
      for (final p in title.parts)
        _bookOf(p, position, byWork[p.work.id], releaseYear: title.firstPublishedYear),
    ];
    final read = parts.where((p) => p.state == SeriesBookState.read).length;
    final done = read == parts.length;
    if (single?.state == SeriesBookState.reading && !done) return null;
    final reading = parts.where((p) => p.state == SeriesBookState.reading).firstOrNull;
    final started = read > 0 || reading != null;
    final owned = parts.any((p) => p.state != SeriesBookState.notInLibrary);
    // Not started: the single volume, unless only parts are in the library
    // or can be had.
    final onlyParts =
        partsOnly || !title.single.hasEditions && title.parts.any((p) => p.hasEditions);
    if (!started && (single != null || !owned && !onlyParts)) return null;

    final unread = parts.where((p) => p.state != SeriesBookState.read);
    final next = unread.where((p) => !identical(p, reading)).firstOrNull;
    final shown = reading ?? next ?? parts.first;
    return SeriesBook(
      position: position,
      part: done ? null : shown.part,
      title: done
          ? partsOnly
                ? _stem(title.single.work.title, keepCase: true)
                : title.single.work.title
          : shown.title,
      workId: shown.workId,
      workKey: shown.workKey,
      coverUrl: shown.coverUrl,
      releaseYear: shown.releaseYear,
      state: done
          ? SeriesBookState.read
          : started
          ? SeriesBookState.reading
          : owned
          ? SeriesBookState.inLibrary
          : SeriesBookState.notInLibrary,
      progress: done || !started
          ? null
          : (read + (reading?.progress ?? 0).clamp(0.0, 1.0)) / parts.length,
      partsRead: done ? 0 : read,
      upNext: next,
      betweenParts: !done && read > 0 && reading == null,
      pieces: [for (final p in parts) SeriesPiece(p.state, progress: p.progress)],
    );
  }

  /// [book] in one volume, drawn as [count] parts when it's also published in
  /// parts: read, all read; being read, filled in turn as far as it's read.
  static SeriesBook _withPieces(SeriesBook book, int count) {
    if (count < 2) return book;
    SeriesPiece piece(int i) {
      if (book.state != SeriesBookState.reading) return SeriesPiece(book.state);
      final fill = ((book.progress ?? 0) * count - i).clamp(0.0, 1.0);
      return fill >= 1
          ? const SeriesPiece(SeriesBookState.read)
          : fill > 0
          ? SeriesPiece(SeriesBookState.reading, progress: fill)
          : const SeriesPiece(SeriesBookState.inLibrary);
    }

    return SeriesBook(
      position: book.position,
      part: book.part,
      title: book.title,
      workId: book.workId,
      state: book.state,
      progress: book.progress,
      coverUrl: book.coverUrl,
      workKey: book.workKey,
      releaseYear: book.releaseYear,
      partsRead: book.partsRead,
      upNext: book.upNext,
      betweenParts: book.betweenParts,
      pieces: [for (var i = 0; i < count; i++) piece(i)],
    );
  }

  static void _keepBest<K>(Map<K, SeriesShelfBook> map, K key, SeriesShelfBook b) {
    final had = map[key];
    if (had == null || b.state.index < had.state.index) map[key] = b;
  }
}

/// One part of a book published in parts, as far as the reader is.
@immutable
class SeriesPiece {
  const SeriesPiece(this.state, {this.progress});

  final SeriesBookState state;

  /// 0-1 of this part, when it's being read.
  final double? progress;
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
/// Only series with at least one book, or part of one, read: a series merely
/// started (one book being read, none finished) isn't "continued" yet.
List<(SeriesProgress, SeriesBook)> continueYourSeries(
  Iterable<SeriesProgress> inProgress, {
  required int year,
  int limit = 3,
}) => [
  for (final s in inProgress)
    if (s.books.any((b) => b.state == SeriesBookState.read || b.partsRead > 0))
      if (s.upcoming(year) case final next?) (s, next),
].take(limit).toList();
