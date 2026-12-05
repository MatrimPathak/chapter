import 'dart:io';

import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/core/error/result.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/catalog/presentation/cover_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

Future<FakeCatalogRepository> openSearch(
  WidgetTester tester, {
  FakeCatalogRepository? repo,
  CoverSchemeLoader? coverLoader,
}) async {
  final catalog = repo ?? FakeCatalogRepository();
  await pumpChapterApp(
    tester,
    auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
    catalog: catalog,
    coverLoader: coverLoader,
  );
  await tester.tap(find.text('Start reading'));
  await settle(tester);
  await tester.tap(find.byKey(const Key('open-search')).first);
  await settle(tester);
  return catalog;
}

void main() {
  testWidgets('idle search shows trending books and recent searches', (tester) async {
    final repo = FakeCatalogRepository()
      ..trendingPage = SearchPage(results: [summary('Atomic Habits', ext: 'OL9W')])
      ..recents.add('the deal');
    await openSearch(tester, repo: repo);
    expect(find.text('Popular this week'), findsOneWidget);
    expect(find.text('Atomic Habits'), findsWidgets);
    expect(find.text('the deal'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('typing searches, results open the book, the author link opens the author', (
    tester,
  ) async {
    final repo = FakeCatalogRepository()
      ..onSearch = ((q, _, page) => Result.ok(
        SearchPage(
          results: [summary('The Deal', ext: 'OL42430111W', year: 2015)],
          page: page,
        ),
      ))
      ..author = const CatalogAuthor(
        id: '01a1a6e7-0000-7000-8000-000000000001',
        name: 'Elle Kennedy',
        bio: 'Elle Kennedy is a New York Times bestselling author.',
      );
    await openSearch(tester, repo: repo);

    await tester.enterText(find.byType(TextField), 'the deal');
    await settle(tester);
    expect(repo.searchCalls.single.$1, 'the deal');
    expect(find.text('2015'), findsOneWidget);

    await tester.tap(find.text('The Deal').last);
    await settle(tester);
    // An English subtitle on an English book is shown.
    expect(find.text('The international sensation'), findsOneWidget);
    expect(find.text('Book 1 of Off-Campus'), findsOneWidget);
    expect(find.text('374 pages · 2015'), findsOneWidget);
    expect(find.text('Add to library'), findsOneWidget);

    // The author link (the monogram cover also renders the name).
    await tester.tap(find.widgetWithText(InkWell, 'Elle Kennedy').last);
    await settle(tester);
    expect(find.textContaining('New York Times bestselling'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets("the author page takes its colours from the author's photo", (tester) async {
    // The photo is cached on disk; give the cache a temporary folder.
    final dir = Directory.systemTemp.createTempSync('photos');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Paths(dir.path);
    final red = ColorScheme.fromSeed(
      seedColor: const Color(0xFFB3261E),
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final asked = <String>[];
    final repo = FakeCatalogRepository()
      ..onSearch = ((q, _, page) => Result.ok(
        SearchPage(
          results: [summary('The Deal', ext: 'OL42430111W', year: 2015)],
          page: page,
        ),
      ))
      ..author = const CatalogAuthor(
        id: '01a1a6e7-0000-7000-8000-000000000001',
        name: 'Elle Kennedy',
        photoUrl: 'https://photos.example/elle.jpg',
      );
    await openSearch(
      tester,
      repo: repo,
      coverLoader: (url, _) async {
        asked.add(url);
        return url == 'https://photos.example/elle.jpg' ? red : null;
      },
    );
    await tester.enterText(find.byType(TextField), 'the deal');
    await settle(tester);
    await tester.tap(find.text('The Deal').last);
    await settle(tester);
    await tester.tap(find.widgetWithText(InkWell, 'Elle Kennedy').last);
    await settle(tester);

    expect(asked, contains('https://photos.example/elle.jpg'));
    final name = find.text('Elle Kennedy').last;
    expect(Theme.of(tester.element(name)).colorScheme.primary, red.primary);
    await unmountApp(tester);
  });

  testWidgets('an author without a photo keeps the app colours', (tester) async {
    final repo = FakeCatalogRepository()
      ..onSearch = ((q, _, page) => Result.ok(
        SearchPage(
          results: [summary('The Deal', ext: 'OL42430111W', year: 2015)],
          page: page,
        ),
      ))
      ..author = const CatalogAuthor(
        id: '01a1a6e7-0000-7000-8000-000000000001',
        name: 'Elle Kennedy',
        bio: 'Writes romance.',
      );
    await openSearch(tester, repo: repo);
    await tester.enterText(find.byType(TextField), 'the deal');
    await settle(tester);
    await tester.tap(find.text('The Deal').last);
    await settle(tester);
    await tester.tap(find.widgetWithText(InkWell, 'Elle Kennedy').last);
    await settle(tester);
    final bio = find.text('Writes romance.');
    expect(Theme.of(tester.element(bio)).colorScheme.primary, ChapterColors.light.accent);
    await unmountApp(tester);
  });

  testWidgets('no results shows an empty state with a scan shortcut', (tester) async {
    final repo = FakeCatalogRepository()..onSearch = (_, _, _) => const Result.ok(SearchPage());
    await openSearch(tester, repo: repo);
    await tester.enterText(find.byType(TextField), 'zzzz unknown');
    await settle(tester);
    expect(find.text('No books found'), findsOneWidget);
    expect(find.text('Scan a barcode'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('a catalog that did not answer is not shown as "no books"', (tester) async {
    final repo = FakeCatalogRepository()
      ..onSearch = (_, _, _) => const Result.ok(SearchPage(degraded: true));
    await openSearch(tester, repo: repo);
    // An ISBN: must not be offered for adding by hand while Hardcover is down.
    await tester.enterText(find.byType(TextField), '9780349440842');
    await settle(tester);
    expect(find.text("Couldn't reach the book catalog. Try again in a moment."), findsOneWidget);
    expect(find.text('No books found'), findsNothing);
    expect(find.textContaining('by hand'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('offline cached results show the offline banner', (tester) async {
    final repo = FakeCatalogRepository()
      ..onSearch = (_, _, _) =>
          Result.ok(SearchPage(results: [summary('The Deal', id: 'x')], fromCache: true));
    await openSearch(tester, repo: repo);
    await tester.enterText(find.byType(TextField), 'deal');
    await settle(tester);
    expect(find.text('Showing saved results. Connect to search all books.'), findsOneWidget);
    await unmountApp(tester);
  });

  Future<void> openSeries(
    WidgetTester tester,
    CatalogSeries series, {
    CoverSchemeLoader? coverLoader,
  }) async {
    // Tall enough for the whole series list to be built at once.
    tester.view
      ..physicalSize = const Size(1080, 8000)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final repo = FakeCatalogRepository()
      ..onSearch = ((_, _, page) =>
          Result.ok(SearchPage(results: [summary('The Deal')], page: page)))
      ..series = series;
    await openSearch(tester, repo: repo, coverLoader: coverLoader);
    await tester.enterText(find.byType(TextField), 'deal');
    await settle(tester);
    await tester.tap(find.text('The Deal').last);
    await settle(tester);
    await tester.tap(find.text('Book 1 of Off-Campus'));
    await settle(tester);
  }

  // The book page underneath has its own series strip: the series page's
  // labels are the last built.
  double top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text).last).dy;

  testWidgets("series screen takes its colours from book 1's cover", (tester) async {
    // Covers are cached on disk; give the cache a temporary folder.
    final dir = Directory.systemTemp.createTempSync('covers');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Paths(dir.path);
    final red = ColorScheme.fromSeed(
      seedColor: const Color(0xFFB3261E),
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    WorkSummary book(String title, String ext, String cover) => WorkSummary(
      ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: ext),
      title: title,
      authors: const ['Elle Kennedy'],
      coverUrl: cover,
    );
    await openSeries(
      tester,
      CatalogSeries(
        id: '01a1a6e7-0000-7000-8000-000000000009',
        name: 'Off-Campus',
        primaryCount: 2,
        entries: [
          // A novella listed first doesn't set the colours: book 1 does.
          SeriesEntry(
            work: book('The Prequel', 'p', 'https://covers.test/prequel.jpg'),
            position: 0.5,
            positionLabel: '0.5',
          ),
          SeriesEntry(
            work: book('The Deal', 'a', 'https://covers.test/deal.jpg'),
            position: 1,
            positionLabel: '1',
            isPrimary: true,
          ),
          SeriesEntry(
            work: book('The Mistake', 'c', 'https://covers.test/mistake.jpg'),
            position: 2,
            positionLabel: '2',
            isPrimary: true,
          ),
        ],
      ),
      coverLoader: (url, _) async => url == 'https://covers.test/deal.jpg' ? red : null,
    );
    final heading = find.text('Reading order').last;
    expect(Theme.of(tester.element(heading)).colorScheme.primary, red.primary);
    await unmountApp(tester);
  });

  testWidgets('series screen lists books in reading order, extras after', (tester) async {
    await openSeries(
      tester,
      CatalogSeries(
        id: '01a1a6e7-0000-7000-8000-000000000009',
        name: 'Off-Campus',
        primaryCount: 2,
        entries: [
          SeriesEntry(
            work: summary('The Deal', ext: 'a'),
            position: 1,
            positionLabel: '1',
            isPrimary: true,
          ),
          SeriesEntry(
            work: summary('Bonus Scenes', ext: 'b'),
            position: 1.5,
            positionLabel: '1.5',
          ),
          SeriesEntry(
            work: summary('The Mistake', ext: 'c'),
            position: 2,
            positionLabel: '2',
            isPrimary: true,
          ),
        ],
      ),
    );

    expect(find.text('Reading order'), findsOneWidget);
    expect(find.text('2 books'), findsWidgets);
    // Main books in order, then the novellas and extras on their own.
    expect(top(tester, 'Book 1'), lessThan(top(tester, 'Book 2')));
    expect(top(tester, 'Book 2'), lessThan(top(tester, 'Novellas and extras')));
    expect(top(tester, 'Novellas and extras'), lessThan(top(tester, 'Book 1.5')));
    await unmountApp(tester);
  });

  testWidgets('series screen shows the facts, the blurbs and where to start', (tester) async {
    WorkSummary book(String title, String ext, int year, {String? blurb}) => WorkSummary(
      ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: ext),
      title: title,
      authors: const ['Elle Kennedy'],
      firstPublishedYear: year,
      pageCount: 300,
      rating: 4,
      ratingsCount: 10,
      description: blurb,
    );
    await openSeries(
      tester,
      CatalogSeries(
        id: '01a1a6e7-0000-7000-8000-000000000009',
        name: 'Off-Campus',
        description: 'Hockey players at Briar University fall in love.',
        primaryCount: 3,
        isCompleted: false,
        author: 'Elle Kennedy',
        entries: [
          SeriesEntry(
            work: book('The Deal', 'a', 2015, blurb: 'A fake date turns real.'),
            position: 1,
            positionLabel: '1',
            isPrimary: true,
          ),
          SeriesEntry(
            work: book('The Mistake', 'c', 2015),
            position: 2,
            positionLabel: '2',
            isPrimary: true,
          ),
          SeriesEntry(
            work: book('The Next', 'd', 2099),
            position: 3,
            positionLabel: '3',
            isPrimary: true,
          ),
        ],
      ),
    );
    for (final text in [
      'by Elle Kennedy',
      '3 books',
      'Ongoing',
      '900 pages in all',
      '★ 4.0 average',
      'Start with The Deal',
      'About the series',
      'Hockey players at Briar University fall in love.',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    // Years only count books already out.
    expect(find.text('2015'), findsWidgets);
    expect(find.text('A fake date turns real.'), findsOneWidget);
    expect(find.text('2015 · 300 pages · ★ 4.0'), findsWidgets);
    expect(find.text('Coming 2099'), findsOneWidget);
    await unmountApp(tester);
  });
}

class _Paths extends PathProviderPlatform {
  _Paths(this.dir);

  final String dir;

  @override
  Future<String?> getTemporaryPath() async => dir;

  @override
  Future<String?> getApplicationSupportPath() async => dir;
}
