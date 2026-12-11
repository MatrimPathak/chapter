import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/series_progress/domain/series_progress.dart';
import 'package:flutter_test/flutter_test.dart';

SeriesEntry book(int n, {double? position, bool primary = true}) => SeriesEntry(
  work: WorkSummary(
    id: 'w$n',
    ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: '$n'),
    title: 'Book $n',
  ),
  position: position ?? n.toDouble(),
  isPrimary: primary,
);

CatalogSeries series(int count, {List<SeriesEntry> extra = const []}) => CatalogSeries(
  id: 's',
  name: 'Saga',
  entries: [for (var n = 1; n <= count; n++) book(n), ...extra],
  primaryCount: count,
);

SeriesShelfBook mine(String workId, SeriesBookState state, {double? position, double? progress}) =>
    SeriesShelfBook(
      workId: workId,
      seriesId: 's',
      position: position,
      state: state,
      progress: progress,
    );

const read = SeriesBookState.read;
const reading = SeriesBookState.reading;
const owned = SeriesBookState.inLibrary;

void main() {
  test('read in order with the next one being read', () {
    final p = SeriesProgress.from(series(6), [
      mine('w1', read),
      mine('w2', read),
      mine('w3', reading, progress: 0.4),
      mine('w5', owned),
    ])!;
    expect(p.kind, SeriesKind.inProgress);
    expect((p.total, p.read, p.inLibrary), (6, 2, 2));
    expect(p.current?.position, 3);
    expect(p.current?.progress, 0.4);
    expect(p.next, isNull);
    expect(p.books[5].state, SeriesBookState.notInLibrary);
  });

  test('a book 0 counts only when it is a main book', () {
    SeriesProgress of({required bool primary}) => SeriesProgress.from(
      CatalogSeries(
        id: 's',
        name: 'Saga',
        entries: [
          book(0, primary: primary),
          book(1),
          book(2),
        ],
      ),
      [mine('w0', read), mine('w1', read)],
    )!;
    expect((of(primary: true).total, of(primary: true).read), (3, 2));
    expect((of(primary: false).total, of(primary: false).read), (2, 1));
  });

  test('a book 0 left unread can be read any time: no out of order', () {
    CatalogSeries saga() => CatalogSeries(
      id: 's',
      name: 'Throne of Glass',
      entries: [book(0), book(1), book(2), book(3)],
    );
    // Reading book 1 with book 0 unread is in order; the total keeps book 0.
    final p = SeriesProgress.from(saga(), [mine('w0', owned), mine('w1', reading)])!;
    expect(p.kind, SeriesKind.inProgress);
    expect(p.total, 4);
    expect(p.current?.position, 1);

    // Book 1 read: next is book 2, not the prequel.
    final q = SeriesProgress.from(saga(), [mine('w0', owned), mine('w1', read)])!;
    expect(q.kind, SeriesKind.inProgress);
    expect(q.next?.position, 2);

    // Every numbered book read: the prequel is what's left.
    final r = SeriesProgress.from(saga(), [mine('w1', read), mine('w2', read), mine('w3', read)])!;
    expect(r.kind, SeriesKind.inProgress);
    expect(r.next?.position, 0);

    // Skipping a numbered book is still out of order.
    final o = SeriesProgress.from(saga(), [mine('w2', reading)])!;
    expect(o.kind, SeriesKind.outOfOrder);
  });

  test('just starting book 1 counts', () {
    final p = SeriesProgress.from(series(3), [mine('w1', reading)])!;
    expect(p.kind, SeriesKind.inProgress);
    expect(p.current?.position, 1);
  });

  test('with nothing being read, the next book is highlighted', () {
    final p = SeriesProgress.from(series(4), [mine('w1', read), mine('w2', read)])!;
    expect(p.kind, SeriesKind.inProgress);
    expect(p.current, isNull);
    expect((p.next?.position, p.next?.title), (3, 'Book 3'));
  });

  test('a later book read before an earlier one is left out', () {
    final p = SeriesProgress.from(series(4), [mine('w1', read), mine('w3', read)])!;
    expect(p.kind, SeriesKind.outOfOrder);
    final skipped = SeriesProgress.from(series(4), [mine('w2', reading)])!;
    expect(skipped.kind, SeriesKind.outOfOrder, reason: 'book 1 not started');
  });

  test('every book read is completed', () {
    final p = SeriesProgress.from(series(2), [mine('w1', read), mine('w2', read)])!;
    expect(p.kind, SeriesKind.completed);
  });

  test('books in the library but none started is not started', () {
    final p = SeriesProgress.from(series(5), [mine('w4', owned)])!;
    expect(p.kind, SeriesKind.notStarted);
  });

  test('a series with none of its books in the library is ignored', () {
    expect(SeriesProgress.from(series(3), [mine('other', read)]), isNull);
  });

  test('only main numbered books get a segment', () {
    final p = SeriesProgress.from(series(3, extra: [book(9, position: 1.5, primary: false)]), [
      mine('w1', read),
    ])!;
    expect(p.books.map((b) => b.position), [1, 2, 3]);
  });

  test('a copy under another id matches by its series position', () {
    final p = SeriesProgress.from(series(3), [mine('my-edition', read, position: 1)])!;
    expect(p.books.first.state, read);
    expect(p.books.first.workId, 'my-edition');
  });

  test('two copies of one book: the further one wins', () {
    final p = SeriesProgress.from(series(2), [mine('dupe', owned, position: 1), mine('w1', read)])!;
    expect(p.books.first.state, read);
  });

  test('a book being read out of order is still the one being read', () {
    final p = SeriesProgress.from(series(3), [mine('w1', owned), mine('w2', reading)])!;
    expect(p.kind, SeriesKind.outOfOrder);
    expect(p.current?.position, 2);
    expect(p.next, isNull);
  });

  test('an exact copy and a copy at the same position: the further one wins', () {
    final p = SeriesProgress.from(series(1), [
      mine('w1', owned),
      mine('other-copy', read, position: 1),
    ])!;
    expect(p.books.first.state, read);
    expect(p.kind, SeriesKind.completed);
  });

  test('library statuses map to series states', () {
    LibraryEntry entry(ReadingStatus status) => LibraryEntry(
      workId: 'w',
      status: status,
      addedAt: DateTime.utc(2026),
      book: const BookSummary(title: 't', seriesId: 's', seriesPosition: 2),
    );
    expect(SeriesShelfBook.of(entry(ReadingStatus.read)).state, read);
    expect(SeriesShelfBook.of(entry(ReadingStatus.reading)).state, reading);
    expect(SeriesShelfBook.of(entry(ReadingStatus.wantToRead)).state, owned);
    expect(SeriesShelfBook.of(entry(ReadingStatus.dnf)).state, owned);
    expect(SeriesShelfBook.of(entry(ReadingStatus.read)).position, 2);
  });

  group('a book also published in parts', () {
    SeriesEntry part(int n, {String? id, bool hasEditions = true}) => SeriesEntry(
      work: WorkSummary(
        id: id ?? 'p$n',
        ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: 'p$n'),
        title: 'Part $n',
      ),
      position: 3,
      positionLabel: '3, Part $n',
      chapterId: 'cp$n',
      partOf: 'c3',
      partNumber: n,
      hasEditions: hasEditions,
    );
    CatalogSeries saga({bool single = true}) => CatalogSeries(
      id: 's',
      name: 'Saga',
      entries: [
        book(1),
        book(2),
        book(3).copyWith(chapterId: 'c3', hasEditions: single),
        part(1),
        part(2),
        book(25, position: 3.5, primary: false),
        book(4),
        book(5),
      ],
      primaryCount: 5,
    );
    SeriesProgress of(List<SeriesShelfBook> shelf, {bool single = true}) =>
        SeriesProgress.from(saga(single: single), [mine('w1', read), mine('w2', read), ...shelf])!;

    test('counts once, whichever way it is on the shelf', () {
      for (final shelf in [
        <SeriesShelfBook>[],
        [mine('w3', owned, position: 3)],
        [mine('p1', owned, position: 3), mine('p2', owned, position: 3)],
        [mine('w3', owned, position: 3), mine('p1', owned, position: 3)],
      ]) {
        expect(of(shelf).total, 5);
        expect(of(shelf).inLibrary, shelf.isEmpty ? 0 : 1);
      }
    });

    test('is read when the single volume or every part is', () {
      expect(of([mine('w3', read, position: 3)]).read, 3);
      final parts = of([mine('p1', read, position: 3), mine('p2', read, position: 3)]);
      expect(parts.read, 3);
      expect(parts.upcoming(2026)?.title, 'Book 4');
      // Owning the other version too, or reading it again, changes nothing.
      for (final state in [owned, reading]) {
        final both = of([
          mine('w3', state, position: 3),
          mine('p1', read, position: 3),
          mine('p2', read, position: 3),
        ]);
        expect(both.read, 3);
      }
    });

    test('with only part 1 read, part 2 is next, not book 4', () {
      final p = of([mine('p1', read, position: 3), mine('w4', owned, position: 4)]);
      expect(p.read, 2);
      expect(p.kind, SeriesKind.inProgress);
      expect(p.current, isNull);
      expect((p.next?.position, p.next?.part, p.next?.workKey), (3, 2, 'id:p2'));
      expect(p.upcoming(2026)?.title, 'Part 2');
      expect(p.upcoming(2026)?.state, SeriesBookState.notInLibrary);
      expect(p.completion, closeTo(2.5 / 5, 1e-9));
    });

    test('reading part 1 is half of the book, with part 2 after it', () {
      final p = of([mine('p1', reading, position: 3, progress: 0.5)]);
      expect((p.current?.part, p.current?.title), (1, 'Part 1'));
      expect(p.current?.progress, 0.25);
      expect(p.upcoming(2026)?.title, 'Part 2');
    });

    test("a part on the shelf under Chapter's id is still that part", () {
      final p = of([mine('cp1', read, position: 3)]);
      expect(p.read, 2);
      expect(p.next?.part, 2);
    });

    test('not started, it is the single volume unless only parts can be had', () {
      expect(of([]).next?.title, 'Book 3');
      final p = of([], single: false);
      expect((p.next?.title, p.next?.part), ('Part 1', 1));
      expect(p.upcoming(2026)?.state, SeriesBookState.notInLibrary);
      // Owning only part 2 still starts with part 1.
      expect(of([mine('p2', owned, position: 3)]).upcoming(2026)?.title, 'Part 1');
    });

    test('a finished part is enough to continue a series', () {
      final p = SeriesProgress.from(
        CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [
            book(3).copyWith(chapterId: 'c3'),
            part(1),
            part(2),
          ],
        ),
        [mine('p1', read, position: 3)],
      )!;
      expect(continueYourSeries([p], year: 2026).single.$2.title, 'Part 2');
    });
  });
}
