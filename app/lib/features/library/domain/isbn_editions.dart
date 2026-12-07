import '../../catalog/domain/catalog_models.dart';
import '../../scanner/domain/isbn.dart';
import 'library_models.dart';

/// The ISBN decides which edition a reader has. These helpers keep that rule
/// in one place: what can be added, how an ISBN is matched, and the ids of
/// editions and books Hardcover doesn't know.

/// Formats sold without an ISBN (Kindle, Audible and the like).
const digitalFormats = {'ebook', 'kindle', 'epub', 'audiobook', 'audible'};

bool isDigitalFormat(String format) => digitalFormats.contains(format);

/// The edition's ISBN-13, from its ISBN-10 when that's all it has.
String? isbnOf(CatalogEdition e) =>
    e.isbn13 ?? (e.isbn10 == null ? null : Isbn.normalize(e.isbn10!));

/// Editions a reader can add: any with an ISBN, and digital ones without.
bool isAddable(CatalogEdition e) => isbnOf(e) != null || isDigitalFormat(e.format);

CatalogEdition? editionWithIsbn(Iterable<CatalogEdition> editions, String isbn13) =>
    editions.where((e) => isbnOf(e) == isbn13).firstOrNull;

/// An edition the reader added by ISBN that the catalog doesn't list.
String isbnEditionId(String isbn13) => 'isbn-$isbn13';

/// A book the reader added by hand because no catalog knows its ISBN.
String manualWorkId(String isbn13) => 'manual-$isbn13';

bool isManualWork(String workId) => workId.startsWith('manual-');

/// The edition of [work] with [isbn13], or the reader's own record of one
/// the catalog doesn't list.
CatalogEdition editionForIsbn(CatalogWork work, String isbn13) =>
    editionWithIsbn(work.editions, isbn13) ??
    _inShownLanguage(
      CatalogEdition(
        id: isbnEditionId(isbn13),
        workId: work.id,
        isbn13: isbn13,
        pageCount: work.pageCount,
      ),
      work,
    );

/// A copy the catalogue doesn't list, of a book with a translation: taken to
/// be in the language the book is shown in, not the original one.
CatalogEdition _inShownLanguage(CatalogEdition e, CatalogWork work) {
  final shown = work.originalTitle == null ? null : work.defaultEdition;
  return shown == null
      ? e
      : e.copyWith(language: shown.language, text: shown.text, translators: shown.translators);
}

/// The reader's copy as the book page shows it: their record wins, and the
/// catalog fills in what it doesn't keep (published date, language).
CatalogEdition editionFromUser(UserEdition u, {CatalogEdition? catalog}) =>
    (catalog ?? CatalogEdition(id: u.editionId, workId: u.workId)).copyWith(
      format: u.format,
      isbn13: u.isbn13 ?? catalog?.isbn13,
      publisher: u.publisher ?? catalog?.publisher,
      coverUrl: u.coverUrl ?? catalog?.coverUrl,
      pageCount: u.effectivePageCount ?? catalog?.pageCount,
      audioDurationSec: u.effectiveAudioDuration ?? catalog?.audioDurationSec,
    );

/// The reader's copy as Chapter's catalogue describes it: the catalogue wins,
/// except for a length the reader corrected, and their record fills the gaps.
CatalogEdition editionFromChapter(UserEdition u, CatalogWork work) {
  final isbn = u.isbn13;
  final catalog =
      work.editions.where((e) => e.id == u.editionId).firstOrNull ??
      (isbn == null ? null : editionWithIsbn(work.editions, isbn));
  final own = editionFromUser(u, catalog: catalog);
  final mine = catalog == null ? _inShownLanguage(own, work) : own;
  return mine.copyWith(
    id: u.editionId,
    format: catalog?.format ?? mine.format,
    isbn13: catalog?.isbn13 ?? mine.isbn13,
    publisher: catalog?.publisher ?? mine.publisher,
    coverUrl: catalog?.coverUrl ?? work.coverUrl ?? mine.coverUrl,
    pageCount: u.pageCountOverride ?? catalog?.pageCount ?? mine.pageCount,
    audioDurationSec: u.audioDurationOverride ?? catalog?.audioDurationSec ?? mine.audioDurationSec,
  );
}

/// The book page for a book added by hand, built from the library.
CatalogWork manualWork(LibraryEntry entry, List<UserEdition> editions) => CatalogWork(
  id: entry.workId,
  title: entry.book.title,
  subtitle: entry.book.subtitle,
  authors: [for (final name in entry.book.authorNames) CatalogAuthorRef(name: name)],
  firstPublishedDate: entry.book.firstPublishedYear?.toString(),
  coverUrl: entry.book.coverUrl,
  pageCount: entry.book.pageCount,
  defaultEditionId: entry.activeEditionId,
  editions: [for (final e in editions) editionFromUser(e)],
  refreshedAt: entry.addedAt.toIso8601String(),
);
