import 'dart:async';

import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/sync/lww_store.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/core/utils/id_generator.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/data/lww_library_repository.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/series_progress/presentation/series_progress_section.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/test_app.dart';

SeriesEntry book(String id, int n) => SeriesEntry(
  work: WorkSummary(
    id: id,
    ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: id),
    title: 'Saga $n',
  ),
  position: n.toDouble(),
  isPrimary: true,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<FakeCatalogRepository> launch(
    WidgetTester tester,
    Map<String, ReadingStatus> books, {
    int total = 4,
    int seriesFailures = 0,
    Completer<void>? seriesGate,
    List<SeriesEntry>? entries,
    Map<String, double?> positions = const {},
    Map<String, ShelfDetails> shelf = const {},
  }) async {
    tester.view
      ..physicalSize = const Size(1080, 4000)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final clock = FakeClock(DateTime(2026, 11, 29, 9));
    final repo = LwwLibraryRepository(
      store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: FakeAuthRepository.testUser.uid,
      onLocalWrite: () {},
    );
    var n = 0;
    for (final MapEntry(key: id, value: status) in books.entries) {
      n++;
      await repo.add(
        workId: id,
        book: BookSummary(
          title: 'Saga $n',
          seriesId: 's',
          seriesName: 'Saga',
          seriesPosition: positions.containsKey(id) ? positions[id] : n * 1.0,
        ),
        status: status,
      );
    }
    final catalog = FakeCatalogRepository();
    await pumpChapterApp(
      tester,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
      extraOverrides: [
        seriesRetryDelaysProvider.overrideWithValue(const [Duration.zero, Duration.zero]),
      ],
      catalog: catalog
        ..seriesFailures = seriesFailures
        ..seriesGate = seriesGate
        ..shelf = shelf
        ..series = CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: entries ?? [for (var i = 1; i <= total; i++) book('b$i', i)],
          primaryCount: total,
        ),
      clock: clock,
      database: db,
    );
    await tester.scrollUntilVisible(find.text('Start reading'), 200);
    await tester.ensureVisible(find.text('Start reading'));
    await settle(tester);
    await tester.tap(find.text('Start reading'));
    await settle(tester);
    return catalog;
  }

  testWidgets('Home shows a series read in order, with what\'s next', (tester) async {
    await launch(tester, {'b1': ReadingStatus.read, 'b2': ReadingStatus.wantToRead});
    expect(find.byKey(const Key('series-progress')), findsOneWidget);
    expect(find.text('Saga'), findsOneWidget);
    expect(find.text('1 of 4 read · 1 more in your library'), findsOneWidget);
    expect(find.text('Next: 2 · Saga 2'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a book that collects a novella counts it, under the id the shelf has it by', (
    tester,
  ) async {
    await launch(
      tester,
      {'b1': ReadingStatus.read, 'b2': ReadingStatus.read, 'hc-find': ReadingStatus.read},
      entries: [
        book('b1', 1),
        book('b2', 2),
        const SeriesEntry(
          work: WorkSummary(
            id: 'n',
            ref: ProviderRef(provider: CatalogProvider.hardcover, externalId: 'n'),
            title: 'A Novella',
          ),
          position: 2.5,
          chapterId: 'n',
          collectedIn: ['find'],
        ),
        book('b3', 3),
      ],
      positions: {'hc-find': null},
      shelf: {
        'hc-find': const ShelfDetails(workId: 'hc-find', chapterId: 'find', title: 'Find Me'),
      },
    );
    expect(find.textContaining('3 of 4 read'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('Home holds Series progress\'s place while the series load', (tester) async {
    final gate = Completer<void>();
    await launch(tester, {
      'b1': ReadingStatus.read,
      'b2': ReadingStatus.wantToRead,
    }, seriesGate: gate);
    expect(find.byKey(const Key('series-progress-loading')), findsOneWidget);
    expect(find.byKey(const Key('series-progress')), findsNothing);
    gate.complete();
    await settle(tester);
    expect(find.byKey(const Key('series-progress-loading')), findsNothing);
    expect(find.byKey(const Key('series-progress')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a series not started yet still shows, with book 1 next', (tester) async {
    await launch(tester, {'b1': ReadingStatus.wantToRead, 'b2': ReadingStatus.wantToRead});
    expect(find.text('Saga'), findsOneWidget);
    expect(find.text('Next: 1 · Saga 1'), findsOneWidget);
    expect(find.text('Did not start: 1'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('View all lists every series, including ones read out of order', (tester) async {
    await launch(tester, {
      'b1': ReadingStatus.wantToRead,
      'b2': ReadingStatus.wantToRead,
      'b3': ReadingStatus.read,
    });
    expect(find.byKey(const Key('series-progress')), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('series-progress')),
        matching: find.text('View all'),
      ),
    );
    await settle(tester);
    expect(find.byKey(const ValueKey('series-group-outOfOrder')), findsOneWidget);
    expect(find.text('Saga'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('4 of 7 read with nothing being read is in progress under View all', (tester) async {
    await launch(tester, {
      'b1': ReadingStatus.read,
      'b2': ReadingStatus.read,
      'b3': ReadingStatus.read,
      'b4': ReadingStatus.read,
    }, total: 7);
    expect(find.text('4 of 7 read · 0 more in your library'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('series-progress')),
        matching: find.text('View all'),
      ),
    );
    await settle(tester);
    expect(find.byKey(const ValueKey('series-group-inProgress')), findsOneWidget);
    expect(find.text('In progress (1)'), findsOneWidget);
    expect(find.text('Next: 5 · Saga 5'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('a series that fails to load at first is retried and still shows', (tester) async {
    await launch(
      tester,
      {'b1': ReadingStatus.read, 'b2': ReadingStatus.read},
      total: 7,
      seriesFailures: 2,
    );
    expect(find.text('2 of 7 read · 0 more in your library'), findsOneWidget);
    expect(find.byKey(const Key('series-unavailable')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('a series that keeps failing is reported with Try again, not dropped', (
    tester,
  ) async {
    await launch(
      tester,
      {'b1': ReadingStatus.read, 'b2': ReadingStatus.read},
      total: 7,
      seriesFailures: 3,
    );
    expect(find.text("Couldn't load 1 series."), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('series-unavailable')),
        matching: find.text('Try again'),
      ),
    );
    await settle(tester);
    expect(find.byKey(const Key('series-unavailable')), findsNothing);
    expect(find.text('2 of 7 read · 0 more in your library'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a finished series is counted, and View all lists it', (tester) async {
    await launch(tester, {
      'b1': ReadingStatus.read,
      'b2': ReadingStatus.read,
      'b3': ReadingStatus.read,
      'b4': ReadingStatus.read,
    });
    expect(find.text('Completed series: 1'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('series-progress')),
        matching: find.text('View all'),
      ),
    );
    await settle(tester);
    expect(find.text('All series'), findsOneWidget);
    expect(find.byKey(const ValueKey('series-group-completed')), findsOneWidget);
    expect(find.text('Saga'), findsWidgets);
    // It can be pulled down to refresh.
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('All series')) + const Offset(0, 200),
    );
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    await gesture.up();
    await settle(tester);
    await unmountApp(tester);
  });

  testWidgets('pulling All series keeps each series till its new copy comes, and waits for it', (
    tester,
  ) async {
    final catalog = await launch(tester, {
      'b1': ReadingStatus.read,
      'b2': ReadingStatus.wantToRead,
    });
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('series-progress')),
        matching: find.text('View all'),
      ),
    );
    await settle(tester);
    expect(find.text('Saga'), findsWidgets);

    // The series is renamed; its new copy is slow to come.
    final gate = Completer<void>();
    catalog
      ..seriesGate = gate
      ..series = catalog.series!.copyWith(name: 'Saga renamed');
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('All series')) + const Offset(0, 200),
    );
    // Far enough to set it off, on this tall screen.
    for (var i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Still the old copy, not a blank page, and the spinner waits.
    expect(find.text('Saga'), findsWidgets);
    expect(find.text('Saga renamed'), findsNothing);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);

    gate.complete();
    await settle(tester);
    expect(find.text('Saga renamed'), findsWidgets);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
    await unmountApp(tester);
  });
}
