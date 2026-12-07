import 'package:chapter/app/providers.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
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
    required bool admin,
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

  testWidgets("Home shows Chapter's details for a saved book until switched off", (tester) async {
    final (container, catalog) = await start(tester, admin: true);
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

    catalog.shelf = const {};
    container.invalidate(shelfDetailsProvider);
    await settle(tester);
    expect(find.text('Old Deal'), findsWidgets);
    expect(covers(tester), isNot(contains(_new)));
    await unmountApp(tester);
  });

  testWidgets('a reader who is no admin sees what their library saved', (tester) async {
    await start(tester, admin: false);
    expect(find.text('Old Deal'), findsWidgets);
    expect(find.text("Chapter's Deal"), findsNothing);
    await unmountApp(tester);
  });
}
