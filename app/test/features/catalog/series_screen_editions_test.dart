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

const _series = CatalogSeries(
  id: 's',
  name: 'A Song of Ice and Fire',
  entries: [
    SeriesEntry(
      work: WorkSummary(
        id: 'w1',
        ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: 'w1'),
        title: 'Steel and Snow',
      ),
      position: 3,
      positionLabel: '3',
      isPrimary: true,
      chapterId: 'w1',
      editions: [
        SeriesEdition(
          id: 'e1',
          format: 'hardcover',
          title: 'A Storm of Swords: Steel and Snow',
          isbn13: '9780007447848',
          publishedDate: '2011-03-01',
        ),
        SeriesEdition(id: 'e2', format: 'audible', title: 'Steel and Snow', asin: 'B00AAAAAAA'),
      ],
    ),
    SeriesEntry(
      work: WorkSummary(
        id: 'w2',
        ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: 'w2'),
        title: 'Blood and Gold',
      ),
      position: 3.5,
      positionLabel: '3.5',
      isPrimary: true,
      chapterId: 'w2',
    ),
  ],
  primaryCount: 2,
);

void main() {
  Future<void> pump(WidgetTester tester) async {
    const Map<String, ReadingStatus> shelf = {};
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

  testWidgets('each book shows a chip per edition', (tester) async {
    await pump(tester);
    final chips = find.byKey(const ValueKey('series-editions-w1'));
    expect(find.descendant(of: chips, matching: find.text('Hardcover · 2011')), findsOneWidget);
    expect(find.descendant(of: chips, matching: find.text('Audible')), findsOneWidget);
    expect(find.byKey(const ValueKey('series-editions-w2')), findsNothing);
  });

  testWidgets('tapping a chip shows its title, format, ISBN and date', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('series-edition-e1')));
    await tester.pumpAndSettle();
    final details = find.byKey(const ValueKey('series-edition-details'));
    expect(
      find.descendant(of: details, matching: find.text('A Storm of Swords: Steel and Snow')),
      // The title, and the cover drawn without a picture.
      findsNWidgets(2),
    );
    expect(find.descendant(of: details, matching: find.text('Hardcover')), findsOneWidget);
    expect(find.descendant(of: details, matching: find.text('ISBN 9780007447848')), findsOneWidget);
    expect(find.descendant(of: details, matching: find.text('1 Mar 2011')), findsOneWidget);
  });

  testWidgets('an Audible edition is named by its ASIN', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('series-edition-e2')));
    await tester.pumpAndSettle();
    expect(find.text('ASIN B00AAAAAAA'), findsOneWidget);
    // Audiobook art keeps its square shape.
    final cover = tester.widget<BookCover>(
      find.descendant(
        of: find.byKey(const ValueKey('series-edition-details')),
        matching: find.byType(BookCover),
      ),
    );
    expect(cover.square, isTrue);
    expect(find.textContaining('ISBN'), findsNothing);
  });
}
