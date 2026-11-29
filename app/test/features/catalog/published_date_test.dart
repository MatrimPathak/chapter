import 'package:chapter/features/catalog/presentation/book_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  test('full dates read as day, short month, year', () {
    expect(formatPublishedDate('2016-03-12', 'en'), '12 Mar 2016');
    expect(formatPublishedDate('2016-03-12T00:00:00Z', 'en'), '12 Mar 2016');
  });

  test('partial dates show what is known', () {
    expect(formatPublishedDate('2016-03', 'en'), 'Mar 2016');
    expect(formatPublishedDate('2016', 'en'), '2016');
  });

  test('missing or odd dates', () {
    expect(formatPublishedDate(null), isNull);
    expect(formatPublishedDate('  '), isNull);
    expect(formatPublishedDate('Spring 2016'), 'Spring 2016');
  });

  test('when a book could first be out', () {
    expect(publishedStart('2027-03-12'), DateTime(2027, 3, 12));
    expect(publishedStart('2027-03'), DateTime(2027, 3));
    expect(publishedStart('2027'), DateTime(2027));
    expect(publishedStart('soon'), isNull);
    expect(publishedStart(null), isNull);
  });
}
