import 'package:chapter/core/error/failure.dart';
import 'package:chapter/core/error/result.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

const _kindle = CatalogEdition(id: 'e3', workId: 'w', format: 'kindle', publisher: 'Piatkus');
const _noIsbn = CatalogEdition(id: 'e2', workId: 'w', format: 'hardcover', publisher: 'Nobody');

/// Searches for [query] and opens the first result, The Deal.
Future<FakeCatalogRepository> searchAndOpen(
  WidgetTester tester,
  String query, {
  bool found = true,
}) async {
  final repo = FakeCatalogRepository()
    ..work = theDeal.copyWith(editions: [...theDeal.editions, _noIsbn, _kindle])
    ..onSearch = ((q, _, page) => Result.ok(
      SearchPage(
        results: [if (found) summary('The Deal', ext: 'OL42430111W')],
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
  await tester.enterText(find.byType(TextField), query);
  await settle(tester);
  if (found) {
    await tester.tap(find.text('The Deal').last);
    await settle(tester);
  }
  return repo;
}

Future<void> openAddSheet(WidgetTester tester) async {
  await tester.tap(find.text('Add to library'));
  await settle(tester);
}

Future<void> confirmAdd(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('add-confirm')));
  await settle(tester);
  await tester.tap(find.byKey(const Key('add-confirm')));
  await settle(tester);
}

bool addEnabled(WidgetTester tester) =>
    tester
        .widget<FilledButton>(
          find.descendant(
            of: find.byKey(const Key('add-confirm')),
            matching: find.byType(FilledButton),
          ),
        )
        .onPressed !=
    null;

Future<void> typeIsbn(WidgetTester tester, String isbn) async {
  await tester.ensureVisible(find.byKey(const Key('add-type-isbn')));
  await tester.tap(find.byKey(const Key('add-type-isbn')));
  await settle(tester);
  await tester.enterText(find.byType(TextField).last, isbn);
  await tester.tap(find.text('Look up'));
  await settle(tester);
}

void main() {
  testWidgets('adding from search waits for the reader to pick an edition by its ISBN', (
    tester,
  ) async {
    await searchAndOpen(tester, 'the deal');
    await openAddSheet(tester);

    expect(find.text('Which edition do you have?'), findsOneWidget);
    expect(addEnabled(tester), isFalse);
    // The whole ISBN, on its own line.
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('edition-isbn-e1'))).data,
      '9780349440842',
    );
    // A print edition without an ISBN can't be told apart, so it isn't offered;
    // a Kindle edition has none to give.
    expect(find.byKey(const ValueKey('add-edition-e2')), findsNothing);
    expect(find.byKey(const ValueKey('add-edition-e3')), findsOneWidget);
    expect(find.textContaining('No ISBN'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('add-edition-e1')));
    await settle(tester);
    expect(addEnabled(tester), isTrue);
    await confirmAdd(tester);
    expect(find.text('Added to Want to Read'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('a typed ISBN the catalog lacks is saved as the reader own edition', (tester) async {
    final repo = await searchAndOpen(tester, 'the deal');
    repo.onLookup = (_) => const Result.err(NotFoundFailure('none'));
    await openAddSheet(tester);
    await typeIsbn(tester, '978-0-00-000000-2');

    expect(find.byKey(const ValueKey('add-edition-isbn-9780000000002')), findsOneWidget);
    // Typed off the copy in hand: owned.
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
    expect(find.byKey(const Key('add-own-pages')), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Hardcover'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Hardcover'));
    await tester.enterText(find.byKey(const Key('add-own-pages')), '412');
    await settle(tester);
    expect(addEnabled(tester), isTrue);
    await confirmAdd(tester);
    expect(find.text('Added to Want to Read'), findsWidgets);

    // The book page now describes that copy.
    await tester.scrollUntilVisible(find.text('9780000000002'), 200);
    expect(find.text('9780000000002'), findsOneWidget);
    expect(find.textContaining('412 pages'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('a typed ISBN that belongs to another book is refused', (tester) async {
    final repo = await searchAndOpen(tester, 'the deal');
    repo.onLookup = (_) => Result.ok(
      WorkLookup(
        work: theDeal.copyWith(id: 'other', title: 'Another Book'),
      ),
    );
    await openAddSheet(tester);
    await typeIsbn(tester, '9780000000002');

    expect(find.text('ISBN 9780000000002 is for Another Book, not this book.'), findsOneWidget);
    expect(addEnabled(tester), isFalse);

    // A refused ISBN changes nothing: pick an edition, refuse another ISBN,
    // and it stays as it was, not owned.
    await tester.tap(find.byKey(const ValueKey('add-edition-e1')));
    await settle(tester);
    await typeIsbn(tester, '9780000000002');
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isFalse);
    expect(addEnabled(tester), isTrue);
    await unmountApp(tester);
  });

  testWidgets('searching by ISBN adds exactly that edition', (tester) async {
    await searchAndOpen(tester, '9780349440842');
    await openAddSheet(tester);

    expect(find.text('Your edition'), findsOneWidget);
    expect(find.byKey(const Key('add-type-isbn')), findsNothing);
    expect(find.byKey(const ValueKey('add-edition-e3')), findsNothing);
    expect(addEnabled(tester), isTrue);
    await confirmAdd(tester);
    expect(find.text('Added to Want to Read'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('an ISBN nobody knows can be added by hand from search', (tester) async {
    await searchAndOpen(tester, '9780000000002', found: false);
    await tester.tap(find.text('Add ISBN 9780000000002 yourself'));
    await settle(tester);

    await tester.ensureVisible(find.byKey(const Key('manual-save')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('manual-save')));
    await settle(tester);
    expect(find.text('A title is needed.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('manual-title')), 'Garden Zine');
    await tester.enterText(find.byKey(const Key('manual-author')), 'Ana Moss');
    await tester.enterText(find.byKey(const Key('manual-pages')), '40');
    await tester.ensureVisible(find.byKey(const Key('manual-save')));
    await tester.tap(find.byKey(const Key('manual-save')));
    await settle(tester);

    expect(find.text('Added to Want to Read'), findsWidgets);
    // Its own book page, built from the library.
    expect(find.text('Garden Zine'), findsWidgets);
    expect(find.text('Ana Moss'), findsWidgets);
    // The search box behind still holds the ISBN, so look at the last match.
    await tester.ensureVisible(find.text('9780000000002').last);
    expect(find.text('9780000000002'), findsWidgets);
    await unmountApp(tester);
  });
}
