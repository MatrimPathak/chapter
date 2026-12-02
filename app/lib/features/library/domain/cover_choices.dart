import 'package:meta/meta.dart';

import '../../catalog/domain/catalog_covers.dart';
import '../../catalog/domain/catalog_models.dart';

/// One cover the reader can pick for their copy, with what to label it by.
@immutable
class CoverChoice {
  const CoverChoice({
    required this.url,
    this.editionId,
    this.isbn13,
    this.format = 'other',
    this.publisher,
    this.publishedDate,
    this.language,
  });

  factory CoverChoice.ofEdition(CatalogEdition e) => CoverChoice(
    url: e.coverUrl!,
    editionId: e.id,
    isbn13: e.isbn13,
    format: e.format,
    publisher: e.publisher,
    publishedDate: e.publishedDate,
    language: e.language,
  );

  factory CoverChoice.ofCatalog(CatalogCover c) => CoverChoice(
    url: c.coverUrl,
    editionId: c.editionId,
    isbn13: c.isbn13,
    format: c.format,
    publisher: c.publisher,
    publishedDate: c.publishedDate,
    language: c.language,
  );

  final String url;
  final String? editionId;
  final String? isbn13;
  final String format;
  final String? publisher;
  final String? publishedDate;
  final String? language;
}

/// Every distinct cover for [work], once each: [fetched] (all the covers the
/// catalog has) and the book's saved editions. The reader's own edition
/// ([activeEditionId], matched by id or ISBN) comes first, then editions in
/// its language, then the rest in the catalog's order (most read first).
List<CoverChoice> coverChoices(
  CatalogWork work, {
  String? activeEditionId,
  List<CatalogCover> fetched = const [],
}) {
  final active = work.editions.where((e) => e.id == activeEditionId).firstOrNull;
  final language = active?.language;
  int rank(CoverChoice c) {
    if (activeEditionId != null && c.editionId == activeEditionId) return 0;
    if (active?.isbn13 != null && c.isbn13 == active!.isbn13) return 0;
    if (language != null && c.language == language) return 1;
    return 2;
  }

  final all = [
    for (final c in fetched) CoverChoice.ofCatalog(c),
    for (final e in work.editions)
      if ((e.coverUrl ?? '').isNotEmpty) CoverChoice.ofEdition(e),
  ];
  final indexed = [for (var i = 0; i < all.length; i++) (i, all[i])]
    ..sort((a, b) {
      final r = rank(a.$2).compareTo(rank(b.$2));
      return r != 0 ? r : a.$1.compareTo(b.$1);
    });
  final seen = <String>{};
  return [
    for (final (_, c) in indexed)
      if (c.url.isNotEmpty && seen.add(c.url)) c,
  ];
}
