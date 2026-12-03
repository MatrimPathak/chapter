import 'dart:io';

import 'package:chapter/app/providers.dart';
import 'package:chapter/core/error/result.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

/// Opens Search, signed in, with a catalog that knows nothing.
Future<void> openSearch(WidgetTester tester) async {
  await pumpChapterApp(
    tester,
    auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
    catalog: FakeCatalogRepository()..onSearch = (_, _, _) => const Result.ok(SearchPage()),
  );
  await tester.scrollUntilVisible(find.text('Start reading'), 200);
  await tester.ensureVisible(find.text('Start reading'));
  await tester.pump();
  await tester.tap(find.text('Start reading'));
  await settle(tester);
  await tester.tap(find.byKey(const Key('open-search')).first);
  await settle(tester);
}

Future<void> type(WidgetTester tester, String key, String text) async {
  final field = find.descendant(
    of: find.byKey(Key('manual-$key')),
    matching: find.byType(TextField),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await settle(tester);
  await tester.tap(find.byKey(key));
  await settle(tester);
}

ProviderContainer container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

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
    final dir = Directory.systemTemp.createTempSync('manual');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Paths(dir.path);
  });

  testWidgets('Search offers adding a book yourself, and every detail is saved', (tester) async {
    await openSearch(tester);
    await tapKey(tester, const Key('search-add-yourself'));
    expect(find.text('Add a book'), findsOneWidget);

    await type(tester, 'title', 'A Court of Thorns and Roses');
    await type(tester, 'subtitle', 'Special edition');
    await type(tester, 'author', 'Sarah J. Maas, Someone Else');
    await type(tester, 'isbn', '978-1-5266-1716-3');
    await tapKey(tester, const ValueKey('manual-format-hardcover'));
    await type(tester, 'pages', '432');
    await type(tester, 'publisher', 'Bloomsbury');
    await type(tester, 'year', '2015');
    await type(tester, 'series', 'A Court of Thorns and Roses');
    await type(tester, 'series-number', '1');
    await type(tester, 'genres', 'Fantasy, Romance');
    await type(tester, 'cover', 'https://covers.test/acotar.jpg');
    await tapKey(tester, const Key('manual-owned'));
    await tapKey(tester, const Key('manual-save'));

    final repo = container(tester).read(libraryRepositoryProvider);
    final entry = (await tester.runAsync(() => repo.watchEntries().first))!.single;
    expect(entry.workId, 'manual-9781526617163');
    expect(entry.status, ReadingStatus.wantToRead);
    expect(entry.book.title, 'A Court of Thorns and Roses');
    expect(entry.book.subtitle, 'Special edition');
    expect(entry.book.authorNames, ['Sarah J. Maas', 'Someone Else']);
    expect(entry.book.pageCount, 432);
    expect(entry.book.seriesName, 'A Court of Thorns and Roses');
    expect(entry.book.seriesPosition, 1);
    expect(entry.book.genres, ['Fantasy', 'Romance']);
    expect(entry.book.firstPublishedYear, 2015);
    expect(entry.book.coverUrl, 'https://covers.test/acotar.jpg');
    final edition = (await tester.runAsync(() => repo.watchEditions(entry.workId).first))!.single;
    expect(edition.editionId, 'isbn-9781526617163');
    expect(edition.isbn13, '9781526617163');
    expect(edition.format, 'hardcover');
    expect(edition.publisher, 'Bloomsbury');
    expect(edition.owned, isFalse);
    // Let the confirmation's and the cover cache's timers (10 s) run out.
    await tester.pump(const Duration(seconds: 11));
    await settle(tester);
    await unmountApp(tester);
  });

  testWidgets('a book without an ISBN gets its own id; an audiobook keeps its length', (
    tester,
  ) async {
    await openSearch(tester);
    await tapKey(tester, const Key('search-add-yourself'));
    await type(tester, 'title', 'Untitled Memoir');
    await tapKey(tester, const ValueKey('manual-format-audiobook'));
    expect(find.byKey(const Key('manual-pages')), findsNothing);
    await type(tester, 'hours', '10');
    await type(tester, 'minutes', '30');
    await tapKey(tester, const Key('manual-save'));

    final repo = container(tester).read(libraryRepositoryProvider);
    final entry = (await tester.runAsync(() => repo.watchEntries().first))!.single;
    expect(entry.workId, startsWith('manual-'));
    expect(entry.workId, isNot('manual-'));
    final edition = (await tester.runAsync(() => repo.watchEditions(entry.workId).first))!.single;
    expect(edition.editionId, startsWith('own-'));
    expect(edition.isbn13, isNull);
    expect(edition.audioDurationSec, 10 * 3600 + 30 * 60);
    expect(edition.pageCount, isNull);
    await unmountApp(tester);
  });

  testWidgets('a bad ISBN or year is refused', (tester) async {
    await openSearch(tester);
    await tapKey(tester, const Key('search-add-yourself'));
    await type(tester, 'title', 'Book');
    await type(tester, 'isbn', '12345');
    await type(tester, 'year', '15');
    await tapKey(tester, const Key('manual-save'));
    expect(find.text("That isn't a valid ISBN-10 or ISBN-13."), findsOneWidget);
    expect(find.text('Use a four-digit year.'), findsOneWidget);
    expect(find.text('Add a book'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    await unmountApp(tester);
  });

  testWidgets('a name search with no results offers adding it yourself', (tester) async {
    await openSearch(tester);
    await tester.enterText(find.byType(TextField), 'a very obscure book');
    await settle(tester);
    expect(find.text('No books found'), findsOneWidget);
    expect(find.text('Add it yourself'), findsOneWidget);
    await unmountApp(tester);
  });
}
