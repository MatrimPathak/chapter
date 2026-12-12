import 'package:chapter/features/series_progress/domain/series_progress.dart';
import 'package:chapter/features/series_progress/presentation/series_progress_section.dart';
import 'package:flutter_test/flutter_test.dart';

SeriesProgress named(String name) => SeriesProgress(seriesId: name, name: name, books: const []);

void main() {
  final latestFirst = [
    named('throne of Glass'),
    named('A Song of Ice and Fire'),
    named('Harry Potter'),
  ];
  List<String> names(SeriesKind k) => [
    for (final s in SeriesProgressListScreen.listOrder(k, latestFirst)) s.name,
  ];

  test('Did not start and Completed are listed by name, ignoring case', () {
    for (final k in [SeriesKind.notStarted, SeriesKind.completed]) {
      expect(names(k), ['A Song of Ice and Fire', 'Harry Potter', 'throne of Glass'], reason: '$k');
    }
  });

  test('In progress and Read out of order keep their order', () {
    for (final k in [SeriesKind.inProgress, SeriesKind.outOfOrder]) {
      expect(names(k), ['throne of Glass', 'A Song of Ice and Fire', 'Harry Potter'], reason: '$k');
    }
  });
}
