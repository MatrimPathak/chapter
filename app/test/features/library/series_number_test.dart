import 'package:chapter/features/library/domain/series_number.dart';
import 'package:chapter/features/library/presentation/library_screen.dart';
import 'package:chapter/l10n/generated/app_localizations_en.dart';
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

  test('a part says which, after its book\'s number', () {
    final l10n = AppLocalizationsEn();
    expect(seriesLine(l10n, 'Saga', 3, part: 1), 'Saga #3, Part 1');
    expect(seriesLine(l10n, 'Saga', 3), 'Saga #3');
  });
}
