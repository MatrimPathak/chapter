import 'package:meta/meta.dart';

/// Chapter's own catalogue as the `chapter*` callables send it
/// (functions/src/chapterCatalog, admin-web/src/types.ts). Only the fields
/// the app's admin screens read are kept. Descriptions and bios are read as
/// plain text; the website keeps their formatting.

String? _s(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
int? _i(Object? v) => (v as num?)?.toInt();
double? _d(Object? v) => (v as num?)?.toDouble();
List<String> _strings(Object? v) => [
  for (final x in v as List<Object?>? ?? const [])
    if (x is String) x,
];
List<Map<String, dynamic>> _maps(Object? v) => [
  for (final x in v as List<Object?>? ?? const [])
    if (x is Map<String, dynamic>) x,
];

enum ContributorRole { narrator, illustrator, translator }

@immutable
class Contributor {
  const Contributor(this.name, this.role);

  final String name;
  final ContributorRole role;

  Map<String, Object?> toJson() => {'name': name, 'role': role.name};
}

/// Formats an edition can have, with the website's labels.
const chapterFormats = [
  'paperback',
  'hardcover',
  'massMarket',
  'ebook',
  'kindle',
  'epub',
  'audiobook',
  'audible',
  'other',
];

@immutable
class ChapterEdition {
  const ChapterEdition({
    required this.id,
    this.format = 'paperback',
    this.isbn,
    this.asin,
    this.publisher,
    this.publishedDate,
    this.pageCount,
    this.language,
    this.coverUrl,
    this.audioDurationSec,
    this.title,
    this.subtitle,
    this.description,
    this.contributors = const [],
  });

  factory ChapterEdition.fromJson(Map<String, dynamic> j) => ChapterEdition(
    id: j['id'] as String,
    format: j['format'] as String? ?? 'paperback',
    isbn: _s(j['isbn13']) ?? _s(j['isbn10']),
    asin: _s(j['asin']),
    publisher: _s(j['publisher']),
    publishedDate: _s(j['publishedDate']),
    pageCount: _i(j['pageCount']),
    language: _s(j['language']),
    coverUrl: _s(j['coverUrl']),
    audioDurationSec: _i(j['audioDurationSec']),
    title: _s(j['title']),
    subtitle: _s(j['subtitle']),
    description: _s(j['description']),
    contributors: [
      for (final c in _maps(j['contributors']))
        if (ContributorRole.values.where((r) => r.name == c['role']).firstOrNull case final role?)
          Contributor(c['name'] as String? ?? '', role),
    ],
  );

  final String id;
  final String format;
  final String? isbn;

  /// Amazon's id, on Audible and Kindle editions.
  final String? asin;
  final String? publisher;
  final String? publishedDate;
  final int? pageCount;
  final String? language;
  final String? coverUrl;
  final int? audioDurationSec;

  /// This edition's own; `null` = the book's, except on a translation.
  final String? title;
  final String? subtitle;
  final String? description;
  final List<Contributor> contributors;

  List<String> people(ContributorRole role) => [
    for (final c in contributors)
      if (c.role == role) c.name,
  ];
}

@immutable
class ChapterSeriesLink {
  const ChapterSeriesLink({
    required this.name,
    this.seriesId,
    this.position,
    this.positionLabel,
    this.isPrimary = true,
  });

  factory ChapterSeriesLink.fromJson(Map<String, dynamic> j) => ChapterSeriesLink(
    seriesId: _s(j['seriesId']),
    name: j['name'] as String? ?? '',
    position: _d(j['position']),
    positionLabel: _s(j['positionLabel']),
    isPrimary: j['isPrimary'] as bool? ?? true,
  );

  final String? seriesId;
  final String name;
  final double? position;
  final String? positionLabel;
  final bool isPrimary;
}

/// An author or series picked by id, with the name to show.
@immutable
class PickedRecord {
  const PickedRecord({required this.id, required this.name});

  final String id;
  final String name;

  @override
  bool operator ==(Object other) => other is PickedRecord && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// On a part: the single volume it's one of, and what it shows without a
/// cover or description of its own.
@immutable
class ChapterPartLink {
  const ChapterPartLink({
    required this.bookId,
    required this.number,
    this.title = '',
    this.coverUrl,
  });

  factory ChapterPartLink.fromJson(Map<String, dynamic> j) => ChapterPartLink(
    bookId: j['bookId'] as String,
    number: _i(j['number']) ?? 1,
    title: j['title'] as String? ?? '',
    coverUrl: _s(j['coverUrl']),
  );

  final String bookId;
  final int number;
  final String title;
  final String? coverUrl;
}

@immutable
class ChapterBook {
  const ChapterBook({
    required this.id,
    required this.title,
    this.subtitle,
    this.authors = const [],
    this.description,
    this.language,
    this.firstPublishedDate,
    this.genres = const [],
    this.tropes = const [],
    this.moods = const [],
    this.series = const [],
    this.coverUrl,
    this.editions = const [],
    this.defaultEditionId,
    this.partOf,
    this.parts = const [],
    this.contains = const [],
    this.contained = const [],
  });

  /// [parts] is the book's parts, and [contained] the books it collects,
  /// sent beside it when it's opened.
  factory ChapterBook.fromJson(Map<String, dynamic> j, {Object? parts, Object? contained}) =>
      ChapterBook(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        subtitle: _s(j['subtitle']),
        authors: [
          for (final a in _maps(j['authors']))
            if (_s(a['id']) case final id?) PickedRecord(id: id, name: a['name'] as String? ?? ''),
        ],
        description: _s(j['description']),
        language: _s(j['language']),
        firstPublishedDate: _s(j['firstPublishedDate']),
        genres: _strings(j['genres']),
        tropes: _strings(j['tropes']),
        moods: _strings(j['moods']),
        series: [for (final s in _maps(j['series'])) ChapterSeriesLink.fromJson(s)],
        coverUrl: _s(j['coverUrl']),
        editions: [for (final e in _maps(j['editions'])) ChapterEdition.fromJson(e)],
        defaultEditionId: _s(j['defaultEditionId']),
        partOf: switch (j['partOf']) {
          final Map<String, dynamic> link => ChapterPartLink.fromJson(link),
          _ => null,
        },
        parts: [for (final p in _maps(parts)) ChapterBookSummary.fromJson(p)],
        contains: _strings(j['contains']),
        contained: [for (final c in _maps(contained)) ChapterBookSummary.fromJson(c)],
      );

  final String id;
  final String title;
  final String? subtitle;

  /// Authors linked by id (the catalogue links every author).
  final List<PickedRecord> authors;
  final String? description;

  /// The original language, which [title], [subtitle] and [description] are
  /// in (Edition 1's when none was picked).
  final String? language;
  final String? firstPublishedDate;
  final List<String> genres;
  final List<String> tropes;
  final List<String> moods;
  final List<ChapterSeriesLink> series;
  final String? coverUrl;
  final List<ChapterEdition> editions;
  final String? defaultEditionId;

  /// Set when this is a part of another book.
  final ChapterPartLink? partOf;

  /// The books this one is also published as, in order; only when opened.
  final List<ChapterBookSummary> parts;

  /// The ids of the books this one collects (Find Me: Shadow Me, Reveal Me).
  final List<String> contains;

  /// Those books, in order; only when opened.
  final List<ChapterBookSummary> contained;

  /// The number a new part gets.
  int get nextPartNumber =>
      parts.fold(0, (most, p) => (p.partNumber ?? 0) > most ? p.partNumber! : most) + 1;

  String get authorLine => authors.map((a) => a.name).join(', ');

  /// The edition the app shows first.
  ChapterEdition? get shownEdition =>
      editions.where((e) => e.id == defaultEditionId).firstOrNull ?? editions.firstOrNull;

  /// The language the book was first published in: its own, else the
  /// first edition's.
  String? get originalLanguage => language ?? editions.firstOrNull?.language;

  /// The cover to show in lists: the book's, else its shown edition's, else
  /// (a part) the single volume's.
  String? get listCover => coverUrl ?? shownEdition?.coverUrl ?? partOf?.coverUrl;
}

@immutable
class ChapterAuthor {
  const ChapterAuthor({
    required this.id,
    required this.name,
    this.disambiguation,
    this.bio,
    this.photoUrl,
    this.photoCredit,
    this.birthDate,
    this.deathDate,
  });

  factory ChapterAuthor.fromJson(Map<String, dynamic> j) => ChapterAuthor(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    disambiguation: _s(j['disambiguation']),
    bio: _s(j['bio']),
    photoUrl: _s(j['photoUrl']),
    photoCredit: _s(j['photoCredit']),
    birthDate: _s(j['birthDate']),
    deathDate: _s(j['deathDate']),
  );

  final String id;
  final String name;

  /// Tells two authors of the same name apart.
  final String? disambiguation;
  final String? bio;
  final String? photoUrl;
  final String? photoCredit;
  final String? birthDate;
  final String? deathDate;

  PickedRecord get picked => PickedRecord(id: id, name: name);
}

@immutable
class ChapterSeries {
  const ChapterSeries({
    required this.id,
    required this.name,
    this.description,
    this.isCompleted,
    this.plannedCount,
  });

  factory ChapterSeries.fromJson(Map<String, dynamic> j) => ChapterSeries(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    description: _s(j['description']),
    isCompleted: j['isCompleted'] as bool?,
    plannedCount: _i(j['plannedCount']),
  );

  final String id;
  final String name;
  final String? description;

  /// `null` when not known.
  final bool? isCompleted;
  final int? plannedCount;

  PickedRecord get picked => PickedRecord(id: id, name: name);
}

/// A book in an author's or series' list.
@immutable
class ChapterBookSummary {
  const ChapterBookSummary({
    required this.id,
    required this.title,
    this.authors = const [],
    this.coverUrl,
    this.firstPublishedYear,
    this.partOf,
    this.partNumber,
    this.editionCount = 0,
  });

  factory ChapterBookSummary.fromJson(Map<String, dynamic> j) => ChapterBookSummary(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    authors: _strings(j['authors']),
    coverUrl: _s(j['coverUrl']),
    firstPublishedYear: _i(j['firstPublishedYear']),
    partOf: _s(j['partOf']),
    partNumber: _i(j['partNumber']),
    editionCount: _i(j['editionCount']) ?? 0,
  );

  final String id;
  final String title;
  final List<String> authors;
  final String? coverUrl;
  final int? firstPublishedYear;

  /// On a part: the single volume's id, and which part.
  final String? partOf;
  final int? partNumber;
  final int editionCount;
}

@immutable
class ChapterAuthorPage {
  const ChapterAuthorPage({required this.author, this.books = const []});

  factory ChapterAuthorPage.fromJson(Map<String, dynamic> j) => ChapterAuthorPage(
    author: ChapterAuthor.fromJson(j['author'] as Map<String, dynamic>),
    books: [for (final b in _maps(j['books'])) ChapterBookSummary.fromJson(b)],
  );

  final ChapterAuthor author;
  final List<ChapterBookSummary> books;
}

@immutable
class ChapterSeriesEntry {
  const ChapterSeriesEntry({
    required this.book,
    this.position,
    this.positionLabel,
    this.isPrimary = true,
  });

  final ChapterBookSummary book;
  final double? position;
  final String? positionLabel;
  final bool isPrimary;
}

@immutable
class ChapterSeriesPage {
  const ChapterSeriesPage({required this.series, this.entries = const []});

  factory ChapterSeriesPage.fromJson(Map<String, dynamic> j) => ChapterSeriesPage(
    series: ChapterSeries.fromJson(j['series'] as Map<String, dynamic>),
    entries: [
      for (final e in _maps(j['entries']))
        ChapterSeriesEntry(
          book: ChapterBookSummary.fromJson(e['book'] as Map<String, dynamic>),
          position: _d(e['position']),
          positionLabel: _s(e['positionLabel']),
          isPrimary: e['isPrimary'] as bool? ?? true,
        ),
    ],
  );

  final ChapterSeries series;
  final List<ChapterSeriesEntry> entries;
}

/// What `chapterFind` and `chapterDelete` take.
enum ChapterKind { books, authors, series }
