import 'package:chapter/features/catalog/domain/catalog_covers.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/domain/cover_choices.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogEdition ed(String id, {String? cover, String? language}) =>
    CatalogEdition(id: id, workId: 'w', coverUrl: cover, language: language);

CatalogWork work(List<CatalogEdition> editions) =>
    CatalogWork(id: 'w', title: 'Book', editions: editions, refreshedAt: '2026-12-01T00:00:00Z');

void main() {
  test('adds the catalog\'s covers to the saved editions\', once each', () {
    final w = work([ed('a', cover: 'u1', language: 'eng')]);
    final choices = coverChoices(
      w,
      activeEditionId: 'a',
      fetched: const [
        CatalogCover(coverUrl: 'u9', publisher: 'Penguin UK'),
        CatalogCover(coverUrl: 'u1', editionId: 'a'),
      ],
    );
    expect([for (final c in choices) c.url], ['u1', 'u9']);
    expect(choices[1].publisher, 'Penguin UK');
  });

  test('lists each distinct cover once and skips editions without one', () {
    final w = work([
      ed('a', cover: 'u1', language: 'eng'),
      ed('b', cover: 'u1', language: 'eng'),
      ed('c'),
      ed('d', cover: 'u2', language: 'spa'),
    ]);
    expect([for (final c in coverChoices(w)) c.url], ['u1', 'u2']);
  });

  test("the reader's edition comes first, then its language, then the rest in order", () {
    final w = work([
      ed('us', cover: 'us', language: 'eng'),
      ed('es', cover: 'es', language: 'spa'),
      ed('uk', cover: 'uk', language: 'eng'),
      ed('mine', cover: 'mine', language: 'spa'),
    ]);
    expect(
      [for (final c in coverChoices(w, activeEditionId: 'mine')) c.url],
      ['mine', 'es', 'us', 'uk'],
    );
  });
}
