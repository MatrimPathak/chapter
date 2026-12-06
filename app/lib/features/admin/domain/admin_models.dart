import 'package:meta/meta.dart';

/// What a reader can say is wrong with a book (functions/src/admin/service.ts).
enum ReportKind {
  wrongDetails,
  wrongSeries,
  wrongCover,
  duplicate,
  other;

  static ReportKind parse(Object? v) => values.firstWhere((k) => k.name == v, orElse: () => other);
}

enum ReportStatus {
  open,
  resolved,
  dismissed;

  static ReportStatus parse(Object? v) => values.firstWhere((k) => k.name == v, orElse: () => open);
}

@immutable
class CatalogReport {
  const CatalogReport({
    required this.id,
    required this.workId,
    required this.workTitle,
    required this.kind,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  factory CatalogReport.fromJson(Map<String, dynamic> j) => CatalogReport(
    id: j['id'] as String,
    workId: j['workId'] as String,
    workTitle: j['workTitle'] as String? ?? '',
    kind: ReportKind.parse(j['kind']),
    message: j['message'] as String? ?? '',
    status: ReportStatus.parse(j['status']),
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime(1970),
  );

  final String id;
  final String workId;
  final String workTitle;
  final ReportKind kind;
  final String message;
  final ReportStatus status;
  final DateTime createdAt;
}

@immutable
class AdminStats {
  const AdminStats({
    required this.users,
    required this.catalogWorks,
    required this.addedByAdmin,
    required this.chapterBooks,
    required this.openReports,
    required this.isbnLookups,
    required this.searches,
    required this.providerFailures,
  });

  factory AdminStats.fromJson(Map<String, dynamic> j) {
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    return AdminStats(
      users: n('users'),
      catalogWorks: n('catalogWorks'),
      addedByAdmin: n('addedByAdmin'),
      chapterBooks: n('chapterBooks'),
      openReports: n('openReports'),
      isbnLookups: n('isbnLookups'),
      searches: n('searches'),
      providerFailures: n('providerFailures'),
    );
  }

  final int users;
  final int catalogWorks;
  final int addedByAdmin;

  /// Books in your own catalogue (`chapter_works`), apart from Hardcover's.
  final int chapterBooks;
  final int openReports;

  /// Last 7 days.
  final int isbnLookups;
  final int searches;
  final int providerFailures;
}

/// What an admin entered for a book. `null` fields are left as they are;
/// [clear] lists fields to empty.
@immutable
class AdminBookInput {
  const AdminBookInput({
    this.title,
    this.subtitle,
    this.authors,
    this.description,
    this.firstPublishedDate,
    this.language,
    this.genres,
    this.seriesName,
    this.seriesPosition,
    this.coverUrl,
    this.pageCount,
    this.isbn,
    this.publisher,
    this.format,
    this.clear = const {},
  });

  final String? title;
  final String? subtitle;
  final List<String>? authors;
  final String? description;
  final String? firstPublishedDate;
  final String? language;
  final List<String>? genres;
  final String? seriesName;
  final double? seriesPosition;
  final String? coverUrl;
  final int? pageCount;
  final String? isbn;
  final String? publisher;
  final String? format;

  /// Field names (as sent) to set to null, e.g. `series`, `subtitle`.
  final Set<String> clear;

  /// The callable's `fields` object.
  Map<String, Object?> toFields() => {
    'title': ?title,
    'subtitle': ?subtitle,
    'authors': ?authors,
    'description': ?description,
    'firstPublishedDate': ?firstPublishedDate,
    'language': ?language,
    'genres': ?genres,
    if (seriesName != null) 'series': {'name': seriesName, 'position': seriesPosition},
    'coverUrl': ?coverUrl,
    'pageCount': ?pageCount,
    'isbn': ?isbn,
    'publisher': ?publisher,
    'format': ?format,
    for (final f in clear) f: null,
  };

  /// The `fields` of `chapterUpsertBook`, for a new book in your own
  /// catalogue: its series as a list and its first edition as `edition`.
  Map<String, Object?> toChapterFields() => {
    'title': ?title,
    'subtitle': ?subtitle,
    'authors': ?authors,
    'description': ?description,
    'firstPublishedDate': ?firstPublishedDate,
    'language': ?language,
    'genres': ?genres,
    if (seriesName != null)
      'series': [
        {'name': seriesName, 'position': seriesPosition},
      ],
    'coverUrl': ?coverUrl,
    'pageCount': ?pageCount,
    if (isbn != null || publisher != null)
      'edition': {'isbn': ?isbn, 'publisher': ?publisher, 'format': format ?? 'paperback'},
  };
}
