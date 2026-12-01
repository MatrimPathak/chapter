import 'dart:io';

import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/core/error/result.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

const _us = 'https://covers.test/us.jpg';
const _uk = 'https://covers.test/uk.jpg';

/// The Deal with three covers: its paperback (also on a second edition) and a UK one.
final _work = theDeal.copyWith(
  editions: [
    theDeal.editions.single.copyWith(coverUrl: _us, language: 'eng'),
    CatalogEdition(id: 'e4', workId: theDeal.id, format: 'ebook', coverUrl: _us),
    CatalogEdition(
      id: 'e5',
      workId: theDeal.id,
      format: 'paperback',
      publisher: 'Penguin UK',
      publishedDate: '2022-12-01',
      language: 'eng',
      coverUrl: _uk,
    ),
  ],
);

Future<void> openTheDeal(WidgetTester tester) async {
  await pumpChapterApp(
    tester,
    auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
    catalog: FakeCatalogRepository()
      ..work = _work
      ..onSearch = ((q, _, page) => Result.ok(
        SearchPage(
          results: [summary('The Deal', ext: 'OL42430111W')],
          page: page,
        ),
      )),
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

String? pageCover(WidgetTester tester) => tester
    .widget<BookCover>(find.byWidgetPredicate((w) => w is BookCover && w.width == 176))
    .imageUrl;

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
  setUp(() {
    final dir = Directory.systemTemp.createTempSync('covers');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Paths(dir.path);
  });

  testWidgets('a book not in the library offers no cover choice', (tester) async {
    await openTheDeal(tester);
    expect(find.byKey(const Key('book-change-cover')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('the reader picks the cover that matches their copy and it sticks', (tester) async {
    await openTheDeal(tester);
    await tester.tap(find.text('Add to library'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('add-edition-e1')));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('add-confirm')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('add-confirm')));
    await settle(tester);
    expect(pageCover(tester), _us);

    await tester.tap(find.byKey(const Key('book-change-cover')));
    await settle(tester);
    expect(find.text('Choose a cover'), findsOneWidget);
    // One tile per distinct cover: the shared US one once, then the UK one.
    expect(find.byKey(const ValueKey('cover-e1')), findsOneWidget);
    expect(find.byKey(const ValueKey('cover-e4')), findsNothing);
    expect(find.byKey(const ValueKey('cover-e5')), findsOneWidget);
    expect(find.textContaining('Penguin UK · 2022 · ENG'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('cover-e5')));
    await settle(tester);
    expect(find.text('Cover updated.'), findsOneWidget);
    expect(pageCover(tester), _uk);
    // The sheet now marks it as the current cover.
    await tester.tap(find.byKey(const Key('book-change-cover')));
    await settle(tester);
    expect(tester.widget<BookChoiceCard>(find.byKey(const ValueKey('cover-e5'))).selected, isTrue);
    // Close the sheet and let the confirmation's timer run out.
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);
    await unmountApp(tester);
  });
}
