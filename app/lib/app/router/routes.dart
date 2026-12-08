/// Route paths (docs/02 §6). Later phases add session routes here.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const onboarding = '/onboarding';

  static const home = '/home';
  static const library = '/library';
  static const read = '/read';
  static const discover = '/discover';
  static const search = '/search';
  static const profile = '/profile';

  // Global detail routes (root navigator, docs/02 §6). Keys are
  // `id:<uuid>` or `ref:<provider>:<externalId>`.
  static const scan = '/search/scan';
  static const bookPattern = '/book/:key';
  static const authorPattern = '/author/:key';
  static const seriesPattern = '/series/:id';
  static const shelfPattern = '/shelf/:id';
  static const seriesProgressPattern = '/series-progress/:kind';

  /// Full-screen timer / summary of the live session (root navigator).
  static const session = '/session';

  static const wishlist = '/wishlist';
  static const admin = '/admin';
  static const adminReports = '/admin/reports';
  static const adminBookPattern = '/admin/book';
  static const adminMergePattern = '/admin/merge';

  // Chapter's own catalogue: lists, and the forms (`?id=` to edit).
  static const adminBooks = '/admin/books';
  static const adminAuthors = '/admin/authors';
  static const adminSeriesList = '/admin/series';
  static const adminChapterBookPattern = '/admin/books/edit';
  static const adminChapterAuthorPattern = '/admin/authors/edit';
  static const adminChapterSeriesPattern = '/admin/series/edit';

  static String _withId(String path, String? id) =>
      id == null ? path : '$path?id=${Uri.encodeComponent(id)}';

  /// Add a book to your catalogue ([id] `null`) or edit one.
  static String adminChapterBook(String? id) => _withId(adminChapterBookPattern, id);

  /// Add a part of the book [wholeId].
  static String adminChapterPart(String wholeId) =>
      '$adminChapterBookPattern?part=${Uri.encodeComponent(wholeId)}';
  static String adminChapterAuthor(String? id) => _withId(adminChapterAuthorPattern, id);
  static String adminChapterSeries(String? id) => _withId(adminChapterSeriesPattern, id);

  /// Correct book [workId] of the Hardcover catalog.
  static String adminBook({required String workId}) =>
      '$adminBookPattern?work=${Uri.encodeComponent(workId)}';

  static String adminMerge({String? keepId, String? duplicateId}) {
    final q = {'keep': ?keepId, 'duplicate': ?duplicateId};
    return q.isEmpty ? adminMergePattern : '$adminMergePattern?${Uri(queryParameters: q).query}';
  }

  static const goals = '/goals';
  static const notes = '/notes';
  static const deleteAccount = '/delete-account';
  static const exportData = '/export';
  static const about = '/about';
  static const privacy = '/about/privacy';
  static const insights = '/insights';
  static const integrations = '/integrations';
  static const importCsv = '/integrations/import';
  static const importClippings = '/integrations/clippings';

  /// [editionId] opens the book at one specific edition. [isbn] is the one
  /// the reader scanned or searched for: that edition is shown, and adding
  /// the book adds exactly that edition.
  static String book(String key, {String? editionId, String? isbn}) {
    final query = {'edition': ?editionId, 'isbn': ?isbn};
    return '/book/${Uri.encodeComponent(key)}'
        '${query.isEmpty ? '' : '?${Uri(queryParameters: query).query}'}';
  }

  static String seriesProgress(String kind) => '/series-progress/$kind';
  static String shelf(String id) => '/shelf/${Uri.encodeComponent(id)}';
  static String author(String key) => '/author/${Uri.encodeComponent(key)}';
  static String series(String id) => '/series/${Uri.encodeComponent(id)}';

  /// Routes that only make sense before the user is fully in the app.
  static const gateRoutes = {splash, signIn, onboarding};

  /// Bottom-navigation order (TD-3, changed 2026-12-04: Discover replaced
  /// Shelves, which moved into Library).
  static const tabs = [home, library, discover, read, profile];
}
