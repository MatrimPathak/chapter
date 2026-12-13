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

  test('a book 0 counts, main book or not', () {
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
    expect((of(primary: false).total, of(primary: false).read), (3, 2));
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

  test('numbered novellas get a segment and count; unnumbered extras do not', () {
    const unnumbered = SeriesEntry(
      work: WorkSummary(
        id: 'x',
        ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: 'x'),
        title: 'The World of the Saga',
      ),
    );
    final p = SeriesProgress.from(
      series(3, extra: [book(9, position: 1.5, primary: false), unnumbered]),
      [mine('w1', read), mine('w9', read)],
    )!;
    expect(p.books.map((b) => b.position), [1, 1.5, 2, 3]);
    expect((p.total, p.read), (4, 2));
    // A novella read out of order is not, like any book.
    expect(p.kind, SeriesKind.inProgress);
    expect(p.next?.position, 2);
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
        // Five books, and the novella at 3.5.
        expect(of(shelf).total, 6);
        expect(of(shelf).inLibrary, shelf.isEmpty ? 0 : 1);
      }
    });

    test('is read when the single volume or every part is', () {
      expect(of([mine('w3', read, position: 3)]).read, 3);
      final parts = of([mine('p1', read, position: 3), mine('p2', read, position: 3)]);
      expect(parts.read, 3);
      // The novella at 3.5 can be read whenever, so book 4 is next.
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
      expect(p.completion, closeTo(2.5 / 6, 1e-9));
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

  group('parts listed as main books, with no single volume', () {
    SeriesEntry at(String id, double position, String title, {bool primary = true}) => SeriesEntry(
      work: WorkSummary(
        id: id,
        ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: id),
        title: title,
      ),
      position: position,
      isPrimary: primary,
    );
    // How Chapter's catalogue had A Song of Ice and Fire on 2026-12-12.
    final saga = CatalogSeries(
      id: 's',
      name: 'A Song of Ice and Fire',
      entries: [
        at('w1', 1, 'A Game of Thrones'),
        at('w2', 2, 'A Clash of Kings'),
        at('p31', 3.1, 'A Storm of Swords: Steel and Snow'),
        at('p32', 3.2, 'A Storm of Swords: Blood and Gold'),
        at('w4', 4, 'A Feast for Crows'),
        at('p51', 5.1, 'A Dance with Dragons, Part 1: Dreams and Dust'),
        at('p52', 5.2, 'A Dance With Dragons: Part 2 After The Feast'),
      ],
    );
    SeriesProgress of(List<SeriesShelfBook> shelf) => SeriesProgress.from(saga, shelf)!;

    test('count once each: five books', () {
      final p = of([mine('w1', owned)]);
      expect(p.total, 5);
      expect(p.books.map((b) => b.position), [1, 2, 3, 4, 5]);
    });

    test('every volume on the shelf is every book in the library', () {
      final all = ['w1', 'w2', 'p31', 'p32', 'w4', 'p51', 'p52'];
      expect(of([for (final id in all) mine(id, owned)]).inLibrary, 5);
      // Owning only part 2 is owning the book.
      expect(of([mine('w1', owned), mine('p32', owned)]).inLibrary, 2);
    });

    test('read when every part is, under the title they share', () {
      final p = of([
        for (final id in ['w1', 'w2', 'p31', 'p32', 'w4', 'p51', 'p52']) mine(id, read),
      ]);
      expect((p.read, p.kind), (5, SeriesKind.completed));
      expect(p.books[2].title, 'A Storm of Swords');
      expect(p.books[4].title, 'A Dance with Dragons');
    });

    test('with part 1 read, part 2 is next, numbered as a part', () {
      final p = of([mine('w1', read), mine('w2', read), mine('p31', read)]);
      expect(p.read, 2);
      expect(p.kind, SeriesKind.inProgress);
      expect((p.next?.position, p.next?.part, p.next?.workKey), (3, 2, 'id:p32'));
    });

    test('a single volume on the shelf at that number still counts', () {
      final p = of([mine('w3', read, position: 3)]);
      expect(p.books[2].state, read);
    });
  });

  group('a main book between two others', () {
    SeriesEntry at(String id, double position, String title) => SeriesEntry(
      work: WorkSummary(
        id: id,
        ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: id),
        title: title,
      ),
      position: position,
      isPrimary: true,
    );

    test('keeps its place and never hides the next book', () {
      final p = SeriesProgress.from(
        CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [at('w4', 4, 'Book Four'), at('n', 4.5, 'A Novella'), at('w5', 5, 'Book Five')],
        ),
        [mine('n', read)],
      )!;
      expect(p.books.map((b) => b.position), [4, 4.5, 5]);
      expect(p.books[1].state, read);
    });

    test('a main book wins over an extra at the same whole number', () {
      final p = SeriesProgress.from(
        CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [book(1), book(7, position: 2, primary: false), book(2)],
        ),
        [mine('w2', read)],
      )!;
      expect(p.books.map((b) => b.workId), ['w1', 'w2']);
      expect(p.books[1].state, read);
    });

    test('two unrelated ones at one number are not taken for parts', () {
      final p = SeriesProgress.from(
        CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [
            at('w3', 3, 'Book Three'),
            at('a', 3.5, 'The Hedge Knight'),
            at('b', 3.7, 'The Sworn Sword'),
            at('w4', 4, 'Book Four'),
          ],
        ),
        [mine('a', read)],
      )!;
      expect(p.books.map((b) => b.position), [3, 3.5, 3.7, 4]);
      expect((p.total, p.read), (4, 1));
    });
  });

  group('books that can be read whenever', () {
    CatalogSeries saga(List<SeriesEntry> extra) =>
        CatalogSeries(id: 's', name: 'Saga', entries: [book(1), book(2), book(3), ...extra]);

    test('an unread novella before book 1 is skipped like a book 0', () {
      final novella = book(9, position: 0.5, primary: false);
      final p = SeriesProgress.from(saga([novella]), [mine('w1', reading)])!;
      expect(p.kind, SeriesKind.inProgress);
      expect(p.total, 4);
      expect(p.current?.position, 1);
      // With nothing started, it is where the series starts.
      final fresh = SeriesProgress.from(saga([novella]), [mine('w1', owned)])!;
      expect(fresh.next?.position, 0.5);
    });

    test('skipping a novella and reading on is in order; it is left to read last', () {
      final p = SeriesProgress.from(saga([book(9, position: 1.5, primary: false)]), [
        mine('w1', read),
        mine('w2', read),
      ])!;
      expect(p.kind, SeriesKind.inProgress);
      expect(p.next?.position, 3);
      final rest = SeriesProgress.from(saga([book(9, position: 1.5, primary: false)]), [
        for (final id in ['w1', 'w2', 'w3']) mine(id, read),
      ])!;
      expect((rest.read, rest.total, rest.kind), (3, 4, SeriesKind.inProgress));
      expect(rest.next?.position, 1.5);
    });

    test('reading a novella early is not out of order', () {
      final p = SeriesProgress.from(saga([book(9, position: 2.5, primary: false)]), [
        mine('w1', read),
        mine('w9', read),
      ])!;
      expect(p.kind, SeriesKind.inProgress);
      expect(p.next?.position, 2);
    });

    test('a whole-numbered book read early still is', () {
      final p = SeriesProgress.from(saga(const []), [mine('w1', read), mine('w3', read)])!;
      expect(p.kind, SeriesKind.outOfOrder);
    });
  });

  group('a book in parts is one segment split into them', () {
    SeriesEntry part(int n) => SeriesEntry(
      work: WorkSummary(
        id: 'p$n',
        ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: 'p$n'),
        title: 'Part $n',
      ),
      position: 3,
      chapterId: 'cp$n',
      partOf: 'c3',
      partNumber: n,
    );
    final saga = CatalogSeries(
      id: 's',
      name: 'Saga',
      entries: [
        book(1),
        book(2),
        book(3).copyWith(chapterId: 'c3'),
        part(1),
        part(2),
        book(4),
      ],
    );
    List<(SeriesBookState, double?)> piecesOf(List<SeriesShelfBook> shelf) => [
      for (final p in SeriesProgress.from(saga, [mine('w1', read), ...shelf])!.books[2].pieces)
        (p.state, p.progress),
    ];
    const none = SeriesBookState.notInLibrary;

    test('each part as far as the reader is', () {
      expect(piecesOf([mine('p1', read, position: 3)]), [(read, null), (none, null)]);
      expect(piecesOf([mine('p1', read, position: 3), mine('p2', reading, progress: 0.4)]), [
        (read, null),
        (reading, 0.4),
      ]);
      // A book in one volume has none.
      expect(SeriesProgress.from(saga, [mine('w1', read)])!.books.first.pieces, isEmpty);
    });

    test('always split, even with the single volume on the shelf', () {
      expect(piecesOf([]), [(none, null), (none, null)]);
      expect(piecesOf([mine('w3', owned, position: 3)]), [(owned, null), (owned, null)]);
      expect(piecesOf([mine('w3', read, position: 3)]), [(read, null), (read, null)]);
      // Three quarters through the single volume: part 1 full, part 2 half.
      final p = piecesOf([mine('w3', reading, position: 3, progress: 0.75)]);
      expect(p.first, (read, null));
      expect(p.last.$1, reading);
      expect(p.last.$2, closeTo(0.5, 1e-9));
    });

    test('parts entered as main books are split the same way', () {
      SeriesEntry at(String id, double position, String title) => SeriesEntry(
        work: WorkSummary(
          id: id,
          ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: id),
          title: title,
        ),
        position: position,
        isPrimary: true,
      );
      final p = SeriesProgress.from(
        CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [at('a', 3.1, 'Storm: Steel'), at('b', 3.2, 'Storm: Blood')],
        ),
        [mine('a', read)],
      )!;
      expect(p.total, 1);
      expect([for (final x in p.books.single.pieces) x.state], [read, none]);
    });
  });

  group('a book that collects others (Find Me holds 4.5 and 5.5)', () {
    SeriesEntry novella(String id, double at, {List<String> collectedIn = const ['find']}) =>
        SeriesEntry(
          work: WorkSummary(
            id: id,
            ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: id),
            title: id,
          ),
          position: at,
          chapterId: id,
          collectedIn: collectedIn,
        );
    CatalogSeries shatter({double? findAt}) => CatalogSeries(
      id: 's',
      name: 'Shatter Me',
      entries: [
        for (var n = 4; n <= 6; n++) book(n),
        novella('shadow', 4.5),
        novella('reveal', 5.5),
        SeriesEntry(
          work: const WorkSummary(
            id: 'find',
            ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: 'find'),
            title: 'Find Me',
          ),
          position: findAt,
          chapterId: 'find',
        ),
      ],
    );
    SeriesBook at(SeriesProgress p, num position) =>
        p.books.firstWhere((b) => b.position == position);

    test('read: fills each of its books in its own place', () {
      final p = SeriesProgress.from(shatter(), [mine('w4', read), mine('find', read)])!;
      expect(p.books.map((b) => b.position), [4, 4.5, 5, 5.5, 6]);
      expect(at(p, 4.5).state, read);
      expect(at(p, 5.5).state, read);
      expect(at(p, 4.5).workKey, 'id:shadow');
      expect(at(p, 5).state, SeriesBookState.notInLibrary);
    });

    test('on the shelf: each of its books is in the library', () {
      final p = SeriesProgress.from(shatter(), [mine('find', owned)])!;
      expect(at(p, 4.5).state, owned);
      expect(at(p, 5.5).state, owned);
    });

    test('being read: its books fill in turn by its progress', () {
      final p = SeriesProgress.from(shatter(), [mine('find', reading, progress: 0.75)])!;
      expect(at(p, 4.5).state, read);
      expect(at(p, 5.5).state, reading);
      expect(at(p, 5.5).progress, closeTo(0.5, 1e-9));
      final early = SeriesProgress.from(shatter(), [mine('find', reading, progress: 0.2)])!;
      expect(early.books.where((b) => b.state == reading).map((b) => b.position), [4.5]);
      expect(at(early, 5.5).state, owned);
      final unknown = SeriesProgress.from(shatter(), [mine('find', reading)])!;
      expect(at(unknown, 4.5).state, reading);
      expect(at(unknown, 5.5).state, owned);
    });

    test('a copy of the book itself wins when it is further along', () {
      final p = SeriesProgress.from(shatter(), [mine('find', owned), mine('reveal', read)])!;
      expect(at(p, 4.5).state, owned);
      expect(at(p, 5.5).state, read);
    });

    test('numbered in the series itself, it is not a book of its own', () {
      final p = SeriesProgress.from(shatter(findAt: 5.7), [mine('find', read)])!;
      expect(p.books.map((b) => b.position), [4, 4.5, 5, 5.5, 6]);
      expect(p.total, 5);
    });

    test('found under the id the shelf has it by', () {
      final p = SeriesProgress.from(
        shatter(),
        [mine('hc-find', read)],
        aliases: const {'find': 'hc-find'},
      )!;
      expect(at(p, 4.5).state, read);
      expect(at(p, 5.5).state, read);
      expect(SeriesProgress.from(shatter(), [mine('hc-find', read)]), isNull);
    });
  });
}
