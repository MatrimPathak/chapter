import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/sync/lww_store.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/core/utils/id_generator.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/data/lww_library_repository.dart';
import 'package:chapter/features/library/domain/library_models.dart';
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

  Future<void> launch(WidgetTester tester, Map<String, ReadingStatus> books) async {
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
          seriesPosition: n * 1.0,
        ),
        status: status,
      );
    }
    await pumpChapterApp(
      tester,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
      catalog: FakeCatalogRepository()
        ..series = CatalogSeries(
          id: 's',
          name: 'Saga',
          entries: [for (var i = 1; i <= 4; i++) book('b$i', i)],
          primaryCount: 4,
        ),
      clock: clock,
      database: db,
    );
    await tester.scrollUntilVisible(find.text('Start reading'), 200);
    await tester.ensureVisible(find.text('Start reading'));
    await settle(tester);
    await tester.tap(find.text('Start reading'));
    await settle(tester);
  }

  testWidgets('Home shows a series read in order, with what\'s next', (tester) async {
    await launch(tester, {'b1': ReadingStatus.read, 'b2': ReadingStatus.wantToRead});
    expect(find.byKey(const Key('series-progress')), findsOneWidget);
    expect(find.text('Saga'), findsOneWidget);
    expect(find.text('1 of 4 read · 1 more in your library'), findsOneWidget);
    expect(find.text('Next: 2 · Saga 2'), findsOneWidget);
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
    await unmountApp(tester);
  });
}
