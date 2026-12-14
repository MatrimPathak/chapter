import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/sync/lww_store.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/core/utils/id_generator.dart';
import 'package:chapter/features/catalog/presentation/book_detail_screen.dart';
import 'package:chapter/features/home_widget/application/home_widget_providers.dart';
import 'package:chapter/features/home_widget/application/widget_actions.dart';
import 'package:chapter/features/home_widget/application/widget_link.dart';
import 'package:chapter/features/home_widget/domain/widget_snapshot.dart';
import 'package:chapter/features/home_widget/presentation/widget_link_listener.dart';
import 'package:chapter/features/library/data/lww_library_repository.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_screen.dart';
import 'package:chapter/features/progress/domain/reading_position.dart';
import 'package:chapter/features/reading/application/session_service.dart';
import 'package:chapter/features/reading/data/drift_active_session_store.dart';
import 'package:chapter/features/reading/presentation/session_screen.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';
import '../../helpers/fake_session_ports.dart';
import '../../helpers/fake_widget_store.dart';
import '../../helpers/test_app.dart';

/// The widget snapshot written by the running app (docs/10 §5), with the
/// native side replaced by an in-memory store.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakeWidgetStore store;
  late FakeCoverLoader covers;
  late FakeClock clock;

  setUp(() async {
    resetWidgetLaunchLink();
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    store = FakeWidgetStore();
    covers = FakeCoverLoader();
    clock = FakeClock(DateTime(2026, 12, 13, 9));
    final repo = LwwLibraryRepository(
      store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: FakeAuthRepository.testUser.uid,
      onLocalWrite: () {},
    );
    await repo.add(
      workId: theDeal.id,
      book: const BookSummary(
        title: 'The Deal',
        authorNames: ['Elle Kennedy'],
        pageCount: 374,
        coverUrl: 'https://covers/the-deal.jpg',
      ),
      status: ReadingStatus.reading,
      edition: UserEdition(
        editionId: 'e1',
        workId: theDeal.id,
        format: 'paperback',
        pageCount: 374,
      ),
    );
    await repo.recordProgress(theDeal.id, const ReadingPosition.page(page: 100));
  });

  Future<FakeAuthRepository> launch(WidgetTester tester, {FakeWidgetLinks? links}) async {
    final auth = await pumpChapterApp(
      tester,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
      catalog: FakeCatalogRepository(),
      clock: clock,
      database: db,
      extraOverrides: [
        widgetSnapshotStoreProvider.overrideWithValue(store),
        coverLoaderProvider.overrideWithValue(covers),
        widgetLinkSourceProvider.overrideWithValue(links ?? FakeWidgetLinks()),
      ],
    );
    addTearDown(() => unmountApp(tester));
    await tester.tap(find.text('Start reading')); // onboarding
    await settle(tester);
    await written(tester);
    return auth;
  }

  testWidgets('the book being read reaches the widget, with its cover', (tester) async {
    await launch(tester);
    final reading = (store.snapshot!['reading']! as List).cast<Map<String, Object?>>();
    expect(reading.single['title'], 'The Deal');
    expect(reading.single['author'], 'Elle Kennedy');
    expect(reading.single['progressLabel'], 'p. 100 of 374 · 27%');
    final key = coverKeyFor('https://covers/the-deal.jpg');
    expect(reading.single['coverKey'], key);
    expect(store.covers.keys, contains(key));
    final shelves = (store.snapshot!['shelves']! as List).cast<Map<String, Object?>>();
    expect(shelves.first['name'], 'Favourites');
    await unmountApp(tester);
  });

  testWidgets('signing out deletes the snapshot and covers', (tester) async {
    final auth = await launch(tester);
    expect(store.snapshotJson, isNotNull);
    await tester.runAsync(auth.signOut);
    await settle(tester);
    await written(tester);
    expect(store.snapshotJson, isNull);
    expect(store.covers, isEmpty);
    expect(store.clears, greaterThanOrEqualTo(1));
    await unmountApp(tester);
  });

  testWidgets('a widget tap opens the book; a launch link opens its tab', (tester) async {
    final links = FakeWidgetLinks(launch: WidgetLink.library);
    addTearDown(links.dispose);
    await launch(tester, links: links);
    expect(find.byType(LibraryScreen), findsOneWidget);

    links.tap(WidgetLink.book(theDeal.id));
    await settle(tester);
    expect(find.byType(BookDetailScreen), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets("a widget's Read starts the timer for that book", (tester) async {
    final links = FakeWidgetLinks();
    addTearDown(links.dispose);
    await launch(tester, links: links);
    links.tap(WidgetLink.read(theDeal.id));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1)); // the page transition
    await settle(tester);
    expect(find.byType(SessionScreen), findsOneWidget);
    expect(find.text('30:00'), findsOneWidget, reason: 'the default timer length');

    // Read again while it runs: the same session, not a second one.
    links.tap(WidgetLink.read(theDeal.id));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.byType(SessionScreen, skipOffstage: false), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('AC-T4: a session the widget starts, pauses and stops shows in the open app', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('30:00 remaining'), findsNothing);

    // The widget's background engine writes the same session row.
    SessionService widget() => SessionService(
      store: DriftActiveSessionStore(db, clock),
      library: LwwLibraryRepository(
        store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
        db: db,
        clock: clock,
        ids: const UuidV7Generator(),
        uid: FakeAuthRepository.testUser.uid,
        onLocalWrite: () {},
      ),
      notifications: FakeSessionNotifications(),
      focus: FakeFocusMode(),
      clock: clock,
      ids: const UuidV7Generator(),
    );
    Future<void> tap(WidgetAction action) async {
      await tester.runAsync(
        () => runWidgetAction(
          action,
          service: widget(),
          planned: const Duration(minutes: 30),
          focusWanted: () async => false,
        ),
      );
      await settle(tester);
    }

    await tap(WidgetAction(WidgetActionKind.start, theDeal.id));
    expect(find.text('30:00 remaining'), findsOneWidget, reason: "the app's session bar");
    expect(store.snapshot!['session'], isNotNull, reason: "the app's snapshot follows");

    await tap(const WidgetAction(WidgetActionKind.pause));
    expect(find.text('Paused'), findsOneWidget);

    await tap(const WidgetAction(WidgetActionKind.stop));
    expect(find.text('Session summary'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('an unknown link opens Home', (tester) async {
    final links = FakeWidgetLinks(launch: Uri.parse('chapter://delete-account'));
    addTearDown(links.dispose);
    await launch(tester, links: links);
    expect(find.text('Continue reading'), findsOneWidget);
    await unmountApp(tester);
  });
}

/// Lets the publisher's half-second quiet period pass and its write finish.
Future<void> written(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await settle(tester);
}
