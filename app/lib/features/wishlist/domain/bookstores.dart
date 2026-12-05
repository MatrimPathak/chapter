import 'package:meta/meta.dart';

/// A shop that sells the book, opened at its own search for it. Public search
/// pages only: no affiliate tags, prices or accounts.
@immutable
class Bookstore {
  const Bookstore(this.id, this.name, this._search);

  final String id;
  final String name;
  final Uri Function(String query) _search;

  Uri searchFor(String query) => _search(query);
}

/// What to search a store for: the ISBN when there is one (an exact match on
/// every store listed), otherwise the title and first author.
String bookstoreQuery({required String title, String? isbn, List<String> authors = const []}) {
  final code = isbn?.replaceAll(RegExp('[^0-9Xx]'), '');
  if (code != null && (code.length == 13 || code.length == 10)) return code;
  return [title.trim(), if (authors.isNotEmpty) authors.first.trim()].join(' ');
}

Uri _amazon(String host, String q) => Uri.https(host, '/s', {'k': q, 'i': 'stripbooks'});

final _amazonCom = Bookstore('amazon', 'Amazon', (q) => _amazon('www.amazon.com', q));

/// Stores by ISO 3166 country code, the reader's usual ones first.
final Map<String, List<Bookstore>> bookstoresByCountry = {
  'IN': [
    Bookstore('amazon', 'Amazon.in', (q) => _amazon('www.amazon.in', q)),
    Bookstore('flipkart', 'Flipkart', (q) => Uri.https('www.flipkart.com', '/search', {'q': q})),
    Bookstore(
      'bookswagon',
      'Bookswagon',
      (q) => Uri.https('www.bookswagon.com', '/search-books/${Uri.encodeComponent(q)}'),
    ),
    Bookstore('crossword', 'Crossword', (q) => Uri.https('www.crossword.in', '/search', {'q': q})),
  ],
  'US': [
    _amazonCom,
    Bookstore(
      'bookshop',
      'Bookshop.org',
      (q) => Uri.https('bookshop.org', '/search', {'keywords': q}),
    ),
    Bookstore(
      'barnesandnoble',
      'Barnes & Noble',
      (q) => Uri.https('www.barnesandnoble.com', '/s/${Uri.encodeComponent(q)}'),
    ),
  ],
  'GB': [
    Bookstore('amazon', 'Amazon.co.uk', (q) => _amazon('www.amazon.co.uk', q)),
    Bookstore(
      'waterstones',
      'Waterstones',
      (q) => Uri.https('www.waterstones.com', '/books/search/term/${Uri.encodeComponent(q)}'),
    ),
    Bookstore(
      'bookshop',
      'Bookshop.org',
      (q) => Uri.https('uk.bookshop.org', '/search', {'keywords': q}),
    ),
  ],
  'CA': [
    Bookstore('amazon', 'Amazon.ca', (q) => _amazon('www.amazon.ca', q)),
    Bookstore(
      'indigo',
      'Indigo',
      (q) => Uri.https('www.indigo.ca', '/en-ca/search/', {'keywords': q}),
    ),
  ],
  'AU': [
    Bookstore('amazon', 'Amazon.com.au', (q) => _amazon('www.amazon.com.au', q)),
    Bookstore(
      'booktopia',
      'Booktopia',
      (q) => Uri.https('www.booktopia.com.au', '/search.ep', {'keywords': q}),
    ),
  ],
  'DE': [
    Bookstore('amazon', 'Amazon.de', (q) => _amazon('www.amazon.de', q)),
    Bookstore('thalia', 'Thalia', (q) => Uri.https('www.thalia.de', '/suche', {'sq': q})),
  ],
};

/// Anywhere else: Amazon's international store and AbeBooks, which ship
/// widely.
final List<Bookstore> fallbackBookstores = [
  _amazonCom,
  Bookstore(
    'abebooks',
    'AbeBooks',
    (q) => Uri.https('www.abebooks.com', '/servlet/SearchResults', {'kn': q}),
  ),
];

/// The countries a reader can choose, in the order shown in Settings.
const supportedStoreCountries = ['IN', 'US', 'GB', 'CA', 'AU', 'DE'];

List<Bookstore> bookstoresFor(String? country) =>
    bookstoresByCountry[country?.toUpperCase()] ?? fallbackBookstores;

/// The reader's chosen store country, else the phone's region, else none.
String? storeCountry({String? chosen, String? deviceRegion}) {
  final c = chosen?.trim().toUpperCase();
  if (c != null && c.length == 2) return c;
  final d = deviceRegion?.trim().toUpperCase();
  return d != null && d.length == 2 ? d : null;
}
