import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Added while the existing catalogue had it as book 2 of "Feluda".
  const saved = BookSummary(
    title: 'Complete Adventures of Feluda Vol. 2',
    seriesId: 'hc-feluda',
    seriesName: 'Feluda',
    seriesPosition: 2,
  );

  test("a book shown with Chapter's series is grouped under that series", () {
    final shown = saved.shownAs(
      const ShelfDetails(
        workId: 'w',
        title: 'Complete Adventures of Feluda Vol. 2',
        seriesId: 'ch-complete',
        seriesName: 'Complete Adventures of Feluda',
        seriesPosition: 2,
      ),
    );
    expect(
      (shown.seriesId, shown.seriesName, shown.seriesPosition),
      ('ch-complete', 'Complete Adventures of Feluda', 2),
    );
  });

  test('without a series from Chapter, the saved one stays', () {
    expect(saved.shownAs(const ShelfDetails(workId: 'w', title: 'T')).seriesId, 'hc-feluda');
    // An older server that names the series but not its id.
    final named = saved.shownAs(
      const ShelfDetails(workId: 'w', title: 'T', seriesName: 'Feluda', seriesPosition: 2),
    );
    expect(named.seriesId, 'hc-feluda');
  });
}
