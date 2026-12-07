import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/core/error/result.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

Future<void> openTheDeal(WidgetTester tester) async {
  final repo = FakeCatalogRepository()
    ..onSearch = ((q, _, page) => Result.ok(
      SearchPage(
        results: [summary('The Deal', ext: 'OL42430111W')],
        page: page,
      ),
    ));
  await pumpChapterApp(
    tester,
    auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
    catalog: repo,
  );
  await tester.scrollUntilVisible(find.text('Start reading'), 200);
  await tester.ensureVisible(find.text('Start reading'));
  await tester.pump();
  await tester.tap(find.text('Start reading'));
  await settle(tester);
  await tester.tap(find.byKey(const Key('open-search')).first);
  await settle(tester);
  await tester.enterText(find.byType(TextField), 'the deal');
  await settle(tester);
  await tester.tap(find.text('The Deal').last);
  await settle(tester);
}

/// The sheet's Add button, which can sit below the fold on a small screen.
Future<void> confirmAdd(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('add-confirm')));
  await settle(tester);
  await tester.tap(find.byKey(const Key('add-confirm')));
}

/// Scrolls the book page down until [finder] is built and on screen.
Future<void> revealOnPage(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  await settle(tester);
}

/// Scrolls back up to the shelf button, which the list drops when far off screen.
Future<void> backToShelf(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('status-button')),
    -200,
    scrollable: find.byType(Scrollable).first,
  );
  await settle(tester);
}

void main() {
  testWidgets('add a book, log progress, see it on Home and in the Library', (tester) async {
    await openTheDeal(tester);

    // Add as Reading, owning the paperback.
    await tester.tap(find.text('Add to library'));
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Reading'));
    await tester.tap(find.byKey(const ValueKey('add-edition-e1')));
    await settle(tester);
    await tester.ensureVisible(find.text('I own this edition'));
    await tester.tap(find.text('I own this edition'));
    await settle(tester);
    await confirmAdd(tester);
    await settle(tester);
    expect(find.text('Added to Reading'), findsOneWidget);
    await revealOnPage(tester, find.byKey(const ValueKey('owned-edition-e1')));
    expect(find.byKey(const ValueKey('owned-edition-e1')), findsOneWidget);
    await backToShelf(tester);

    // Duplicate detection: the add button is gone, the shelf is shown.
    expect(find.widgetWithText(OutlinedButton, 'Reading'), findsOneWidget);

    // Log p. 187 of 374.
    await tester.ensureVisible(find.text('Update progress'));
    await settle(tester);
    await tester.tap(find.text('Update progress'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('progress-input')), '187');
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('p. 187 of 374 · 50%'), findsOneWidget);

    // Home: Continue reading.
    await tester.pageBack();
    await settle(tester);
    await tester.pump(const Duration(seconds: 1)); // let the book page finish closing
    await tester.pageBack(); // Search opens above the tabs
    await settle(tester);
    await tester.tap(find.text('Home'));
    await settle(tester);
    expect(find.text('Continue reading'), findsOneWidget);
    expect(find.text('The Deal'), findsWidgets);

    // Library: on the Reading shelf.
    await tester.tap(find.text('Library'));
    await settle(tester);
    expect(find.text('Reading (1)'), findsOneWidget);
    expect(find.text('Want to Read (0)'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('finishing via progress offers Mark as read; remove keeps history', (tester) async {
    await openTheDeal(tester);
    await tester.tap(find.text('Add to library'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('add-edition-e1')));
    await settle(tester);
    await confirmAdd(tester);
    await settle(tester);
    expect(find.text('Added to Want to Read'), findsOneWidget);

    await revealOnPage(tester, find.text('Start reading'));
    // Shelf, Start reading and remove share one line.
    final line = [
      find.byKey(const Key('status-button')),
      find.widgetWithText(FilledButton, 'Start reading'),
      find.byKey(const Key('remove-from-library')),
    ].map(tester.getRect).toList();
    expect(line.map((r) => r.center.dy).toSet(), hasLength(1));
    expect(line.map((r) => r.height).toSet(), hasLength(1));
    await tester.tap(find.text('Start reading'));
    await settle(tester);
    await tester.ensureVisible(find.text('Update progress'));
    await settle(tester);
    await tester.tap(find.text('Update progress'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('progress-input')), '374');
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('That’s the end of the book. Mark it as read?'), findsOneWidget);
    await tester.tap(find.text('Mark as read').last);
    await settle(tester);
    await backToShelf(tester);
    expect(find.widgetWithText(OutlinedButton, 'Read'), findsOneWidget);
    expect(find.text('Read once'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('remove-from-library')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('remove-from-library')));
    await settle(tester);
    await tester.tap(find.text('Remove from library').last);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Add to library'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Add to library'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('library list does not overflow at 2x text size', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openTheDeal(tester);
    // At this text size the button starts below the part of the list that's built.
    await tester.scrollUntilVisible(
      find.text('Add to library'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Add to library'));
    await tester.tap(find.text('Add to library'));
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Reading'));
    await tester.tap(find.byKey(const ValueKey('add-edition-e1')));
    await settle(tester);
    await confirmAdd(tester);
    await settle(tester);
    await tester.pageBack();
    await settle(tester);
    await tester.pump(const Duration(seconds: 1)); // let the book page finish closing
    await tester.pageBack(); // Search opens above the tabs
    await settle(tester);
    await tester.tap(find.text('Library'));
    await settle(tester);
    expect(find.byType(BookListTile), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
}
