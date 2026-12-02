import 'package:meta/meta.dart';

/// One cover the catalog has for a book, with the edition it belongs to.
@immutable
class CatalogCover {
  const CatalogCover({
    required this.coverUrl,
    this.editionId,
    this.isbn13,
    this.format = 'other',
    this.publisher,
    this.publishedDate,
    this.language,
  });

  factory CatalogCover.fromJson(Map<String, dynamic> json) => CatalogCover(
    coverUrl: json['coverUrl'] as String,
    editionId: json['editionId'] as String?,
    isbn13: json['isbn13'] as String?,
    format: json['format'] as String? ?? 'other',
    publisher: json['publisher'] as String?,
    publishedDate: json['publishedDate'] as String?,
    language: json['language'] as String?,
  );

  final String coverUrl;

  /// Chapter's id for the edition, when the book's saved copy has it.
  final String? editionId;
  final String? isbn13;
  final String format;
  final String? publisher;
  final String? publishedDate;
  final String? language;

  Map<String, dynamic> toJson() => {
    'coverUrl': coverUrl,
    'editionId': editionId,
    'isbn13': isbn13,
    'format': format,
    'publisher': publisher,
    'publishedDate': publishedDate,
    'language': language,
  };
}

/// Every cover the catalog has for a book.
@immutable
class CoverList {
  const CoverList({this.covers = const [], this.partial = false});

  factory CoverList.fromJson(Map<String, dynamic> json) => CoverList(
    covers: [
      for (final c in (json['covers'] as List<dynamic>? ?? const []))
        CatalogCover.fromJson(Map<String, dynamic>.from(c as Map)),
    ],
    partial: json['partial'] as bool? ?? false,
  );

  final List<CatalogCover> covers;

  /// The catalog couldn't reach Hardcover: only covers already saved.
  final bool partial;

  Map<String, dynamic> toJson() => {
    'covers': [for (final c in covers) c.toJson()],
    'partial': partial,
  };
}
