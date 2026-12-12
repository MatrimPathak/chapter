import 'package:chapter/app/providers.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/core/error/failure.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/insights/presentation/insights_providers.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

const _old = 'https://covers.test/old.jpg';
const _new = 'https://covers.test/chapter.jpg';

void main() {
  Future<(ProviderContainer, FakeCatalogRepository)> start(
    WidgetTester tester, {
    bool admin = false,
  }) async {
    final catalog = FakeCatalogRepository()
      ..shelf = {
        theDeal.id: ShelfDetails(
          workId: theDeal.id,
          title: "Chapter's Deal",
          authors: const ['E. Kennedy'],
          coverUrl: _new,
        ),
      };
    await pumpChapterApp(
      tester,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser)..admin = admin,
      catalog: catalog,
    );
    await tester.scrollUntilVisible(find.text('Start reading'), 200);
    await tester.ensureVisible(find.text('Start reading'));
    await tester.pump();
    await tester.tap(find.text('Start reading'));
    await settle(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    await tester.runAsync(
      () => container
          .read(libraryRepositoryProvider)
          .add(
            workId: theDeal.id,
            book: const BookSummary(title: 'Old Deal', coverUrl: _old, pageCount: 374),
            status: ReadingStatus.reading,
          ),
    );
    await settle(tester);
    return (container, catalog);
  }

  Iterable<String?> covers(WidgetTester tester) =>
      tester.widgetList<BookCover>(find.byType(BookCover)).map((c) => c.imageUrl);

  testWidgets("every reader sees Chapter's details for a saved book", (tester) async {
    final (container, catalog) = await start(tester);
    expect(find.text("Chapter's Deal"), findsWidgets);
    expect(find.text('Old Deal'), findsNothing);
    expect(covers(tester), contains(_new));
    // The page count progress is measured in stays the copy's own.
    final shown = container.read(libraryEntriesProvider).value!.single;
    expect((shown.book.pageCount, shown.status), (374, ReadingStatus.reading));

    // Nothing was written to the library.
    final saved = await tester.runAsync(
      () => container.read(libraryRepositoryProvider).watchEntry(theDeal.id).first,
    );
    expect(saved!.book.title, 'Old Deal');
    await unmountApp(tester);
  });

  testWidgets("a book Chapter doesn't have is hidden, its data kept, until it has", (tester) async {
    final (container, catalog) = await start(tester);
    final stats = container.listen(statsEntriesProvider, (_, _) {});
    final reads = container.listen(allReadThroughsProvider, (_, _) {});
    await settle(tester);
    expect(reads.read().value, isNotEmpty);
    catalog
      ..shelf = const {}
      ..missing = {theDeal.id};
    container.invalidate(shelfDetailsProvider);
    await settle(tester);
    // Stats leave it out too.
    expect(stats.read().value, isEmpty);
    expect(reads.read().value, isEmpty);
    expect(find.text("Chapter's Deal"), findsNothing);
    expect(find.text('Old Deal'), findsNothing);
    expect(container.read(libraryEntriesProvider).value, isEmpty);
    expect(container.read(libraryEntryProvider(theDeal.id)).value, isNull);
    expect(container.read(hiddenWorkIdsProvider), {theDeal.id});
    // Still saved.
    final saved = await tester.runAsync(
      () => container.read(libraryRepositoryProvider).watchEntry(theDeal.id).first,
    );
    expect(saved!.status, ReadingStatus.reading);

    // An admin adds it to Chapter's catalogue.
    catalog
      ..missing = const {}
      ..shelf = {
        theDeal.id: ShelfDetails(workId: theDeal.id, title: "Chapter's Deal", coverUrl: _new),
      };
    container.invalidate(shelfDetailsProvider);
    await settle(tester);
    expect(find.text("Chapter's Deal"), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('the answer saved on the device hides a book before the server answers', (
    tester,
  ) async {
    final (container, catalog) = await start(tester);
    catalog
      ..saved = ShelfCatalog(missing: {theDeal.id})
      ..shelfFailure = const NetworkFailure('offline');
    container.invalidate(shelfDetailsProvider);
    await settle(tester);
    expect(container.read(libraryEntriesProvider).value, isEmpty);

    // Offline with nothing saved: nothing can be hidden.
    catalog.saved = null;
    container.invalidate(shelfDetailsProvider);
    await settle(tester);
    expect(container.read(libraryEntriesProvider).value!.single.book.title, 'Old Deal');
    await unmountApp(tester);
  });

  testWidgets('a book once added by hand comes back once Chapter has it', (tester) async {
    final (container, catalog) = await start(tester);
    const hand = 'manual-9780000000002';
    catalog.missing = {hand};
    await tester.runAsync(
      () => container
          .read(libraryRepositoryProvider)
          .add(
            workId: hand,
            book: const BookSummary(title: 'My Dune', authorNames: ['Frank Herbert']),
            status: ReadingStatus.read,
          ),
    );
    await settle(tester);
    // Sent with what the shelf knows, so the server can match it.
    final sent = catalog.shelfByHand[hand]!;
    expect(sent.title, 'My Dune');
    expect(sent.authors, ['Frank Herbert']);
    final entry = container.listen(libraryEntryProvider(hand), (_, _) {});
    await settle(tester);
    expect(container.read(hiddenWorkIdsProvider), {hand});
    expect(entry.read().value, isNull);

    // Chapter's catalogue gets the book: it's back, with Chapter's details.
    catalog
      ..missing = const {}
      ..shelf = {
        ...catalog.shelf,
        hand: const ShelfDetails(workId: hand, chapterId: 'c-dune', title: 'Dune'),
      };
    container.invalidate(shelfDetailsProvider);
    await settle(tester);
    expect(container.read(hiddenWorkIdsProvider), isEmpty);
    expect(entry.read().value?.book.title, 'Dune');
    await unmountApp(tester);
  });

  testWidgets("the Library tab's search looks only through the reader's own books", (tester) async {
    final (_, catalog) = await start(tester);
    await tester.tap(find.text('Library').last);
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Search your library'), 'deal');
    await settle(tester);
    expect(find.text("Chapter's Deal"), findsWidgets);
    await tester.enterText(find.widgetWithText(TextField, 'deal'), 'nothing like it');
    await settle(tester);
    expect(find.text("Chapter's Deal"), findsNothing);
    expect(catalog.searchCalls, isEmpty);
    await unmountApp(tester);
  });

  test("a shelf book shows only Chapter's series", () {
    const book = BookSummary(title: 'T', seriesId: 'old', seriesName: 'Old', seriesPosition: 2);
    final none = book.shownAs(const ShelfDetails(workId: 'w', title: 'T'));
    expect((none.seriesId, none.seriesName, none.seriesPosition), (null, null, null));
    final own = book.shownAs(
      const ShelfDetails(
        workId: 'w',
        title: 'T',
        seriesId: 'c',
        seriesName: 'C',
        seriesPosition: 1,
      ),
    );
    expect((own.seriesId, own.seriesName, own.seriesPosition), ('c', 'C', 1));
  });
}
