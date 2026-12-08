import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/catalog/domain/series_titles.dart';
import 'package:flutter_test/flutter_test.dart';

SeriesEntry _entry(
  String id, {
  int? part,
  bool hasEditions = true,
  int? pages,
  String? whole = 'c-whole',
}) => SeriesEntry(
  work: WorkSummary(
    id: id,
    ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: id),
    title: id,
    pageCount: pages,
  ),
  position: 3,
  isPrimary: part == null,
  chapterId: 'c-$id',
  partOf: part == null ? null : whole,
  partNumber: part,
  hasEditions: hasEditions,
);

void main() {
  SeriesTitle title({bool single = true, bool parts = true}) => seriesTitles([
    _entry('whole', hasEditions: single),
    _entry('p2', part: 2, hasEditions: parts, pages: 600),
    _entry('p1', part: 1, hasEditions: parts, pages: 500),
  ]).single;
  List<String> shown(SeriesTitle t, Set<String> shelf, {bool? inParts}) => [
    for (final e in t.shown(shelf, inParts: inParts)) e.work.title,
  ];

  test('shows the version on the shelf, both when it has both', () {
    final t = title();
    expect(shown(t, {}), ['whole']);
    expect(shown(t, {'whole'}), ['whole']);
    expect(shown(t, {'p2'}), ['p1', 'p2']);
    expect(shown(t, {'c-p2'}), ['p1', 'p2']);
    expect(shown(t, {'whole', 'p1'}), ['whole', 'p1', 'p2']);
    expect(shown(t, {'whole', 'p1'}, inParts: true), ['whole', 'p1', 'p2']);
  });

  test('the reader can switch, when both can be had', () {
    expect(shown(title(), {}, inParts: true), ['p1', 'p2']);
    expect(shown(title(), {'p1'}, inParts: false), ['whole']);
    expect(title().hasBoth, isTrue);
    expect(title(single: false).hasBoth, isFalse);
    expect(title(parts: false).hasBoth, isFalse);
  });

  test('without the single volume to be had, the parts', () {
    expect(shown(title(single: false), {}), ['p1', 'p2']);
    expect(shown(title(single: false, parts: false), {}), ['whole']);
    expect(title(single: false).pageCount, 1100);
  });

  test('a part whose book is not listed stands on its own', () {
    final titles = seriesTitles([_entry('whole'), _entry('p1', part: 1, whole: 'gone')]);
    expect([for (final t in titles) t.single.work.title], ['whole', 'p1']);
  });

  test('an entry takes the id the shelf has it by', () {
    final entry = _entry('whole');
    expect(entry.under({'c-whole'}).work.id, 'c-whole');
    expect(entry.under({'whole', 'c-whole'}).work.id, 'whole');
    expect(entry.under({}).work.id, 'whole');
  });
}
