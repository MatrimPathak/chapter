import 'package:chapter/features/library/domain/series_number.dart';
import 'package:chapter/features/library/presentation/library_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('whole numbers drop the decimals, novellas keep them', () {
    expect(formatSeriesNumber(3), '3');
    expect(formatSeriesNumber(1.0), '1');
    expect(formatSeriesNumber(2.5), '2.5');
    expect(formatSeriesNumber(0.25), '0.25');
    expect(formatSeriesNumber(1.333), '1.33');
  });

  test('no number when there is no sensible position', () {
    expect(formatSeriesNumber(null), isNull);
    expect(formatSeriesNumber(-1), isNull);
    expect(formatSeriesNumber(double.nan), isNull);
  });

  test('the cover badge reads #n', () {
    expect(seriesBadge(3), '#3');
    expect(seriesBadge(null), isNull);
  });
}
