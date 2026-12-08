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

SeriesEntry _entry(String id, double position, {int? part}) => SeriesEntry(
  work: WorkSummary(
    id: id,
    ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: id),
    title: 'Title $id',
    pageCount: 100,
  ),
  position: position,
  positionLabel: part == null ? '${position.round()}' : '${position.round()}, Part $part',
  isPrimary: part == null,
  chapterId: id,
  partOf: part == null ? null : 'w2',
  partNumber: part,
);

final _series = CatalogSeries(
  id: 's',
  name: 'Saga',
  entries: [
    _entry('w1', 1),
    _entry('w2', 2),
    _entry('p1', 2, part: 1),
    _entry('p2', 2, part: 2),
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
                  book: BookSummary(title: id, seriesId: 's', seriesPosition: id == 'w1' ? 1 : 2),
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

  List<String> listed() => [
    for (final id in ['w1', 'w2', 'p1', 'p2', 'w3'])
      if (find.byKey(ValueKey('series-book-$id')).evaluate().isNotEmpty) id,
  ];

  testWidgets('a book and its parts are one, and the reader can switch', (tester) async {
    await pump(tester, {});
    expect(find.text('3 books'), findsWidgets);
    // Counted once in the length too.
    expect(find.textContaining('300'), findsOneWidget);
    expect(listed(), ['w1', 'w2', 'w3']);

    await tester.tap(find.text('Also published in 2 parts'));
    await tester.pumpAndSettle();
    expect(listed(), ['w1', 'p1', 'p2', 'w3']);
    expect(find.text('Book 2, Part 1'), findsOneWidget);
    expect(find.text('Novellas and extras'), findsNothing);

    await tester.tap(find.text('Also published as a single volume'));
    await tester.pumpAndSettle();
    expect(listed(), ['w1', 'w2', 'w3']);
  });

  testWidgets('a part on the shelf shows the parts, and the next one to read', (tester) async {
    await pump(tester, {'w1': ReadingStatus.read, 'p1': ReadingStatus.read});
    expect(listed(), ['w1', 'p1', 'p2', 'w3']);
    expect(find.textContaining('1 of 3'), findsOneWidget);
    expect(find.textContaining('Title p2'), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('series-progress')),
        matching: find.textContaining('Title p2'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with both on the shelf, both show and there is nothing to switch', (tester) async {
    await pump(tester, {'w2': ReadingStatus.read, 'p1': ReadingStatus.wantToRead});
    expect(listed(), ['w1', 'w2', 'p1', 'p2', 'w3']);
    expect(find.byKey(const ValueKey('series-switch-w2')), findsNothing);
    expect(find.text('3 books'), findsWidgets);
  });
}
