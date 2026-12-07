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
}
