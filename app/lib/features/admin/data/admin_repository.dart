import '../../catalog/data/catalog_remote.dart';
import '../domain/admin_models.dart';
import '../domain/chapter_catalogue.dart';

/// Chapter's catalog tools, through the admin callables. The server checks the
/// `admin` claim on every call; [reportIssue] is open to every reader.
class AdminRepository {
  const AdminRepository(this._remote);

  final CatalogRemote _remote;

  // ─── Chapter's own catalogue (`chapter*` callables) ───

  /// Adds a book (no [id]) or edits one. Returns the saved book.
  Future<ChapterBook> saveChapterBook(Map<String, Object?> fields, {String? id}) async {
    final res = await _remote.call('chapterUpsertBook', {'workId': ?id, 'fields': fields});
    return ChapterBook.fromJson(res['work'] as Map<String, dynamic>);
  }

  /// Adds an edition (no [editionId]) or edits one. Returns the book.
  Future<ChapterBook> saveEdition(
    String workId,
    Map<String, Object?> fields, {
    String? editionId,
  }) async {
    final res = await _remote.call('chapterSaveEdition', {
      'workId': workId,
      'editionId': ?editionId,
      'fields': fields,
    });
    return ChapterBook.fromJson(res['work'] as Map<String, dynamic>);
  }

  Future<ChapterBook> removeEdition(String workId, String editionId) async {
    final res = await _remote.call('chapterRemoveEdition', {
      'workId': workId,
      'editionId': editionId,
    });
    return ChapterBook.fromJson(res['work'] as Map<String, dynamic>);
  }

  Future<ChapterAuthor> saveAuthor(Map<String, Object?> fields, {String? id}) async {
    final res = await _remote.call('chapterUpsertAuthor', {'id': ?id, 'fields': fields});
    return ChapterAuthor.fromJson(res['author'] as Map<String, dynamic>);
  }

  Future<ChapterSeries> saveSeries(Map<String, Object?> fields, {String? id}) async {
    final res = await _remote.call('chapterUpsertSeries', {'id': ?id, 'fields': fields});
    return ChapterSeries.fromJson(res['series'] as Map<String, dynamic>);
  }

  /// Makes the book [id] part [number] of [wholeId].
  Future<void> linkPart(String id, {required String wholeId, required int number}) =>
      saveChapterBook({
        'partOf': {'bookId': wholeId, 'number': number},
      }, id: id);

  /// Makes a part a book of its own again.
  Future<void> unlinkPart(String id) => saveChapterBook({'partOf': null}, id: id);

  /// A book with its parts.
  Future<ChapterBook> chapterBook(String id) async {
    final res = await _remote.call('chapterGet', {'kind': 'books', 'id': id});
    return ChapterBook.fromJson(res['work'] as Map<String, dynamic>, parts: res['parts']);
  }

  Future<ChapterAuthorPage> authorPage(String id) async =>
      ChapterAuthorPage.fromJson(await _remote.call('chapterGet', {'kind': 'authors', 'id': id}));

  Future<ChapterSeriesPage> seriesPage(String id) async =>
      ChapterSeriesPage.fromJson(await _remote.call('chapterGet', {'kind': 'series', 'id': id}));

  /// Records of [kind] matching [text]; the newest when it's empty.
  Future<List<Map<String, dynamic>>> _find(ChapterKind kind, String text) async {
    final res = await _remote.call('chapterFind', {'kind': kind.name, 'text': text});
    return [
      for (final r in res['results'] as List<Object?>? ?? const [])
        if (r is Map<String, dynamic>) r,
    ];
  }

  Future<List<ChapterBook>> findBooks(String text) async => [
    for (final r in await _find(ChapterKind.books, text)) ChapterBook.fromJson(r),
  ];

  Future<List<ChapterAuthor>> findAuthors(String text) async => [
    for (final r in await _find(ChapterKind.authors, text)) ChapterAuthor.fromJson(r),
  ];

  Future<List<ChapterSeries>> findSeries(String text) async => [
    for (final r in await _find(ChapterKind.series, text)) ChapterSeries.fromJson(r),
  ];

  /// Deletes a book, or an author or series no book names. Permanent.
  Future<void> deleteChapter(ChapterKind kind, String id) =>
      _remote.call('chapterDelete', {'kind': kind.name, 'id': id});

  /// Corrects book [workId] of the Hardcover catalog. Returns the work id.
  Future<String> correctBook(AdminBookInput input, {required String workId}) async {
    final res = await _remote.call('adminUpsertWork', {
      'workId': workId,
      'fields': input.toFields(),
    });
    return (res['work'] as Map<String, dynamic>)['id'] as String;
  }

  Future<void> mergeBooks({required String keepId, required String duplicateId}) =>
      _remote.call('adminMergeWorks', {'keepId': keepId, 'duplicateId': duplicateId});

  Future<List<CatalogReport>> reports(ReportStatus status) async {
    final res = await _remote.call('adminListReports', {'status': status.name});
    return [
      for (final r in res['reports'] as List<Object?>? ?? const [])
        CatalogReport.fromJson(r! as Map<String, dynamic>),
    ];
  }

  Future<void> resolveReport(String id, ReportStatus status) =>
      _remote.call('adminResolveReport', {'id': id, 'status': status.name});

  /// Whether this admin's own app looks in Chapter's catalogue first.
  Future<bool> usesChapterCatalogue() async =>
      (await _remote.call('adminCatalogSource', {}))['source'] == 'chapter';

  Future<void> setUsesChapterCatalogue({required bool on}) =>
      _remote.call('adminCatalogSource', {'source': on ? 'chapter' : 'existing'});

  Future<AdminStats> stats() async => AdminStats.fromJson(await _remote.call('adminStats', {}));

  /// A reader says something about [workId] is wrong.
  Future<void> reportIssue(String workId, ReportKind kind, String message) =>
      _remote.call('reportCatalogIssue', {'workId': workId, 'kind': kind.name, 'message': message});
}
