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
    expect(formatPublishedDate('2016 or 2017'), '2016 or 2017');
    expect(formatPublishedDate('2027-02-29'), '2027-02-29');
    expect(formatPublishedDate('2028-02-29', 'en'), '29 Feb 2028');
    // A catalog typo: year 0027 instead of 2027.
    expect(formatPublishedDate('0027-02-12', 'en'), isNull);
    expect(publishedStart('0027-02-12'), isNull);
  });

  test('when a book could first be out', () {
    expect(publishedStart('2027-03-12'), DateTime(2027, 3, 12));
    expect(publishedStart('2027-03'), DateTime(2027, 3));
    expect(publishedStart('2027'), DateTime(2027));
    expect(publishedStart('soon'), isNull);
    expect(publishedStart('2016 or 2017'), isNull);
    expect(publishedStart('2027-02-29'), isNull);
    expect(publishedStart('2016-03-12T25:99:99Z'), isNull);
    expect(publishedStart('2016-03-12T10:00+14:30'), isNull);
    expect(publishedStart('2016-03-12T10:00+14:00'), DateTime(2016, 3, 12));
    expect(publishedStart('2016-03-12T10:00+14:01'), isNull);
    expect(publishedStart('2016-03-12T10:00-14:01'), isNull);
    expect(publishedStart('2016-03-12T10:00-14:00'), DateTime(2016, 3, 12));
    expect(formatPublishedDate('2016-03-12T25:99:99Z'), '2016-03-12T25:99:99Z');
    expect(formatPublishedDate('2016-03-12T23:59:59.5+05:30', 'en'), '12 Mar 2016');
    expect(publishedStart(null), isNull);
  });
}
