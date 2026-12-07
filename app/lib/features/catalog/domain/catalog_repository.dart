import '../../../core/error/result.dart';
import 'catalog_covers.dart';
import 'catalog_models.dart';

/// Book discovery boundary (docs/04 §1). Network-first with an on-device
/// cache so previously viewed books and searches work offline (docs/05 §2.5).
abstract interface class CatalogRepository {
  Future<Result<SearchPage>> search(String query, {SearchField field, int page});

  Future<Result<SearchPage>> trending();

  /// Books readers liked alongside [workId], and its tropes and genres.
  Future<Result<SimilarBooks>> similar(String workId);

  /// Exact lookup; [isbn] may be ISBN-10 or ISBN-13.
  Future<Result<WorkLookup>> lookupIsbn(String isbn);

  /// [forDisplay]: an admin using Chapter's catalogue gets its details for
  /// this book. Leave it off when the existing record itself is needed.
  Future<Result<CatalogWork>> getWork(WorkTarget target, {bool forDisplay});

  Future<Result<CatalogAuthor>> getAuthor({String? authorId, ProviderRef? ref});

  Future<Result<CatalogSeries>> getSeries(String seriesId);

  /// Every cover the catalog has for [workId], for choosing one.
  Future<Result<CoverList>> getCovers(String workId);

  /// Chapter's details for the [books] on the reader's shelves (work id →
  /// edition id) that it has, by work id; empty unless they're an admin who
  /// uses that catalogue.
  Future<Result<Map<String, ShelfDetails>>> shelfDetails(Map<String, String?> books);

  /// Drops saved lists (series, authors, trending, similar), so the next ones
  /// show the catalogue now in use.
  Future<void> forgetLists();

  /// Most recent first, at most [limit].
  Stream<List<String>> watchRecentSearches({int limit});

  Future<void> addRecentSearch(String query);

  Future<void> clearRecentSearches();
}
