import 'package:chapter/features/wishlist/domain/bookstores.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bookstoreQuery', () {
    test('uses the ISBN when it is a real one', () {
      expect(bookstoreQuery(title: 'The Deal', isbn: '978-0-349-44084-2'), '9780349440842');
      expect(bookstoreQuery(title: 'X', isbn: '034944084X'), '034944084X');
    });

    test('falls back to title and first author', () {
      expect(
        bookstoreQuery(title: ' The Deal ', isbn: '123', authors: ['Elle Kennedy', 'Other']),
        'The Deal Elle Kennedy',
      );
      expect(bookstoreQuery(title: 'Untitled'), 'Untitled');
    });
  });

  group('stores by country', () {
    test('India gets Indian stores, Amazon.in first', () {
      final stores = bookstoresFor('in');
      expect(stores.map((s) => s.id), ['amazon', 'flipkart', 'bookswagon', 'crossword']);
      final url = stores.first.searchFor('9780349440842');
      expect(url.host, 'www.amazon.in');
      expect(url.queryParameters['k'], '9780349440842');
      expect(url.scheme, 'https');
    });

    test('every listed country has stores, all https, none with affiliate tags', () {
      for (final c in supportedStoreCountries) {
        final stores = bookstoresFor(c);
        expect(stores, isNotEmpty, reason: c);
        for (final s in stores) {
          final url = s.searchFor('a b&c');
          expect(url.scheme, 'https', reason: '${s.name} ($c)');
          expect(url.queryParameters.keys, isNot(contains('tag')), reason: s.name);
          expect(url.toString(), isNot(contains(' ')), reason: s.name);
        }
      }
    });

    test('unknown or missing countries get the international fallback', () {
      expect(bookstoresFor('ZZ'), same(fallbackBookstores));
      expect(bookstoresFor(null), same(fallbackBookstores));
    });
  });

  group('storeCountry', () {
    test('the reader\'s choice wins over the phone region', () {
      expect(storeCountry(chosen: 'gb', deviceRegion: 'IN'), 'GB');
    });

    test('otherwise the phone region, otherwise nothing', () {
      expect(storeCountry(deviceRegion: 'in'), 'IN');
      expect(storeCountry(chosen: '', deviceRegion: 'IN'), 'IN');
      expect(storeCountry(), isNull);
      expect(storeCountry(deviceRegion: 'INDIA'), isNull);
    });
  });
}
