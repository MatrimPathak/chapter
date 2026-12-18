import 'package:chapter/app/providers.dart';
import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/core/error/failure.dart';
import 'package:chapter/core/error/result.dart';
import 'package:chapter/core/sync/lww_store.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/core/utils/id_generator.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/data/lww_library_repository.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/domain/library_repository.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:chapter/features/scanner/presentation/scan_screen.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_catalog.dart';

/// The camera is replaced by a button that "detects" [barcode].
Future<FakeCatalogRepository> pumpScanner(
  WidgetTester tester,
  String barcode, {
  LibraryRepository? library,
  List<Override> overrides = const [],
}) async {
  final repo = FakeCatalogRepository();
  final router = GoRouter(
    initialLocation: '/scan',
    routes: [
      GoRoute(
        path: '/scan',
        builder: (_, _) => ScanScreen(
          cameraBuilder: (context, onDetect) => Center(
            child: TextButton(onPressed: () => onDetect(barcode), child: const Text('fake-detect')),
          ),
        ),
      ),
      GoRoute(
        path: '/book/:key',
        builder: (_, state) => Scaffold(body: Text('BOOK ${state.pathParameters['key']}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(repo),
        if (library == null)
          authRepositoryProvider.overrideWithValue(FakeAuthRepository())
        else ...[
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
          ),
          libraryRepositoryProvider.overrideWithValue(library),
        ],
        ...overrides,
      ],
      child: MaterialApp.router(
        theme: ChapterTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  return repo;
}

void main() {
  testWidgets('a scanned book ISBN shows a confirmation and opens the book', (tester) async {
    await pumpScanner(tester, '9780349440842');
    await tester.tap(find.text('fake-detect'));
    await tester.pumpAndSettle();
    expect(find.text('Found it'), findsOneWidget);
    expect(find.text('The Deal'), findsWidgets);
    expect(find.textContaining('Piatkus'), findsOneWidget);

    await tester.tap(find.text('View book'));
    await tester.pumpAndSettle();
    expect(find.text('BOOK id:${theDeal.id}'), findsOneWidget);
  });

  testWidgets('a book already in the library only offers to open it', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => tester.runAsync(db.close));
    const clock = SystemClock();
    final library = LwwLibraryRepository(
      store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: FakeAuthRepository.testUser.uid,
      onLocalWrite: () {},
    );
    await tester.runAsync(
      () => library.add(
        workId: theDeal.id,
        book: const BookSummary(title: 'The Deal', authorNames: ['Elle Kennedy']),
        status: ReadingStatus.reading,
      ),
    );
    await pumpScanner(tester, '9780349440842', library: library);
    // In the app the router has already loaded who is signed in.
    ProviderScope.containerOf(
      tester.element(find.byType(ScanScreen)),
    ).listen(currentUserIdProvider, (_, _) {});
    await tester.pump();
    await tester.tap(find.text('fake-detect'));
    // The library lookups are real database queries: give them real time.
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('scan-in-library')), findsOneWidget);
    expect(find.byKey(const Key('scan-view')), findsOneWidget);
    expect(find.byKey(const Key('scan-add')), findsNothing);
    expect(find.byKey(const Key('scan-wishlist')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    // Lets the library's closed queries finish (the shelf's stream closes a
    // frame later).
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
  });

  testWidgets('another edition of a shelved book can still be added', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => tester.runAsync(db.close));
    const clock = SystemClock();
    final library = LwwLibraryRepository(
      store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: FakeAuthRepository.testUser.uid,
      onLocalWrite: () {},
    );
    // The reader owns the hardcover; the scan is of the paperback.
    await tester.runAsync(
      () => library.add(
        workId: theDeal.id,
        book: const BookSummary(title: 'The Deal', authorNames: ['Elle Kennedy']),
        status: ReadingStatus.reading,
        edition: UserEdition(
          editionId: 'isbn-9780000000002',
          workId: theDeal.id,
          format: 'hardcover',
          owned: true,
          isbn13: '9780000000002',
        ),
      ),
    );
    await pumpScanner(tester, '9780349440842', library: library);
    ProviderScope.containerOf(
      tester.element(find.byType(ScanScreen)),
    ).listen(currentUserIdProvider, (_, _) {});
    await tester.pump();
    await tester.tap(find.text('fake-detect'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('scan-in-library')), findsNothing);
    expect(find.byKey(const Key('scan-other-edition')), findsOneWidget);
    expect(find.textContaining('Another edition is in your library'), findsOneWidget);
    expect(find.byKey(const Key('scan-add')), findsOneWidget);
    expect(find.byKey(const Key('scan-wishlist')), findsNothing);

    // Adding opens the add sheet for this exact edition.
    await tester.tap(find.byKey(const Key('scan-add')));
    // The add sheet reads the library too: real database time again.
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Add to library'), findsWidgets);
    expect(find.textContaining('9780349440842'), findsWidgets);
    await tester.ensureVisible(find.byKey(const Key('add-confirm')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('add-confirm')));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    final copies = (await tester.runAsync(() => library.watchEditions(theDeal.id).first))!;
    expect(
      {for (final e in copies) e.isbn13: e.owned},
      {'9780000000002': true, '9780349440842': true},
    );
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
  });

  testWidgets('a copy added to a book shelved under an older id is listed with it', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => tester.runAsync(db.close));
    const clock = SystemClock();
    final library = LwwLibraryRepository(
      store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: FakeAuthRepository.testUser.uid,
      onLocalWrite: () {},
    );
    const oldId = 'ol-the-deal';
    await tester.runAsync(
      () => library.add(
        workId: oldId,
        book: const BookSummary(title: 'The Deal', authorNames: ['Elle Kennedy']),
        status: ReadingStatus.reading,
        edition: const UserEdition(
          editionId: 'isbn-9780000000002',
          workId: oldId,
          format: 'hardcover',
          owned: true,
          isbn13: '9780000000002',
        ),
      ),
    );
    // An earlier add filed this copy under the catalogue's id, out of sight.
    await tester.runAsync(
      () => library.setOwned(
        UserEdition(
          editionId: 'e1',
          workId: theDeal.id,
          format: 'paperback',
          isbn13: '9780349440842',
        ),
        owned: true,
      ),
    );
    await pumpScanner(
      tester,
      '9780349440842',
      library: library,
      overrides: [
        shelfAliasesProvider.overrideWithValue({theDeal.id: oldId}),
      ],
    );
    ProviderScope.containerOf(
      tester.element(find.byType(ScanScreen)),
    ).listen(currentUserIdProvider, (_, _) {});
    await tester.pump();
    await tester.tap(find.text('fake-detect'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scan-other-edition')), findsOneWidget);

    await tester.tap(find.byKey(const Key('scan-add')));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.byKey(const Key('add-confirm')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('add-confirm')));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    final copies = (await tester.runAsync(() => library.watchEditions(oldId).first))!;
    expect(
      {for (final e in copies) e.isbn13: e.owned},
      {'9780000000002': true, '9780349440842': true},
    );
    expect((await tester.runAsync(() => library.watchEditions(theDeal.id).first))!, isEmpty);
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
  });

  testWidgets('scanning the edition already on the shelves says so', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => tester.runAsync(db.close));
    const clock = SystemClock();
    final library = LwwLibraryRepository(
      store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: FakeAuthRepository.testUser.uid,
      onLocalWrite: () {},
    );
    await tester.runAsync(
      () => library.add(
        workId: theDeal.id,
        book: const BookSummary(title: 'The Deal', authorNames: ['Elle Kennedy']),
        status: ReadingStatus.reading,
        edition: UserEdition(
          editionId: 'e1',
          workId: theDeal.id,
          format: 'paperback',
          owned: true,
          isbn13: '9780349440842',
        ),
      ),
    );
    await pumpScanner(tester, '9780349440842', library: library);
    ProviderScope.containerOf(
      tester.element(find.byType(ScanScreen)),
    ).listen(currentUserIdProvider, (_, _) {});
    await tester.pump();
    await tester.tap(find.text('fake-detect'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('scan-in-library')), findsOneWidget);
    expect(find.byKey(const Key('scan-add')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
  });

  testWidgets('a non-book barcode is rejected without a lookup', (tester) async {
    final repo = await pumpScanner(tester, '5012345678900');
    var lookups = 0;
    repo.onLookup = (_) {
      lookups++;
      return const Result.err(NotFoundFailure('x'));
    };
    await tester.tap(find.text('fake-detect'));
    await tester.pump();
    expect(find.text("That barcode isn't a book ISBN."), findsOneWidget);
    expect(lookups, 0);
  });

  testWidgets("an ISBN in no catalogue says it isn't in Chapter's catalogue yet", (tester) async {
    final repo = await pumpScanner(tester, '9780000000002');
    repo.onLookup = (_) => const Result.err(NotFoundFailure('none'));
    await tester.tap(find.text('fake-detect'));
    await tester.pumpAndSettle();
    expect(find.text('Not in Chapter’s catalogue yet'), findsOneWidget);
    expect(find.byKey(const Key('scan-not-in-chapter')), findsOneWidget);
    expect(find.byKey(const Key('scan-add')), findsNothing);

    await tester.tap(find.text('Scan another'));
    await tester.pumpAndSettle();
    expect(find.text('fake-detect'), findsOneWidget);
  });

  testWidgets("a provider's book Chapter lacks opens read-only", (tester) async {
    final repo = await pumpScanner(tester, '9780349440842');
    repo.onLookup = (_) =>
        Result.ok(WorkLookup(work: theDeal.copyWith(chapter: ChapterMatch.missing)));
    await tester.tap(find.text('fake-detect'));
    await tester.pumpAndSettle();
    expect(find.text('Found it'), findsOneWidget);
    expect(find.byKey(const Key('not-in-chapter')), findsOneWidget);
    expect(find.byKey(const Key('scan-add')), findsNothing);
    expect(find.byKey(const Key('scan-wishlist')), findsNothing);
    await tester.tap(find.byKey(const Key('scan-view')));
    await tester.pumpAndSettle();
    expect(find.text('BOOK id:${theDeal.id}'), findsOneWidget);
  });

  for (final failure in const <Failure>[NetworkFailure('down'), RateLimitedFailure('busy')]) {
    testWidgets('a busy catalog says so, not "no book" (${failure.runtimeType})', (tester) async {
      final repo = await pumpScanner(tester, '9780349440842');
      repo.onLookup = (_) => Result.err(failure);
      await tester.tap(find.text('fake-detect'));
      await tester.pump();
      expect(find.text("Couldn't reach the book catalog. Try again in a moment."), findsOneWidget);
      expect(find.text('Not in Chapter’s catalogue yet'), findsNothing);
    });
  }

  testWidgets('pick-only scanning ignores the camera while an ISBN is being typed', (tester) async {
    void Function(String)? detect;
    String? picked;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [catalogRepositoryProvider.overrideWithValue(FakeCatalogRepository())],
        child: MaterialApp(
          theme: ChapterTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => picked = await Navigator.of(context).push<String>(
                MaterialPageRoute(
                  builder: (_) => ScanScreen(
                    pickOnly: true,
                    cameraBuilder: (context, onDetect) {
                      detect = onDetect;
                      return const SizedBox.expand();
                    },
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter ISBN instead'));
    await tester.pumpAndSettle();

    // A barcode still in view while the sheet is open changes nothing.
    detect!('9780349440842');
    await tester.pumpAndSettle();
    expect(picked, isNull);
    expect(find.text('Look up'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '0-349-44084-0');
    await tester.tap(find.text('Look up'));
    await tester.pumpAndSettle();
    expect(picked, '9780349440842');
  });

  testWidgets('pick-only scanning returns the ISBN without looking it up', (tester) async {
    final repo = FakeCatalogRepository();
    var lookups = 0;
    repo.onLookup = (_) {
      lookups++;
      return const Result.err(NotFoundFailure('x'));
    };
    String? picked;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(repo),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: MaterialApp(
          theme: ChapterTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => picked = await Navigator.of(context).push<String>(
                MaterialPageRoute(
                  builder: (_) => ScanScreen(
                    pickOnly: true,
                    cameraBuilder: (context, onDetect) => TextButton(
                      onPressed: () => onDetect('9780349440842'),
                      child: const Text('fake-detect'),
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Scan the ISBN'), findsOneWidget);
    await tester.tap(find.text('fake-detect'));
    await tester.pumpAndSettle();
    expect(picked, '9780349440842');
    expect(lookups, 0);
  });

  testWidgets('manual entry validates the ISBN before looking it up', (tester) async {
    await pumpScanner(tester, 'unused');
    await tester.tap(find.text('Enter ISBN instead'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0349440841');
    await tester.tap(find.text('Look up'));
    await tester.pumpAndSettle();
    expect(find.text("That doesn't look like a valid ISBN."), findsOneWidget);

    await tester.enterText(find.byType(TextField), '0-349-44084-0');
    await tester.tap(find.text('Look up'));
    await tester.pumpAndSettle();
    expect(find.text('Found it'), findsOneWidget);
  });

  for (final (name, part, note) in [
    ('a part, with the single volume on the shelf', 1, 'as a single volume'),
    ('the single volume, with a part on the shelf', null, 'in parts'),
  ]) {
    testWidgets('scanning $name says so, and can still be added', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() => tester.runAsync(db.close));
      const clock = SystemClock();
      final library = LwwLibraryRepository(
        store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
        db: db,
        clock: clock,
        ids: const UuidV7Generator(),
        uid: FakeAuthRepository.testUser.uid,
        onLocalWrite: () {},
      );
      // The shelf has it under Chapter's id.
      await tester.runAsync(
        () => library.add(
          workId: 'c-other',
          book: const BookSummary(title: 'The Other'),
        ),
      );
      final repo = await pumpScanner(tester, '9780349440842', library: library);
      final here = BookVersion(workId: theDeal.id, chapterId: theDeal.id, title: 'The Deal');
      const other = BookVersion(workId: 'w-other', chapterId: 'c-other', title: 'The Other');
      repo.onLookup = (_) => Result.ok(
        WorkLookup(
          work: theDeal.copyWith(
            partNumber: part,
            single: part == null ? here : other,
            parts: [(part == null ? other : here).copyWith(number: 1)],
          ),
        ),
      );
      // In the app the router has already loaded who is signed in.
      ProviderScope.containerOf(
        tester.element(find.byType(ScanScreen)),
      ).listen(currentUserIdProvider, (_, _) {});
      await tester.pump();
      await tester.tap(find.text('fake-detect'));
      for (var i = 0; i < 5; i++) {
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      }
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('have-other-version')),
          matching: find.textContaining(note),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('scan-in-library')), findsNothing);
      expect(find.byKey(const Key('scan-add')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
    });
  }
}
