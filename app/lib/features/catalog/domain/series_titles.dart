import 'package:meta/meta.dart';

import 'catalog_models.dart';

/// One book of a series, however it's published: A Storm of Swords is a
/// single volume, and also two parts. It counts once.
@immutable
class SeriesTitle {
  const SeriesTitle(this.single, [this.parts = const []]);

  final SeriesEntry single;

  /// In order; empty when it's only a single volume.
  final List<SeriesEntry> parts;

  /// Whether the single volume, and the parts, can be had.
  bool get hasBoth => single.hasEditions && parts.any((p) => p.hasEditions);

  /// What to show of it: the versions on the [shelf], both if it has both.
  /// With neither, the single volume unless only parts can be had. [inParts]
  /// picks one way instead: what the reader asked for, or the page they're on.
  List<SeriesEntry> shown(Set<String> shelf, {bool? inParts}) {
    if (parts.isEmpty) return [single];
    if (onlyOne(shelf)) {
      final hasPart = parts.any((p) => p.isOn(shelf));
      final showParts =
          inParts ??
          (hasPart ||
              (!single.isOn(shelf) && !single.hasEditions && parts.any((p) => p.hasEditions)));
      return showParts ? parts : [single];
    }
    return [single, ...parts];
  }

  /// The reader doesn't have it both ways.
  bool onlyOne(Set<String> shelf) => !(single.isOn(shelf) && parts.any((p) => p.isOn(shelf)));

  /// The single volume's length, else its parts' together when all are known.
  int? get pageCount {
    final own = single.work.pageCount;
    if (own != null && own > 0 || parts.isEmpty) return own;
    final pages = [for (final p in parts) p.work.pageCount ?? 0];
    return pages.every((n) => n > 0) ? pages.fold<int>(0, (a, b) => a + b) : null;
  }

  int? get firstPublishedYear =>
      single.work.firstPublishedYear ?? parts.firstOrNull?.work.firstPublishedYear;
}

extension ShelfSeriesEntry on SeriesEntry {
  /// Every id the shelf may have this book under.
  Set<String> get ids => {?work.id, ?chapterId};

  bool isOn(Set<String> shelf) => ids.any(shelf.contains);

  /// This entry under the id the [shelf] has it by, so its status, cover and
  /// page are the reader's. [aliases]: the shelf's id for a book by its id
  /// in Chapter's catalogue, when the shelf has it under another.
  SeriesEntry under(Set<String> shelf, {Map<String, String> aliases = const {}}) {
    if (shelf.contains(work.id)) return this;
    final id = [
      ?chapterId,
      ?aliases[work.id],
      ?aliases[chapterId],
    ].where(shelf.contains).firstOrNull;
    return id == null ? this : copyWith(work: work.copyWith(id: id));
  }
}

/// [entries] with each part under the book it's a part of. A part whose
/// single volume isn't listed stands on its own.
List<SeriesTitle> seriesTitles(
  List<SeriesEntry> entries, {
  Set<String> shelf = const {},
  Map<String, String> aliases = const {},
}) {
  final listed = {for (final e in entries) ?e.chapterId};
  final parts = <String, List<SeriesEntry>>{};
  final singles = <SeriesEntry>[];
  for (final e in entries) {
    final whole = e.partOf;
    if (whole != null && listed.contains(whole)) {
      (parts[whole] ??= []).add(e.under(shelf, aliases: aliases));
    } else {
      singles.add(e.under(shelf, aliases: aliases));
    }
  }
  for (final list in parts.values) {
    list.sort((a, b) => (a.partNumber ?? 0).compareTo(b.partNumber ?? 0));
  }
  return [for (final e in singles) SeriesTitle(e, parts[e.chapterId] ?? const [])];
}
