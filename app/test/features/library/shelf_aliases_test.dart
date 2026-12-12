import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const old = ShelfDetails(workId: 'hc-1', chapterId: 'ch-1', title: 'The Deal');

  test("a book on the shelf under another id is found by Chapter's id", () {
    expect(shelfAliases([old], active: {'hc-1'}), {'ch-1': 'hc-1'});
  });

  test('a removed copy never redirects', () {
    expect(shelfAliases([old], active: {}), isEmpty);
  });

  test("a removed copy doesn't hide the same book added under Chapter's id", () {
    const readded = ShelfDetails(workId: 'ch-1', chapterId: 'ch-1', title: 'The Deal');
    expect(shelfAliases([old, readded], active: {'ch-1'}), isEmpty);
  });
}
