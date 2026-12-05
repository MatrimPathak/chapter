import 'dart:io';

import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/core/error/failure.dart';
import 'package:chapter/core/error/result.dart';
import 'package:chapter/core/sync/lww_store.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/core/utils/id_generator.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/catalog/presentation/series_screen.dart';
import 'package:chapter/features/library/data/lww_library_repository.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

const _hc = CatalogProvider.hardcover;

WorkSummary _work(String id, {String author = 'Someone', String? series}) => WorkSummary(
  id: id,
  ref: ProviderRef(provider: _hc, externalId: id),
  title: 'Title $id',
  authors: [author],
  seriesName: series,
);

/// Cover images are cached on disk; give the cache a temporary folder.
class _Paths extends PathProviderPlatform {
  _Paths(this.dir);

  final String dir;

  @override
  Future<String?> getTemporaryPath() async => dir;

  @override
  Future<String?> getApplicationDocumentsPath() async => dir;

  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUp(() {
    final dir = Directory.systemTemp.createTempSync('covers');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Paths(dir.path);
  });

  /// Adds [books] (work id → status, summary) and opens Discover.
  Future<void> launch(
    WidgetTester tester,
    Map<String, (ReadingStatus, BookSummary)> books,
    FakeCatalogRepository catalog,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 6000)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final clock = FakeClock(DateTime(2026, 12, 2, 9));
    final repo = LwwLibraryRepository(
      store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: FakeAuthRepository.testUser.uid,
      onLocalWrite: () {},
    );
    for (final MapEntry(key: id, value: (status, book)) in books.entries) {
      await repo.add(workId: id, book: book, status: status);
    }
    await pumpChapterApp(
      tester,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
      catalog: catalog,
      clock: clock,
      database: db,
    );
    await tester.scrollUntilVisible(find.text('Start reading'), 200);
    await tester.ensureVisible(find.text('Start reading'));
    await settle(tester);
    await tester.tap(find.text('Start reading'));
    await settle(tester);
    await tester.tap(find.text('Discover').last);
    await settle(tester);
  }

  Finder row(String key) => find.byKey(ValueKey(key));
  Finder inRow(String key, String title) =>
      find.descendant(of: row(key), matching: find.text(title));

  testWidgets('shows books like the one being read, then more of its tropes', (tester) async {
    final catalog = FakeCatalogRepository()
      ..similarById['now'] = SimilarBooks(
        results: [
          _work('like-1'),
          _work('owned'), // already on the shelves
          _work('same-series', series: 'Saga'), // Next in your series' job
          _work('other-series', series: 'Other Saga'), // a series on the shelves too
          _work('like-2'),
        ],
        themes: const ['Found Family'],
      )
      ..onSearch = (query, field, page) => field == SearchField.subject && query == 'Found Family'
          ? Result.ok(SearchPage(results: [_work('like-2'), _work('trope-1')]))
          : const Result.ok(SearchPage());
    await launch(tester, {
      'now': (
        ReadingStatus.reading,
        const BookSummary(title: 'Current', authorNames: ['Ann'], seriesName: 'Saga'),
      ),
      'owned': (ReadingStatus.wantToRead, const BookSummary(title: 'Title owned')),
      'other': (ReadingStatus.wantToRead, const BookSummary(title: 'X', seriesName: 'Other Saga')),
    }, catalog);

    expect(find.text("Because you're reading Current"), findsOneWidget);
    expect(inRow('discover-like-now', 'Title like-1'), findsWidgets);
    expect(inRow('discover-like-now', 'Title like-2'), findsWidgets);
    expect(inRow('discover-like-now', 'Title owned'), findsNothing);
    expect(inRow('discover-like-now', 'Title same-series'), findsNothing);
    expect(inRow('discover-like-now', 'Title other-series'), findsNothing);

    expect(find.text('More Found Family'), findsOneWidget);
    expect(inRow('discover-theme-found family', 'Title trope-1'), findsWidgets);
    // Already shown in the row above.
    expect(inRow('discover-theme-found family', 'Title like-2'), findsNothing);
    expect(catalog.searchCalls, contains(('Found Family', SearchField.subject, 1)));
    await unmountApp(tester);
  });

  testWidgets("falls back to the author's books without a similar-books list", (tester) async {
    final catalog = FakeCatalogRepository()
      ..similarFailure = const NetworkFailure('busy')
      ..onSearch = (query, field, page) => field == SearchField.author && query == 'Ann'
          ? Result.ok(SearchPage(results: [_work('by-ann', author: 'Ann')]))
          : const Result.ok(SearchPage());
    await launch(tester, {
      'loved': (ReadingStatus.read, const BookSummary(title: 'Favourite', authorNames: ['Ann'])),
    }, catalog);
    // Not a favourite or 4½ stars: "read", not "loved".
    expect(find.text('Because you read Favourite'), findsOneWidget);
    expect(inRow('discover-like-loved', 'Title by-ann'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets("an empty similar-books list falls back to the author's books too", (tester) async {
    final catalog = FakeCatalogRepository()
      ..similarById['loved'] = const SimilarBooks()
      ..onSearch = (query, field, page) => field == SearchField.author && query == 'Ann'
          ? Result.ok(SearchPage(results: [_work('by-ann', author: 'Ann')]))
          : const Result.ok(SearchPage());
    await launch(tester, {
      'loved': (ReadingStatus.read, const BookSummary(title: 'Favourite', authorNames: ['Ann'])),
    }, catalog);
    expect(find.text('Because you read Favourite'), findsOneWidget);
    expect(inRow('discover-like-loved', 'Title by-ann'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('a reader with nothing read yet sees no "Because you" rows', (tester) async {
    final catalog = FakeCatalogRepository();
    await launch(tester, {
      'later': (
        ReadingStatus.wantToRead,
        const BookSummary(title: 'Someday', authorNames: ['Ann']),
      ),
    }, catalog);
    expect(find.textContaining('Because you'), findsNothing);
    expect(catalog.similarCalls, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('features series to start, as series, from the books like yours', (tester) async {
    final catalog = FakeCatalogRepository()
      ..similarById['now'] = SimilarBooks(
        results: [
          _work('like-1'),
          _work('saga-2', series: 'New Saga'),
          _work('mine-2', series: 'Saga'), // a series on the shelves already
        ],
      )
      ..work = const CatalogWork(
        id: 'saga-2',
        title: 'Title saga-2',
        series: [CatalogSeriesRef(seriesId: 's9', name: 'New Saga', position: 2, isPrimary: true)],
        refreshedAt: '2026-12-01',
      )
      ..seriesById['s9'] = CatalogSeries(
        id: 's9',
        name: 'New Saga',
        primaryCount: 3,
        entries: [
          for (final n in [1, 2, 3])
            SeriesEntry(
              work: _work('saga-$n', author: 'Cat', series: 'New Saga'),
              position: n * 1.0,
              isPrimary: true,
            ),
        ],
      );
    await launch(tester, {
      'now': (
        ReadingStatus.reading,
        const BookSummary(title: 'Current', authorNames: ['Ann'], seriesName: 'Saga'),
      ),
      // Book 1 is on the wishlist shelf with the reader's own cover.
      'saga-1': (
        ReadingStatus.wantToRead,
        const BookSummary(title: 'Title saga-1', coverUrl: 'https://mine.test/saga-1.jpg'),
      ),
    }, catalog);
    expect(find.text('Series to start'), findsOneWidget);
    // Right under the wishlist.
    expect(
      tester.getTopLeft(row('discover-wishlist')).dy,
      lessThan(tester.getTopLeft(row('discover-series-start')).dy),
    );
    final card = find.byKey(const ValueKey('discover-series-s9'));
    expect(card, findsOneWidget);
    for (final text in ['New Saga', 'Cat', '3 books', 'Start with Title saga-1']) {
      // Placeholder covers (no images in tests) repeat some of it.
      expect(find.descendant(of: card, matching: find.text(text)), findsWidgets);
    }
    // One card per series, never a series the reader already has.
    expect(
      find.descendant(of: row('discover-series-start'), matching: find.byType(ChapterCard)),
      findsOneWidget,
    );
    // Book 1's cover on the card is the reader's.
    expect(
      tester
          .widgetList<BookCover>(find.descendant(of: card, matching: find.byType(BookCover)))
          .map((c) => c.imageUrl),
      contains('https://mine.test/saga-1.jpg'),
    );
    await tester.ensureVisible(card);
    await tester.tap(card);
    await settle(tester);
    // The series page is open.
    expect(find.byType(SeriesScreen), findsOneWidget);
    // The reader's cover, not the catalog's, there and on the card.
    bool mine(BookCover c) => c.imageUrl == 'https://mine.test/saga-1.jpg';
    expect(
      tester
          .widgetList<BookCover>(
            find.descendant(of: find.byType(SeriesScreen), matching: find.byType(BookCover)),
          )
          .where(mine),
      hasLength(2), // header fan and Book 1's card
    );
    expect(catalog.seriesById['s9'], isNotNull);
    await unmountApp(tester);
    // The reader's cover is a real URL: let the image cache's 10-second
    // cleanup timer fire, or the test ends with it pending.
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('adds "More from" rows for the authors the reader rates highest', (tester) async {
    final catalog = FakeCatalogRepository()
      // Its own similar book, so the "Because you" row doesn't fall back to Bea.
      ..similarById['fav'] = SimilarBooks(results: [_work('like-1')])
      ..onSearch = (query, field, page) => field == SearchField.author && query == 'Bea'
          ? Result.ok(SearchPage(results: [_work('by-bea', author: 'Bea')]))
          : const Result.ok(SearchPage());
    await launch(tester, {
      'fav': (ReadingStatus.read, const BookSummary(title: 'Loved', authorNames: ['Bea'])),
    }, catalog);
    expect(find.text('More from Bea'), findsOneWidget);
    expect(inRow('discover-author-Bea', 'Title by-bea'), findsWidgets);
    await unmountApp(tester);
  });
}
