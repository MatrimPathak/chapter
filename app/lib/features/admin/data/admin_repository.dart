import '../../catalog/data/catalog_remote.dart';
import '../domain/admin_models.dart';

/// Chapter's catalog tools, through the admin callables. The server checks the
/// `admin` claim on every call; [reportIssue] is open to every reader.
class AdminRepository {
  const AdminRepository(this._remote);

  final CatalogRemote _remote;

  /// Adds a book to your own catalogue (`chapter_works`), apart from the
  /// Hardcover catalog. Returns its id. Readers don't see it yet.
  Future<String> addBook(AdminBookInput input) async {
    final res = await _remote.call('chapterUpsertBook', {'fields': input.toChapterFields()});
    return (res['work'] as Map<String, dynamic>)['id'] as String;
  }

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

  Future<AdminStats> stats() async => AdminStats.fromJson(await _remote.call('adminStats', {}));

  /// A reader says something about [workId] is wrong.
  Future<void> reportIssue(String workId, ReportKind kind, String message) =>
      _remote.call('reportCatalogIssue', {'workId': workId, 'kind': kind.name, 'message': message});
}
