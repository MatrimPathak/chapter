import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/error/result.dart';
import 'package:chapter/core/sync/lww_store.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/core/utils/id_generator.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/catalog/presentation/cover_palette.dart';
import 'package:chapter/features/goals/data/lww_goal_repository.dart';
import 'package:chapter/features/goals/domain/goal.dart';
import 'package:chapter/features/goals/presentation/goals_screen.dart';
import 'package:chapter/features/library/data/lww_library_repository.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/progress/domain/reading_position.dart';
import 'package:chapter/features/series_progress/presentation/series_progress_section.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

const _hc = CatalogProvider.hardcover;

WorkSummary _work(String id, String title, {String? cover, int? year}) => WorkSummary(
  id: id,
  ref: ProviderRef(provider: _hc, externalId: id),
  title: title,
  authors: const ['Ann Author'],
  coverUrl: cover,
  firstPublishedYear: year,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Adds [books] (work id → status, summary) and opens Home.
  Future<void> launch(
    WidgetTester tester,
    Map<String, (ReadingStatus, BookSummary)> books, {
    FakeCatalogRepository? catalog,
    CoverSchemeLoader? coverLoader,
    Future<void> Function(LwwLibraryRepository repo)? setup,
    Future<void> Function(LwwGoalRepository goals)? goals,
  }) async {
    tester.view
      ..physicalSize = const Size(1080, 5000)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final clock = FakeClock(DateTime(2026, 12, 2, 9));
    final store = LwwStore(db: db, clock: clock, ids: const UuidV7Generator());
    final repo = LwwLibraryRepository(
      store: store,
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: FakeAuthRepository.testUser.uid,
      onLocalWrite: () {},
    );
    for (final MapEntry(key: id, value: (status, book)) in books.entries) {
      await repo.add(workId: id, book: book, status: status);
    }
    await setup?.call(repo);
    await goals?.call(
      LwwGoalRepository(
        store: store,
        clock: clock,
        ids: const UuidV7Generator(),
        uid: FakeAuthRepository.testUser.uid,
        onLocalWrite: () {},
      ),
    );
    await pumpChapterApp(
      tester,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
      extraOverrides: [
        seriesRetryDelaysProvider.overrideWithValue(const [Duration.zero, Duration.zero]),
      ],
      catalog: catalog ?? FakeCatalogRepository(),
      coverLoader: coverLoader,
      clock: clock,
      database: db,
    );
    await tester.scrollUntilVisible(find.text('Start reading'), 200);
    await tester.ensureVisible(find.text('Start reading'));
    await settle(tester);
    await tester.tap(find.text('Start reading'));
    await settle(tester);
  }

  BookSummary saga(int n) =>
      BookSummary(title: 'Saga $n', seriesId: 's', seriesName: 'Saga', seriesPosition: n * 1.0);

  testWidgets('Continue your series shows the book after the one being read', (tester) async {
    await launch(
      tester,
      {
        'b1': (ReadingStatus.read, saga(1)),
        'b2': (ReadingStatus.reading, saga(2)),
        'other': (ReadingStatus.wantToRead, const BookSummary(title: 'Unrelated')),
      },
      catalog: FakeCatalogRepository()
        ..series = CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [
            for (var i = 1; i <= 4; i++)
              SeriesEntry(work: _work('b$i', 'Saga $i'), position: i * 1.0, isPrimary: true),
          ],
          primaryCount: 4,
        ),
    );
    expect(find.text('Up next'), findsNothing);
    final row = find.byKey(const Key('continue-your-series'));
    await tester.ensureVisible(row);
    expect(find.text('Continue your series'), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('Saga 3')), findsWidgets);
    expect(find.descendant(of: row, matching: find.text('Book 3 · Saga')), findsWidgets);
    // A Want to Read book outside any series isn't "next".
    expect(find.descendant(of: row, matching: find.text('Unrelated')), findsNothing);
    // Book 3 isn't in the library: its card says so, with a "+" icon.
    final card = find.byKey(const ValueKey('next-in-series-s'));
    expect(find.descendant(of: card, matching: find.text('Not in your library')), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byIcon(Icons.add_circle_outline_rounded)),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('Saga 3.*Not in your library')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('Continue your series prefers a later book you own, without the badge', (
    tester,
  ) async {
    await launch(
      tester,
      {
        'b1': (ReadingStatus.read, saga(1)),
        'b2': (ReadingStatus.reading, saga(2)),
        'b4': (ReadingStatus.wantToRead, saga(4)),
      },
      catalog: FakeCatalogRepository()
        ..series = CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [
            for (var i = 1; i <= 4; i++)
              SeriesEntry(work: _work('b$i', 'Saga $i'), position: i * 1.0, isPrimary: true),
          ],
          primaryCount: 4,
        ),
    );
    final row = find.byKey(const Key('continue-your-series'));
    await tester.ensureVisible(row);
    expect(find.descendant(of: row, matching: find.text('Saga 4')), findsWidgets);
    expect(find.descendant(of: row, matching: find.text('Saga 3')), findsNothing);
    expect(find.descendant(of: row, matching: find.text('In your library')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('Not in your library')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('Continue your series leaves out books not released yet', (tester) async {
    await launch(
      tester,
      {'b1': (ReadingStatus.read, saga(1)), 'b2': (ReadingStatus.reading, saga(2))},
      catalog: FakeCatalogRepository()
        ..series = CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [
            for (var i = 1; i <= 4; i++)
              SeriesEntry(
                // Home's clock is 2 Dec 2026: book 3 comes out next year.
                work: _work('b$i', 'Saga $i', year: i == 3 ? 2027 : 2020),
                position: i * 1.0,
                isPrimary: true,
              ),
          ],
          primaryCount: 4,
        ),
    );
    final row = find.byKey(const Key('continue-your-series'));
    await tester.ensureVisible(row);
    expect(find.descendant(of: row, matching: find.text('Saga 3')), findsNothing);
    expect(find.descendant(of: row, matching: find.text('Saga 4')), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('Series progress: next is not coloured as reading, and unreleased is a slot', (
    tester,
  ) async {
    await launch(
      tester,
      {
        'b1': (ReadingStatus.read, saga(1)),
        'b2': (ReadingStatus.wantToRead, saga(2)),
        'b3': (ReadingStatus.wantToRead, saga(3)),
      },
      catalog: FakeCatalogRepository()
        ..series = CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [
            for (var i = 1; i <= 4; i++)
              SeriesEntry(
                // Home's clock is 2 Dec 2026: book 4 comes out next year.
                work: _work('b$i', 'Saga $i', year: i == 4 ? 2027 : 2020),
                position: i * 1.0,
                isPrimary: true,
              ),
          ],
          primaryCount: 4,
        ),
    );
    final card = find.byKey(const ValueKey('series-s'));
    await tester.ensureVisible(card);
    // Book 2 is next and in the library: outlined like book 3, not "reading".
    expect(find.byKey(const ValueKey('segment-2-inLibrary')), findsOneWidget);
    expect(find.byKey(const ValueKey('segment-3-inLibrary')), findsOneWidget);
    expect(find.byKey(const ValueKey('segment-4-unreleased')), findsOneWidget);
    expect(find.text('Next: 2 · Saga 2'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('Series progress says when the next book comes out', (tester) async {
    await launch(
      tester,
      {'b1': (ReadingStatus.read, saga(1))},
      catalog: FakeCatalogRepository()
        ..series = CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [
            SeriesEntry(work: _work('b1', 'Saga 1', year: 2020), position: 1, isPrimary: true),
            SeriesEntry(work: _work('b2', 'Saga 2', year: 2027), position: 2, isPrimary: true),
          ],
          primaryCount: 2,
        ),
    );
    await tester.ensureVisible(find.byKey(const ValueKey('series-s')));
    expect(find.text('Comes out 2027: 2 · Saga 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('segment-2-unreleased')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a series waiting for its next release sorts below one partway through', (
    tester,
  ) async {
    CatalogSeries series(String id, int count, {int? lastYear}) => CatalogSeries(
      id: id,
      name: 'Series $id',
      entries: [
        for (var i = 1; i <= count; i++)
          SeriesEntry(
            work: _work('$id$i', '$id $i', year: i == count ? lastYear ?? 2020 : 2020),
            position: i * 1.0,
            isPrimary: true,
          ),
      ],
      primaryCount: count,
    );
    BookSummary book(String id, int n) => BookSummary(
      title: '$id $n',
      seriesId: id,
      seriesName: 'Series $id',
      seriesPosition: n * 1.0,
    );
    final catalog = FakeCatalogRepository()
      // Caught up: 1 of 1 released read (book 2 out next year).
      ..seriesById['w'] = series('w', 2, lastYear: 2027)
      // Partway: 1 of 4 read.
      ..seriesById['p'] = series('p', 4);
    await launch(tester, {
      'w1': (ReadingStatus.read, book('w', 1)),
      'p1': (ReadingStatus.read, book('p', 1)),
    }, catalog: catalog);
    final partway = find.byKey(const ValueKey('series-p'));
    final waiting = find.byKey(const ValueKey('series-w'));
    await tester.ensureVisible(partway);
    expect(tester.getTopLeft(partway).dy, lessThan(tester.getTopLeft(waiting).dy));
    await unmountApp(tester);
  });

  testWidgets('what to read next comes right after Also in progress', (tester) async {
    await launch(
      tester,
      {
        'b1': (
          ReadingStatus.read,
          const BookSummary(
            title: 'Saga 1',
            authorNames: ['Ann'],
            seriesId: 's',
            seriesName: 'Saga',
            seriesPosition: 1,
          ),
        ),
        'b2': (ReadingStatus.reading, saga(2)),
        'x': (ReadingStatus.reading, const BookSummary(title: 'Other read')),
        'w': (ReadingStatus.wantToRead, const BookSummary(title: 'Waiting', authorNames: ['Ann'])),
      },
      catalog: FakeCatalogRepository()
        ..series = CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [
            for (var i = 1; i <= 3; i++)
              SeriesEntry(work: _work('b$i', 'Saga $i'), position: i * 1.0, isPrimary: true),
          ],
          primaryCount: 3,
        ),
    );
    double top(Key key) => tester.getTopLeft(find.byKey(key)).dy;
    final order = [
      top(const Key('also-reading')),
      top(const Key('continue-your-series')),
      top(const Key('recommended')),
      top(const Key('series-progress')),
    ];
    expect(order, [...order]..sort());
    await unmountApp(tester);
  });

  testWidgets('the This week card has a button to the stats page', (tester) async {
    await launch(
      tester,
      {'b': (ReadingStatus.reading, const BookSummary(title: 'Being read', pageCount: 300))},
      setup: (repo) async {
        await repo.recordProgress('b', const ReadingPosition.page(page: 40));
      },
    );
    final button = find.byKey(const Key('see-stats'));
    expect(
      find.descendant(of: find.byKey(const Key('week-card')), matching: button),
      findsOneWidget,
    );
    expect(find.text('See your stats'), findsOneWidget);
    await tester.ensureVisible(button);
    await settle(tester);
    await tester.tap(button);
    await settle(tester);
    expect(find.text('Insights'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('recommends a Want to Read book from your library, never one from the catalog', (
    tester,
  ) async {
    // The catalog would offer a book you don't have: it must not be used.
    final catalog = FakeCatalogRepository()
      ..onSearch = ((query, field, page) =>
          Result.ok(SearchPage(results: [_work('x', 'Not Mine')])))
      ..trendingPage = SearchPage(results: [_work('t', 'Trending Book')]);
    await launch(tester, {
      'loved': (
        ReadingStatus.read,
        const BookSummary(title: 'Loved Book', authorNames: ['Ann Author'], genres: ['Fantasy']),
      ),
      'waiting': (
        ReadingStatus.wantToRead,
        const BookSummary(title: 'Waiting Book', authorNames: ['Ann Author']),
      ),
    }, catalog: catalog);
    final section = find.byKey(const Key('recommended'));
    await tester.ensureVisible(section);
    expect(find.text('Recommended for you'), findsOneWidget);
    expect(find.descendant(of: section, matching: find.text('Waiting Book')), findsWidgets);
    expect(find.text('Because you like Ann Author'), findsOneWidget);
    // It's in the library already, and its cover says so.
    expect(
      find.descendant(of: section, matching: find.byKey(const ValueKey('book-mark-inLibrary'))),
      findsOneWidget,
    );
    expect(find.text('Not Mine'), findsNothing);
    expect(find.text('Trending Book'), findsNothing);
    expect(catalog.searchCalls, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('no recommendation when no Want to Read book fits your taste', (tester) async {
    await launch(tester, {
      'loved': (ReadingStatus.read, const BookSummary(title: 'Loved Book', authorNames: ['Ann'])),
      'other': (
        ReadingStatus.wantToRead,
        const BookSummary(title: 'Other', authorNames: ['Someone']),
      ),
    });
    expect(find.byKey(const Key('recommended')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('the featured book is wrapped in its cover colours, tinted', (tester) async {
    // Real cover URLs need the image cache's plugins, which tests lack; the
    // colours themselves are tested in cover_palette_test.dart.
    await launch(tester, {'b1': (ReadingStatus.reading, const BookSummary(title: 'Red Book'))});
    final themed = find.byKey(const Key('featured-cover-theme'));
    expect(find.descendant(of: themed, matching: find.text('Red Book')), findsWidgets);
    expect(tester.widget<CoverThemed>(themed).tinted, isTrue);
    await unmountApp(tester);
  });

  testWidgets('goals sit at the bottom of Home, just above the week', (tester) async {
    await launch(
      tester,
      {'r': (ReadingStatus.reading, const BookSummary(title: 'Now Reading', pageCount: 300))},
      setup: (repo) => repo.recordProgress('r', const ReadingPosition.page(page: 30)),
      goals: (goals) => goals.create(
        metric: GoalMetric.books,
        period: GoalPeriod.year,
        start: '2026-01-01',
        end: '2026-12-31',
        target: 12,
      ),
    );
    final goals = find.byKey(const Key('home-goals'));
    final week = find.byKey(const Key('week-card'));
    await tester.ensureVisible(week);
    await settle(tester);
    expect(goals, findsOneWidget);
    expect(week, findsOneWidget);
    final goalsBox = tester.getRect(goals);
    // Below the Continue Reading card, directly above This week.
    expect(goalsBox.top, greaterThan(tester.getRect(find.text('Now Reading').first).bottom));
    expect(goalsBox.bottom, lessThanOrEqualTo(tester.getRect(week).top));
    await unmountApp(tester);
  });

  testWidgets('Continue Reading has the blurred cover only when there is a cover', (tester) async {
    await launch(tester, {
      'r': (ReadingStatus.reading, const BookSummary(title: 'Coverless', pageCount: 300)),
    });
    expect(find.text('Coverless'), findsWidgets);
    expect(find.byKey(const Key('continue-reading-backdrop')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('Continue your series is a sideways row when several series continue', (
    tester,
  ) async {
    CatalogSeries series(String id) => CatalogSeries(
      id: id,
      name: 'Series $id',
      entries: [
        for (var i = 1; i <= 3; i++)
          SeriesEntry(
            work: _work('$id$i', '$id $i', year: 2020),
            position: i * 1.0,
            isPrimary: true,
          ),
      ],
      primaryCount: 3,
    );
    BookSummary book(String id, int n) => BookSummary(
      title: '$id $n',
      seriesId: id,
      seriesName: 'Series $id',
      seriesPosition: n * 1.0,
    );
    final catalog = FakeCatalogRepository()
      ..seriesById['a'] = series('a')
      ..seriesById['b'] = series('b');
    await launch(tester, {
      'a1': (ReadingStatus.read, book('a', 1)),
      'b1': (ReadingStatus.read, book('b', 1)),
    }, catalog: catalog);
    final row = find.byKey(const Key('continue-your-series-row'));
    await tester.ensureVisible(row);
    expect(find.descendant(of: row, matching: find.byType(SingleChildScrollView)), findsOneWidget);
    final a = find.byKey(const ValueKey('next-in-series-a'));
    final b = find.byKey(const ValueKey('next-in-series-b'));
    expect(a, findsOneWidget);
    expect(b, findsOneWidget);
    // Side by side, not stacked.
    expect(tester.getTopLeft(a).dy, tester.getTopLeft(b).dy);
    expect(tester.getTopLeft(a).dx, isNot(tester.getTopLeft(b).dx));
    await unmountApp(tester);
  });

  testWidgets('several goals sit side by side in a swipeable row', (tester) async {
    await launch(
      tester,
      {'r': (ReadingStatus.reading, const BookSummary(title: 'Now Reading', pageCount: 300))},
      setup: (repo) => repo.recordProgress('r', const ReadingPosition.page(page: 30)),
      goals: (goals) async {
        await goals.create(
          metric: GoalMetric.books,
          period: GoalPeriod.year,
          start: '2026-01-01',
          end: '2026-12-31',
          target: 12,
        );
        await goals.create(
          metric: GoalMetric.pages,
          period: GoalPeriod.month,
          start: '2026-12-01',
          end: '2026-12-31',
          target: 500,
        );
      },
    );
    final row = find.byKey(const Key('home-goals'));
    await tester.ensureVisible(row);
    await settle(tester);
    final cards = find.descendant(of: row, matching: find.byType(GoalCard));
    expect(cards, findsNWidgets(2));
    expect(tester.getTopLeft(cards.first).dy, tester.getTopLeft(cards.last).dy);
    expect(find.descendant(of: row, matching: find.byType(SingleChildScrollView)), findsOneWidget);
    await unmountApp(tester);
  });
}
