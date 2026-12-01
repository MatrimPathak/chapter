import 'package:meta/meta.dart';

import '../../catalog/domain/catalog_models.dart';

/// One cover the reader can pick for their copy, from the edition it belongs to.
@immutable
class CoverChoice {
  const CoverChoice({required this.url, required this.edition});

  final String url;

  /// The edition this cover was found on, to label it.
  final CatalogEdition edition;
}

/// Every distinct cover among [work]'s editions, once each: the reader's own
/// edition ([activeEditionId]) first, then editions in the same language as
/// it, then the rest in the catalog's order (most read first).
List<CoverChoice> coverChoices(CatalogWork work, {String? activeEditionId}) {
  final active = work.editions.where((e) => e.id == activeEditionId).firstOrNull;
  final language = active?.language;
  int rank(CatalogEdition e) {
    if (e.id == activeEditionId) return 0;
    if (language != null && e.language == language) return 1;
    return 2;
  }

  final indexed =
      [
        for (var i = 0; i < work.editions.length; i++)
          if ((work.editions[i].coverUrl ?? '').isNotEmpty) (i, work.editions[i]),
      ]..sort((a, b) {
        final r = rank(a.$2).compareTo(rank(b.$2));
        return r != 0 ? r : a.$1.compareTo(b.$1);
      });
  final seen = <String>{};
  return [
    for (final (_, e) in indexed)
      if (seen.add(e.coverUrl!)) CoverChoice(url: e.coverUrl!, edition: e),
  ];
}
