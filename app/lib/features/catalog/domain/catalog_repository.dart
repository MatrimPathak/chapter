import '../../../core/error/result.dart';
import 'catalog_covers.dart';
import 'catalog_models.dart';

/// Book discovery boundary (docs/04 §1). Network-first with an on-device
/// cache so previously viewed books and searches work offline (docs/05 §2.5).
abstract interface class CatalogRepository {
  /// Chapter's books first, then the providers' others (Search). With
  /// [chapterOnly] (imports), Chapter's books alone.
  Future<Result<SearchPage>> search(String query, {SearchField field, int page, bool chapterOnly});

  Future<Result<SearchPage>> trending();

  /// Books readers liked alongside [workId], and its tropes and genres.
  Future<Result<SimilarBooks>> similar(String workId);

  /// Exact lookup; [isbn] may be ISBN-10 or ISBN-13.
  /// Chapter's catalogue first, then the providers' (a book Chapter lacks is
  /// marked missing, read-only). With [chapterOnly] (imports), Chapter's only.
  Future<Result<WorkLookup>> lookupIsbn(String isbn, {bool chapterOnly});

  /// [forDisplay]: an admin using Chapter's catalogue gets its details for
  /// this book. Leave it off when the existing record itself is needed.
  /// A book as readers see it: Chapter's (TD-77). With [existing], the
  /// existing catalogue's own saved record, for the admin forms that
  /// correct and merge it (admins only; never saved on the device).
  Future<Result<CatalogWork>> getWork(WorkTarget target, {bool forDisplay, bool existing});

  Future<Result<CatalogAuthor>> getAuthor({String? authorId, ProviderRef? ref});

  Future<Result<CatalogSeries>> getSeries(String seriesId);

  /// Every cover the catalog has for [workId], for choosing one.
  Future<Result<CoverList>> getCovers(String workId);

  /// Chapter's details for the [books] on the reader's shelves (work id →
  /// edition id) that it has, and which it hasn't (TD-77). Books once added
  /// by hand come [byHand] with their title and authors.
  Future<Result<ShelfCatalog>> shelfDetails(
    Map<String, String?> books, {
    Map<String, ShelfHand> byHand = const {},
  });

  /// The last [shelfDetails] answer saved on the device, without asking the
  /// server, so books Chapter lacks stay hidden from the first frame.
  Future<ShelfCatalog?> savedShelf();

  /// Drops saved lists (series, authors, trending, similar), so the next ones
  /// show the catalogue now in use.
  Future<void> forgetLists();

  /// Most recent first, at most [limit].
  Stream<List<String>> watchRecentSearches({int limit});

  Future<void> addRecentSearch(String query);

  Future<void> clearRecentSearches();
}
