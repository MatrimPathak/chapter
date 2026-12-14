import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/catalog/presentation/catalog_detail_providers.dart';
import 'package:chapter/features/catalog/presentation/cover_palette.dart';
import 'package:chapter/features/catalog/presentation/series_screen.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

SeriesEntry _entry(String id, double position, {List<String> collectedIn = const []}) =>
    SeriesEntry(
      work: WorkSummary(
        id: id,
        ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: id),
        title: 'Title $id',
      ),
      position: position,
      positionLabel: '$position',
      isPrimary: collectedIn.isEmpty,
      chapterId: id,
      collectedIn: collectedIn,
      collectedInTitles: [for (final _ in collectedIn) 'Find Me'],
    );

// Shatter Me's shape: Find Me holds the novellas 1.5 and 2.5.
final _series = CatalogSeries(
  id: 's',
  name: 'Saga',
  entries: [
    _entry('w1', 1),
    _entry('n1', 1.5, collectedIn: ['find']),
    _entry('w2', 2),
    _entry('n2', 2.5, collectedIn: ['find']),
    _entry('w3', 3),
  ],
  primaryCount: 3,
);

void main() {
  Future<void> pump(WidgetTester tester, Map<String, ReadingStatus> shelf) async {
    tester.view
      ..physicalSize = const Size(1080, 6000)
      ..devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          seriesDetailProvider('s').overrideWith((ref) async => _series),
          libraryEntriesProvider.overrideWith(
            (ref) => Stream.value([
              for (final MapEntry(key: id, value: status) in shelf.entries)
                LibraryEntry(
                  workId: id,
                  status: status,
                  // The collection isn't numbered in the series itself.
                  book: id == 'find'
                      ? const BookSummary(title: 'Find Me')
                      : BookSummary(title: id, seriesId: 's', seriesPosition: 1),
                  addedAt: DateTime(2026),
                ),
            ]),
          ),
          latestProgressProvider.overrideWith((ref) => Stream.value(const {})),
          coverSchemeLoaderProvider.overrideWithValue((_, _) async => null),
        ],
        child: MaterialApp(
          theme: ChapterTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SeriesScreen(seriesId: 's'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder pill(String id, String status) =>
      find.descendant(of: find.byKey(ValueKey('series-book-$id')), matching: find.text(status));

  testWidgets('a book held in a collection says which, read or not', (tester) async {
    await pump(tester, {});
    expect(pill('n1', 'In Find Me'), findsOneWidget);
    expect(pill('n2', 'In Find Me'), findsOneWidget);
    expect(pill('w1', 'In Find Me'), findsNothing);
  });

  testWidgets('the progress card has a segment per book, filled through the collection', (
    tester,
  ) async {
    await pump(tester, {'w1': ReadingStatus.read, 'find': ReadingStatus.read});
    Finder segment(String key) => find.descendant(
      of: find.byKey(const ValueKey('series-progress')),
      matching: find.byKey(ValueKey('segment-$key')),
    );
    expect(segment('1-read'), findsOneWidget);
    expect(segment('1.5-read'), findsOneWidget);
    expect(segment('2-notInLibrary'), findsOneWidget);
    expect(segment('2.5-read'), findsOneWidget);
    expect(segment('3-notInLibrary'), findsOneWidget);
  });

  testWidgets('a read collection marks each book it holds as read', (tester) async {
    await pump(tester, {'w1': ReadingStatus.read, 'find': ReadingStatus.read});
    expect(pill('n1', 'Read'), findsOneWidget);
    expect(pill('n2', 'Read'), findsOneWidget);
    expect(pill('w2', 'Read'), findsNothing);
  });

  testWidgets('a collection being read marks only the book it has reached', (tester) async {
    await pump(tester, {'find': ReadingStatus.reading});
    expect(pill('n1', 'Reading'), findsOneWidget);
    expect(pill('n2', 'Reading'), findsNothing);
    expect(pill('n2', 'Read'), findsNothing);
  });

  testWidgets('a book\'s own copy wins over its collection', (tester) async {
    await pump(tester, {'n2': ReadingStatus.read, 'find': ReadingStatus.reading});
    expect(pill('n2', 'Read'), findsOneWidget);
    expect(pill('n2', 'Reading'), findsNothing);
  });
}
