import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/series_progress/domain/series_progress.dart';
import 'package:flutter_test/flutter_test.dart';

SeriesEntry _book(String series, int n, {int? year}) => SeriesEntry(
  work: WorkSummary(
    id: '$series$n',
    ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: '$series$n'),
    title: '$series $n',
    coverUrl: 'https://covers/$series$n.jpg',
    firstPublishedYear: year,
  ),
  position: n.toDouble(),
  isPrimary: true,
);

SeriesProgress _progress(
  String id,
  int total,
  Map<int, (SeriesBookState, double?)> mine, {
  Map<int, int> years = const {},
  int? asOf,
}) => SeriesProgress.from(
  CatalogSeries(
    id: id,
    name: id,
    entries: [for (var n = 1; n <= total; n++) _book(id, n, year: years[n])],
    primaryCount: total,
  ),
  [
    for (final MapEntry(key: n, value: (state, progress)) in mine.entries)
      SeriesShelfBook(
        workId: '$id$n',
        seriesId: id,
        position: n.toDouble(),
        state: state,
        progress: progress,
      ),
  ],
  asOfYear: asOf,
)!;

const _read = SeriesBookState.read;
const _reading = SeriesBookState.reading;
const _owned = SeriesBookState.inLibrary;

void main() {
  group('release year', () {
    test("falls back to the reader's own copy when the catalog has none", () {
      final p = SeriesProgress.from(
        CatalogSeries(id: 's', name: 's', entries: [_book('s', 1), _book('s', 2)], primaryCount: 2),
        const [
          SeriesShelfBook(workId: 's1', seriesId: 's', position: 1, state: _read),
          SeriesShelfBook(
            workId: 's2',
            seriesId: 's',
            position: 2,
            state: _owned,
            releaseYear: 2027,
          ),
        ],
        asOfYear: 2026,
      )!;
      expect(p.books[1].releaseYear, 2027);
      expect(p.released, 1);
      expect(p.upcoming(2026), isNull);
    });
  });

  group('completion', () {
    test('counts read books plus the share of the one being read', () {
      final p = _progress('a', 4, {1: (_read, null), 2: (_read, null), 3: (_reading, 0.5)});
      expect(p.completion, closeTo(2.5 / 4, 1e-9));
    });

    test('no progress recorded on the book being read counts as none', () {
      final p = _progress('a', 2, {1: (_reading, null)});
      expect(p.completion, 0);
    });

    test('books not out yet stay in the series but not in the percentage', () {
      // The Love Hypothesis: book 1 read, book 2 out next year.
      final p = _progress('lh', 2, {1: (_read, null)}, years: {2: 2027}, asOf: 2026);
      expect(p.total, 2);
      expect(p.released, 1);
      expect(p.completion, 1);
      expect(p.isUnreleased(p.books[1]), isTrue);
      expect(p.kind, SeriesKind.inProgress);
      // Once it's out, it counts.
      final later = _progress('lh', 2, {1: (_read, null)}, years: {2: 2027}, asOf: 2027);
      expect(later.completion, 0.5);
    });

    test('caught up: every released book read, more to come', () {
      final waiting = _progress('lh', 2, {1: (_read, null)}, years: {2: 2027}, asOf: 2026);
      expect(waiting.caughtUp, isTrue);
      final partway = _progress('a', 3, {1: (_read, null)}, asOf: 2026);
      expect(partway.caughtUp, isFalse);
      final done = _progress('d', 1, {1: (_read, null)}, asOf: 2026);
      expect(done.caughtUp, isFalse);
    });

    test('a book already read counts even if the catalog dates it later', () {
      final p = _progress(
        'a',
        2,
        {1: (_read, null), 2: (_read, null)},
        years: {2: 2030},
        asOf: 2026,
      );
      expect(p.isUnreleased(p.books[1]), isFalse);
      expect(p.completion, 1);
    });

    test('your three examples sort highest first', () {
      // 3 of 4 read, the last being read.
      final a = _progress('a', 4, {
        1: (_read, null),
        2: (_read, null),
        3: (_read, null),
        4: (_reading, 0.6),
      });
      // 4 of 5 read.
      final b = _progress('b', 5, {
        1: (_read, null),
        2: (_read, null),
        3: (_read, null),
        4: (_read, null),
      });
      // 2 of 3 read, the last being read.
      final c = _progress('c', 3, {1: (_read, null), 2: (_read, null), 3: (_reading, 0.1)});
      final sorted = [c, a, b]..sort((x, y) => y.completion.compareTo(x.completion));
      expect([for (final s in sorted) s.seriesId], ['a', 'b', 'c']);
    });
  });

  group('upcoming', () {
    test('the book after the one being read', () {
      final p = _progress('a', 5, {1: (_read, null), 2: (_reading, 0.3)});
      expect(p.upcoming(2026)?.position, 3);
      expect(p.upcoming(2026)?.state, SeriesBookState.notInLibrary);
      expect(p.upcoming(2026)?.workKey, 'id:a3');
      expect(p.upcoming(2026)?.coverUrl, 'https://covers/a3.jpg');
    });

    test('the first unread when the latest is finished', () {
      final p = _progress('a', 5, {1: (_read, null), 2: (_read, null), 3: (_owned, null)});
      expect(p.upcoming(2026)?.position, 3);
      expect(p.upcoming(2026)?.workKey, 'id:a3');
    });

    test("a later book you own comes before the next one you don't", () {
      final p = _progress('a', 5, {1: (_read, null), 2: (_reading, 0.3), 4: (_owned, null)});
      expect(p.upcoming(2026)?.position, 4);
      expect(p.upcoming(2026)?.state, _owned);
    });

    test('with nothing being read, an owned book still comes first', () {
      final p = _progress('a', 5, {1: (_read, null), 2: (_read, null), 5: (_owned, null)});
      expect(p.upcoming(2026)?.position, 5);
    });

    test('only when no later book is yours, the next one from the catalog', () {
      final p = _progress('a', 5, {1: (_read, null), 2: (_reading, 0.3)});
      expect(p.upcoming(2026)?.position, 3);
      expect(p.upcoming(2026)?.state, SeriesBookState.notInLibrary);
    });

    test('a book not out yet is never offered, owned or not', () {
      final p = _progress(
        'a',
        5,
        {1: (_read, null), 2: (_reading, 0.3), 3: (_owned, null)},
        years: {3: 2027, 4: 2026},
      );
      expect(p.upcoming(2026)?.position, 4);
      expect(p.upcoming(2027)?.position, 3);
    });

    test('nothing when every later book is still to come', () {
      final p = _progress('a', 3, {1: (_read, null)}, years: {2: 2027, 3: 2028});
      expect(p.upcoming(2026), isNull);
    });

    test('none when the book being read is the last', () {
      final p = _progress('a', 3, {1: (_read, null), 2: (_read, null), 3: (_reading, 0.5)});
      expect(p.upcoming(2026), isNull);
    });

    test('none when the series is finished', () {
      final p = _progress('a', 2, {1: (_read, null), 2: (_read, null)});
      expect(p.upcoming(2026), isNull);
    });
  });

  test('continueYourSeries keeps order, skips series with nothing next, stops at 3', () {
    final done = _progress('done', 2, {1: (_read, null), 2: (_reading, 0.5)});
    final others = [
      for (final id in ['w', 'x', 'y', 'z']) _progress(id, 4, {1: (_read, null)}),
    ];
    final picks = continueYourSeries([done, ...others], year: 2026);
    expect([for (final (s, b) in picks) '${s.seriesId}${b.position}'], ['w2', 'x2', 'y2']);
  });

  test('continueYourSeries only continues series with a book read', () {
    final started = _progress('s', 4, {1: (_reading, 0.4)});
    final owned = _progress('o', 4, {1: (_owned, null)});
    final going = _progress('g', 4, {1: (_read, null), 2: (_reading, 0.2)});
    final picks = continueYourSeries([started, owned, going], year: 2026);
    expect([for (final (s, b) in picks) '${s.seriesId}${b.position}'], ['g3']);
  });
}
