import 'dart:io';

import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/error/failure.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/features/catalog/data/catalog_remote.dart';
import 'package:chapter/features/catalog/data/catalog_repository_impl.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../helpers/fake_catalog.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakeCatalogRemote remote;
  late CatalogRepositoryImpl repo;
  final clock = FakeClock(DateTime.utc(2026, 11, 4, 10));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeCatalogRemote();
    repo = CatalogRepositoryImpl(remote: remote, db: db, clock: clock);
  });

  tearDown(() => db.close());

  Map<String, dynamic> pageJson(List<WorkSummary> results, {bool hasMore = false}) => {
    'results': [for (final r in results) r.toJson()..['ref'] = r.ref.toJson()],
    'page': 1,
    'hasMore': hasMore,
    'provider': 'openLibrary',
    'degraded': false,
  };

  test(
    "a saved copy keeps \"not in Chapter's catalogue\", so it stays read-only offline",
    () async {
      Future<ChapterMatch?> open() async =>
          (await repo.getWork(WorkById(theDeal.id))).valueOrNull!.chapter;
      for (final (match, saved) in [
        (ChapterMatch.missing, ChapterMatch.missing),
        (ChapterMatch.own, ChapterMatch.own),
        // Saved before the cache kept "missing": not trusted to be Chapter's.
        (null, ChapterMatch.missing),
      ]) {
        remote.handlers['catalogGetWork'] = (_) => {
          'work': theDeal.copyWith(chapter: match).toJson(),
        };
        expect(await open(), match);
        remote.handlers['catalogGetWork'] = (_) =>
            throw const CatalogRemoteException('unavailable');
        expect(await open(), saved);
      }
    },
  );

  test("Chapter's details are asked for and kept only for showing", () async {
    const id = WorkById('w1');
    final shown = theDeal.copyWith(id: 'w1', chapter: ChapterMatch.own, chapterId: 'c1');
    remote.handlers['catalogGetWork'] = (_) => {'work': shown.toJson()};
    expect((await repo.getWork(id, forDisplay: true)).valueOrNull?.chapterId, 'c1');
    expect(remote.calls.last.$2, {'workId': 'w1', 'chapter': true});
    remote.handlers['catalogGetWork'] = (_) => throw const CatalogRemoteException('unavailable');
    expect((await repo.getWork(id, forDisplay: true)).valueOrNull?.chapterId, 'c1');
    // The edit form must not start from them.
    expect((await repo.getWork(id)).failureOrNull, isA<NetworkFailure>());
    expect(remote.calls.last.$2, {'workId': 'w1'});
  });

  test("the shelf's details come from the server, else the saved copy", () async {
    const w1 = '01a1a6b8-e8a9-70f9-a0f6-1f80859af711';
    const w2 = '01a1a6b8-e8a9-70f9-a0f6-1f80859af712';
    remote.handlers['catalogShelf'] = (_) => {
      'books': [
        {'workId': w1, 'title': 'The Deal', 'seriesPosition': 1},
      ],
      'missing': [w2],
    };
    // A book once added by hand is sent with its title and authors, so the
    // server can match it; any other id Chapter can't have.
    const hand = 'manual-9780000000002';
    const books = {w1: 'e1', w2: null, hand: 'isbn-9780000000002', 'odd id': null};
    final shelf = (await repo.shelfDetails(
      books,
      byHand: {
        hand: (title: 'Dune', authors: ['Frank Herbert']),
      },
    )).valueOrNull!;
    expect(shelf.details[w1]?.title, 'The Deal');
    expect(shelf.missing, {w2, 'odd id'});
    expect(remote.calls.single.$2, {
      'books': [
        {'workId': w1, 'editionId': 'e1'},
        {'workId': w2, 'editionId': null},
        {
          'workId': hand,
          'editionId': 'isbn-9780000000002',
          'title': 'Dune',
          'authors': ['Frank Herbert'],
        },
      ],
    });
    remote.handlers['catalogShelf'] = (_) => throw const CatalogRemoteException('unavailable');
    final offline = (await repo.shelfDetails(books)).valueOrNull!;
    expect(offline.details.keys, [w1]);
    expect(offline.missing, contains(w2));
    // Kept on the device for the next start, before any server call.
    final saved = await repo.savedShelf();
    expect(saved!.details.keys, [w1]);
    expect(saved.missing, {w2});
  });

  test('an older server, which never says what is missing, hides nothing', () async {
    const w1 = '01a1a6b8-e8a9-70f9-a0f6-1f80859af711';
    remote.handlers['catalogShelf'] = (_) => {'books': <Object?>[]};
    final shelf = (await repo.shelfDetails({w1: null, 'manual-1': null})).valueOrNull!;
    expect(shelf.missing, isEmpty);
    expect(
      await CatalogRepositoryImpl(remote: remote, db: db, clock: clock).savedShelf(),
      isNotNull,
    );
  });

  test('imports search Chapter only, and admin forms get the existing record unsaved', () async {
    remote.handlers['catalogSearch'] = (_) => const SearchPage().toJson();
    await repo.search('the deal', chapterOnly: true);
    expect(remote.calls.last.$2, containsPair('chapterOnly', true));
    remote.handlers['catalogGetWork'] = (_) => {'work': theDeal.toJson()};
    await repo.getWork(WorkById(theDeal.id), existing: true);
    expect(remote.calls.last.$2, {'workId': theDeal.id, 'existing': true});
    remote.handlers['catalogGetWork'] = (_) => throw const CatalogRemoteException('unavailable');
    expect((await repo.getWork(WorkById(theDeal.id))).isOk, isFalse);
  });

  test('forgetting lists makes a saved series be asked for again', () async {
    remote.handlers['catalogGetSeries'] = (_) => const CatalogSeries(id: 's1', name: 'S').toJson();
    await repo.getSeries('s1');
    await repo.forgetLists();
    await repo.getSeries('s1');
    expect(remote.calls, hasLength(2));
  });

  group('search', () {
    test('sends normalized query and decodes results', () async {
      remote.handlers['catalogSearch'] = (_) => pageJson([summary('The Deal', year: 2015)]);
      final result = await repo.search('  the   deal ', field: SearchField.title);
      expect(result.valueOrNull?.results.single.title, 'The Deal');
      expect(remote.calls.single.$2, {
        'text': 'the deal',
        'field': 'title',
        'page': 1,
        'pageSize': 20,
      });
    });

    test('rejects queries shorter than two characters without calling the server', () async {
      final result = await repo.search('a');
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(remote.calls, isEmpty);
    });

    test('serves the cached page when offline and marks it fromCache', () async {
      remote.handlers['catalogSearch'] = (_) => pageJson([summary('The Deal')]);
      await repo.search('the deal');
      remote.handlers['catalogSearch'] = (_) => throw const CatalogRemoteException('unavailable');
      final offline = await repo.search('The Deal');
      expect(offline.valueOrNull?.fromCache, isTrue);
      expect(offline.valueOrNull?.results.single.title, 'The Deal');
    });

    test('offline with no cached page searches cached books by title or author', () async {
      remote.handlers['catalogGetWork'] = (_) => {'work': theDeal.toJson(), 'editionId': 'e1'};
      await repo.getWork(const WorkByRef(dealRef));
      remote.handlers['catalogSearch'] = (_) => throw const CatalogRemoteException('unavailable');
      final byAuthor = await repo.search('kennedy');
      expect(byAuthor.valueOrNull?.results.single.id, theDeal.id);
      expect(byAuthor.valueOrNull?.fromCache, isTrue);
    });

    test('maps server error codes to failures', () async {
      for (final (code, type) in [
        ('not-found', NotFoundFailure),
        ('resource-exhausted', RateLimitedFailure),
        ('unauthenticated', UnauthorizedFailure),
        ('internal', UnknownFailure),
      ]) {
        remote.handlers['catalogSearch'] = (_) => throw CatalogRemoteException(code);
        final result = await repo.search('nothing cached $code');
        expect(result.failureOrNull.runtimeType, type, reason: code);
      }
    });
  });

  group('works', () {
    test('caches a work and serves it offline by id and by provider ref', () async {
      remote.handlers['catalogGetWork'] = (_) => {'work': theDeal.toJson(), 'editionId': 'e1'};
      expect((await repo.getWork(const WorkByRef(dealRef))).valueOrNull?.title, 'The Deal');
      remote.handlers['catalogGetWork'] = (_) => throw const CatalogRemoteException('unavailable');
      expect((await repo.getWork(WorkById(theDeal.id))).valueOrNull?.id, theDeal.id);
      expect((await repo.getWork(const WorkByRef(dealRef))).valueOrNull?.id, theDeal.id);
    });

    test('does not mask non-network errors with stale cache', () async {
      remote.handlers['catalogGetWork'] = (_) => {'work': theDeal.toJson(), 'editionId': 'e1'};
      await repo.getWork(WorkById(theDeal.id));
      remote.handlers['catalogGetWork'] = (_) => throw const CatalogRemoteException('not-found');
      expect((await repo.getWork(WorkById(theDeal.id))).failureOrNull, isA<NotFoundFailure>());
    });

    test('a saved copy is served when the catalog budget is used up', () async {
      remote.handlers['catalogGetWork'] = (_) => {'work': theDeal.toJson(), 'editionId': 'e1'};
      await repo.getWork(WorkById(theDeal.id));
      remote.handlers['catalogGetWork'] = (_) =>
          throw const CatalogRemoteException('resource-exhausted');
      expect((await repo.getWork(WorkById(theDeal.id))).valueOrNull?.id, theDeal.id);
    });

    test('an ISBN lookup also caches the work for offline use', () async {
      remote.handlers['catalogLookupIsbn'] = (_) => {'work': theDeal.toJson(), 'editionId': 'e1'};
      final lookup = await repo.lookupIsbn('0349440840');
      expect(lookup.valueOrNull?.editionId, 'e1');
      remote.handlers['catalogGetWork'] = (_) => throw const CatalogRemoteException('unavailable');
      expect((await repo.getWork(WorkById(theDeal.id))).isOk, isTrue);
    });
  });

  group('series', () {
    final saga = const CatalogSeries(id: 's1', name: 'Saga').toJson();

    test('a series fetched in the last 12 hours is reused without a call', () async {
      remote.handlers['catalogGetSeries'] = (_) => saga;
      expect((await repo.getSeries('s1')).valueOrNull?.name, 'Saga');
      expect((await repo.getSeries('s1')).valueOrNull?.name, 'Saga');
      expect(remote.calls.where((c) => c.$1 == 'catalogGetSeries'), hasLength(1));

      final later = CatalogRepositoryImpl.seriesFreshFor + const Duration(minutes: 1);
      clock.advance(later);
      addTearDown(() => clock.advance(-later));
      await repo.getSeries('s1');
      expect(remote.calls.where((c) => c.$1 == 'catalogGetSeries'), hasLength(2));
    });
  });

  test("a series of Chapter's catalogue is asked for again after minutes", () async {
    remote.handlers['catalogGetSeries'] = (_) => {
      ...const CatalogSeries(id: 's1', name: 'Saga').toJson(),
      'chapter': true,
    };
    await repo.getSeries('s1');
    await repo.getSeries('s1');
    expect(remote.calls, hasLength(1));
    final later = CatalogRepositoryImpl.chapterFreshFor + const Duration(seconds: 1);
    clock.advance(later);
    addTearDown(() => clock.advance(-later));
    await repo.getSeries('s1');
    expect(remote.calls, hasLength(2));
  });

  group('recent searches', () {
    test('most recent first, deduplicated, capped at 20', () async {
      for (var i = 0; i < 25; i++) {
        clock.advance(const Duration(seconds: 1));
        await repo.addRecentSearch('query $i');
      }
      clock.advance(const Duration(seconds: 1));
      await repo.addRecentSearch('query 3');
      final recent = await repo.watchRecentSearches(limit: 50).first;
      expect(recent.length, 20);
      expect(recent.first, 'query 3');
      expect(recent.where((q) => q == 'query 3').length, 1);
      await repo.clearRecentSearches();
      expect(await repo.watchRecentSearches().first, isEmpty);
    });
  });

  test('upgrading a v1 database adds the catalog tables and keeps existing data', () async {
    final dir = await Directory.systemTemp.createTemp('chapter_migration');
    final file = File('${dir.path}/v1.sqlite');
    // Build a schema-v1 database by hand (Phase 2 tables only).
    sqlite3.open(file.path)
      ..execute(
        'CREATE TABLE lww_documents (path TEXT NOT NULL PRIMARY KEY, '
        "fields_json TEXT NOT NULL DEFAULT '{}', clocks_json TEXT NOT NULL DEFAULT '{}')",
      )
      ..execute(
        'CREATE TABLE outbox_entries (id INTEGER PRIMARY KEY AUTOINCREMENT, batch_id TEXT NOT NULL, '
        'doc_path TEXT NOT NULL, op_type TEXT NOT NULL, payload_json TEXT NOT NULL, hlc TEXT NOT NULL, '
        'attempts INTEGER NOT NULL DEFAULT 0, last_error TEXT, dead_letter INTEGER NOT NULL DEFAULT 0, '
        'created_at INTEGER NOT NULL)',
      )
      ..execute('CREATE TABLE sync_meta ("key" TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)')
      ..execute("INSERT INTO lww_documents (path) VALUES ('users/u1')")
      ..execute('PRAGMA user_version = 1')
      ..close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo2 = CatalogRepositoryImpl(remote: remote, db: upgraded, clock: clock);
    await repo2.addRecentSearch('after upgrade');
    expect(await repo2.watchRecentSearches().first, ['after upgrade']);
    expect((await upgraded.select(upgraded.lwwDocuments).get()).single.path, 'users/u1');
    await upgraded.close();
    await dir.delete(recursive: true);
  });
}
