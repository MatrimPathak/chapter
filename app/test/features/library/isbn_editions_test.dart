import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/domain/isbn_editions.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_sheets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_catalog.dart';

void main() {
  const paperback = CatalogEdition(
    id: 'p',
    workId: 'w',
    format: 'paperback',
    isbn13: '9780349440842',
  );
  const byIsbn10 = CatalogEdition(id: 't', workId: 'w', format: 'hardcover', isbn10: '0349440840');
  const kindle = CatalogEdition(id: 'k', workId: 'w', format: 'kindle');
  const bare = CatalogEdition(id: 'b', workId: 'w', format: 'hardcover');

  test('an edition can be added with an ISBN, or digital without one', () {
    expect(isAddable(paperback), isTrue);
    expect(isAddable(byIsbn10), isTrue);
    expect(isAddable(kindle), isTrue);
    expect(isAddable(bare), isFalse);
    expect(isAddable(bare.copyWith(format: 'audible')), isTrue);
  });

  test('ISBN-10s are matched as their ISBN-13', () {
    expect(isbnOf(byIsbn10), '9780349440842');
    expect(editionWithIsbn([kindle, byIsbn10], '9780349440842'), byIsbn10);
    expect(editionWithIsbn([paperback, kindle], '9780000000002'), isNull);
  });

  test('an ISBN the catalog lacks becomes the reader own edition of the work', () {
    final listed = editionForIsbn(theDeal, '9780349440842');
    expect(listed.id, 'e1');
    final own = editionForIsbn(theDeal, '9780000000002');
    expect(own.id, 'isbn-9780000000002');
    expect(own.workId, theDeal.id);
    expect(own.isbn13, '9780000000002');
    expect(own.pageCount, theDeal.pageCount);
  });

  test('the reader record wins over the catalog, which fills the gaps', () {
    const mine = UserEdition(
      editionId: 'p',
      workId: 'w',
      format: 'paperback',
      pageCount: 300,
      pageCountOverride: 280,
    );
    final shown = editionFromUser(
      mine,
      catalog: paperback.copyWith(publishedDate: '2015-02-17', publisher: 'Piatkus'),
    );
    expect(shown.pageCount, 280);
    expect(shown.isbn13, '9780349440842');
    expect(shown.publisher, 'Piatkus');
    expect(shown.publishedDate, '2015-02-17');
  });

  test("Chapter's details win over the saved copy, but not over a correction", () {
    const mine = UserEdition(
      editionId: 'isbn-9780349440842',
      workId: 'w',
      format: 'paperback',
      isbn13: '9780349440842',
      publisher: 'Old',
      coverUrl: 'old',
      pageCount: 300,
    );
    final work = theDeal.copyWith(
      coverUrl: 'book',
      editions: [paperback.copyWith(publisher: 'New', coverUrl: 'new', pageCount: 320)],
    );
    final shown = editionFromChapter(mine, work);
    expect(
      (shown.id, shown.publisher, shown.coverUrl, shown.pageCount),
      (mine.editionId, 'New', 'new', 320),
    );
    // A copy Chapter doesn't have keeps its own facts, with the book's cover.
    final other = editionFromChapter(mine, work.copyWith(editions: const []));
    expect((other.publisher, other.coverUrl, other.pageCount), ('Old', 'book', 300));
    const corrected = UserEdition(
      editionId: 'p',
      workId: 'w',
      format: 'paperback',
      pageCountOverride: 280,
    );
    expect(editionFromChapter(corrected, work).pageCount, 280);
  });

  test("a copy Chapter doesn't list is in the language shown, not the original one", () {
    const text = EditionText(title: 'The Girl');
    final work = theDeal.copyWith(
      chapterId: 'c',
      language: 'sv',
      originalTitle: 'Flickan',
      editions: [
        paperback.copyWith(language: 'sv'),
        kindle.copyWith(language: 'en', text: text),
      ],
    );
    const mine = UserEdition(editionId: 'old', workId: 'w', format: 'paperback');
    for (final e in [editionFromChapter(mine, work), editionForIsbn(work, '9780306406157')]) {
      expect((e.language, e.text), ('en', text));
    }
  });

  test("Change edition offers Chapter's editions and the reader's own copies", () {
    UserEdition saved(String id, {String? isbn, bool owned = false}) =>
        UserEdition(editionId: id, workId: 'w', format: 'kindle', isbn13: isbn, owned: owned);
    final work = theDeal.copyWith(
      chapterId: 'c',
      editions: [
        paperback,
        kindle.copyWith(language: 'fra'),
      ],
    );
    List<String> ids(List<UserEdition> mine, {String? active}) => [
      for (final e in editionChoices(work, mine, activeEditionId: active)) e.editionId,
    ];
    // One tried once and not owned is left out; the one being read leads.
    expect(ids([saved('tried'), saved('own', owned: true), saved('now')], active: 'now'), [
      'now',
      'own',
      'p',
      'k',
    ]);
    // Chapter's paperback under the reader's own id is listed once.
    const isbn = '9780349440842';
    expect(ids([saved('isbn-$isbn', isbn: isbn)], active: 'isbn-$isbn'), ['isbn-$isbn', 'k']);
    expect(ids([saved('isbn-$isbn', isbn: isbn, owned: true)], active: 'k'), ['k', 'p']);
  });

  test('a hand-added book is rebuilt from the library', () {
    expect(manualWorkId('9780000000002'), 'manual-9780000000002');
    expect(isManualWork('manual-9780000000002'), isTrue);
    expect(isManualWork(theDeal.id), isFalse);
    final entry = LibraryEntry(
      workId: 'manual-9780000000002',
      status: ReadingStatus.reading,
      book: const BookSummary(title: 'Zine', authorNames: ['Me'], pageCount: 40),
      addedAt: DateTime.utc(2026, 11, 29),
      activeEditionId: 'isbn-9780000000002',
    );
    final work = manualWork(entry, const [
      UserEdition(
        editionId: 'isbn-9780000000002',
        workId: 'manual-9780000000002',
        format: 'paperback',
        isbn13: '9780000000002',
        pageCount: 40,
      ),
    ]);
    expect(work.title, 'Zine');
    expect(work.authors.single.name, 'Me');
    expect(work.defaultEditionId, 'isbn-9780000000002');
    expect(work.editions.single.isbn13, '9780000000002');
  });
}
