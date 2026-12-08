import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/utils/clock.dart';
import '../domain/catalog_covers.dart';
import '../domain/catalog_models.dart';
import '../domain/catalog_repository.dart';
import 'catalog_remote.dart';

/// Network-first catalog repository with an on-device cache (docs/05 §2.5).
///
/// * Every successful response is cached in Drift.
/// * When the network is unavailable, cached responses are served and
///   marked `fromCache`; search falls back to matching cached books.
class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl({
    required CatalogRemote remote,
    required AppDatabase db,
    required Clock clock,
  }) : _remote = remote,
       _db = db,
       _clock = clock;

  final CatalogRemote _remote;
  final AppDatabase _db;
  final Clock _clock;

  static const pageSize = 20;
  static const _maxRecent = 20;

  @override
  Future<Result<SearchPage>> search(
    String query, {
    SearchField field = SearchField.all,
    int page = 1,
  }) async {
    final text = query.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.length < 2) return const Result.err(ValidationFailure('Query too short'));
    final key = 'search:${field.name}:${text.toLowerCase()}:$page';
    final result = await _fetch(
      'catalogSearch',
      {'text': text, 'field': field.name, 'page': page, 'pageSize': pageSize},
      SearchPage.fromJson,
      cacheKey: key,
    );
    if (result.failureOrNull is NetworkFailure && page == 1) {
      final local = await _searchCachedWorks(text);
      if (local.isNotEmpty) return Result.ok(SearchPage(results: local, fromCache: true));
    }
    return result;
  }

  @override
  Future<Result<SearchPage>> trending() =>
      _fetch('catalogTrending', {'limit': 12}, SearchPage.fromJson, cacheKey: 'trending');

  @override
  Future<Result<SimilarBooks>> similar(String workId) => _fetch(
    'catalogSimilar',
    {'workId': workId, 'limit': 12},
    SimilarBooks.fromJson,
    cacheKey: 'similar:v2:$workId',
    // Hardcover rebuilds these lists weekly; Discover asks on every visit.
    freshFor: similarFreshFor,
    // Hardcover was busy: an empty answer that mustn't be kept for days.
    keep: (json) => json['degraded'] != true,
  );

  /// How long a fetched similar-books list is used without asking again.
  static const similarFreshFor = Duration(days: 2);

  @override
  Future<Result<WorkLookup>> lookupIsbn(String isbn) async {
    final result = await _fetch('catalogLookupIsbn', {'isbn': isbn}, WorkLookup.fromJson);
    final lookup = result.valueOrNull;
    if (lookup != null) await _putWork(lookup.work);
    return result;
  }

  @override
  Future<Result<CatalogWork>> getWork(WorkTarget target, {bool forDisplay = false}) async {
    final (Map<String, Object?> data, String? refKey) = switch (target) {
      WorkById(:final workId) => ({'workId': workId}, null),
      WorkByRef(:final ref) => (
        {
          'ref': {'provider': ref.provider.name, 'externalId': ref.externalId},
        },
        'workref:${ref.provider.name}:${ref.externalId}',
      ),
    };
    final result = await _fetch('catalogGetWork', {
      ...data,
      if (forDisplay) 'chapter': true,
    }, WorkLookup.fromJson);
    final lookup = result.valueOrNull;
    if (lookup != null) {
      await _putWork(lookup.work);
      if (refKey != null) await _put(refKey, {'id': lookup.work.id});
      return Result.ok(lookup.work);
    }
    // Offline: serve the cached copy.
    final cachedId = switch (target) {
      WorkById(:final workId) => workId,
      WorkByRef() => (await _get(refKey!))?['id'] as String?,
    };
    final cached = cachedId == null ? null : await _get('work:$cachedId');
    if (cached != null && _servableFromCache(result.failureOrNull)) {
      final work = CatalogWork.fromJson(cached);
      // A copy with Chapter's details isn't the existing record.
      if (forDisplay || work.chapterId == null || work.chapterId == work.id) return Result.ok(work);
    }
    return Result.err(result.failureOrNull!);
  }

  @override
  Future<Result<CatalogAuthor>> getAuthor({String? authorId, ProviderRef? ref}) {
    assert(authorId != null || ref != null, 'authorId or ref required');
    final data = authorId != null
        ? <String, Object?>{'authorId': authorId}
        : <String, Object?>{
            'ref': {'provider': ref!.provider.name, 'externalId': ref.externalId},
          };
    final key = authorId != null
        ? 'author:$authorId'
        : 'authorref:${ref!.provider.name}:${ref.externalId}';
    return _fetch('catalogGetAuthor', data, CatalogAuthor.fromJson, cacheKey: key);
  }

  @override
  Future<Result<CatalogSeries>> getSeries(String seriesId) => _fetch(
    'catalogGetSeries',
    {'seriesId': seriesId},
    CatalogSeries.fromJson,
    cacheKey: 'series:v$seriesCacheVersion:$seriesId',
    // Home and Discover load every series in the library; series rarely
    // change, so a recent copy saves the reader's per-minute catalog budget.
    freshFor: seriesFreshFor,
  );

  /// How long a fetched series is used without asking the server again.
  static const seriesFreshFor = Duration(hours: 12);

  /// Bump when series gain fields, so copies saved before don't hide them.
  /// v2: authors, complete/ongoing, and each book's pages, rating and blurb.
  /// v3: whether it came from Chapter's catalogue.
  /// v4: formatted descriptions.
  /// v5: books published in parts.
  static const seriesCacheVersion = 5;

  @override
  Future<Result<CoverList>> getCovers(String workId) => _fetch(
    'catalogGetCovers',
    {'workId': workId},
    CoverList.fromJson,
    cacheKey: 'covers:$workId',
  );

  /// The same for a list of Chapter's catalogue, which its admin is editing.
  static const chapterFreshFor = Duration(minutes: 2);

  /// The most books `catalogShelf` takes in one call.
  static const shelfChunk = 300;

  @override
  Future<Result<Map<String, ShelfDetails>>> shelfDetails(Map<String, String?> books) async {
    final out = <String, ShelfDetails>{};
    final all = books.entries.toList();
    for (var i = 0; i < all.length; i += shelfChunk) {
      final result = await _fetch(
        'catalogShelf',
        {
          'books': [
            for (final b in all.skip(i).take(shelfChunk)) {'workId': b.key, 'editionId': b.value},
          ],
        },
        (json) => [
          for (final b in json['books'] as List<Object?>)
            ShelfDetails.fromJson(b! as Map<String, dynamic>),
        ],
        cacheKey: 'shelf:${i ~/ shelfChunk}',
      );
      final found = result.valueOrNull;
      if (found == null) return Result.err(result.failureOrNull!);
      for (final d in found) {
        out[d.workId] = d;
      }
    }
    return Result.ok(out);
  }

  @override
  Future<void> forgetLists() =>
      (_db.delete(_db.catalogCacheEntries)..where(
            (t) =>
                t.key.like('series:%') |
                t.key.like('similar:%') |
                t.key.like('author:%') |
                t.key.like('authorref:%') |
                t.key.equals('trending'),
          ))
          .go();

  @override
  Stream<List<String>> watchRecentSearches({int limit = 8}) {
    final query = _db.select(_db.recentSearches)
      ..orderBy([(t) => OrderingTerm.desc(t.searchedAt)])
      ..limit(limit);
    return query.watch().map((rows) => [for (final r in rows) r.query]);
  }

  @override
  Future<void> addRecentSearch(String query) async {
    final text = query.trim();
    if (text.length < 2) return;
    await _db.transaction(() async {
      await _db
          .into(_db.recentSearches)
          .insertOnConflictUpdate(
            RecentSearchesCompanion.insert(query: text, searchedAt: _clock.now()),
          );
      final keep =
          await (_db.select(_db.recentSearches)
                ..orderBy([(t) => OrderingTerm.desc(t.searchedAt)])
                ..limit(_maxRecent))
              .get();
      await (_db.delete(
        _db.recentSearches,
      )..where((t) => t.query.isNotIn([for (final r in keep) r.query]))).go();
    });
  }

  @override
  Future<void> clearRecentSearches() => _db.delete(_db.recentSearches).go();

  // ─── internals ───

  Future<Result<T>> _fetch<T>(
    String callable,
    Map<String, Object?> data,
    T Function(Map<String, dynamic>) decode, {
    String? cacheKey,
    Duration? freshFor,
    bool Function(Map<String, dynamic> json)? keep,
  }) async {
    if (cacheKey != null && freshFor != null) {
      final row = await _getRow(cacheKey);
      if (row != null && _clock.now().difference(row.cachedAt) < freshFor) {
        try {
          final json = jsonDecode(row.json) as Map<String, dynamic>;
          if (json['chapter'] != true || _clock.now().difference(row.cachedAt) < chapterFreshFor) {
            return Result.ok(decode(json));
          }
        } on Object {
          // An unreadable copy: fetch a new one below.
        }
      }
    }
    try {
      final json = await _remote.call(callable, data);
      final value = decode(json);
      if (cacheKey != null && (keep?.call(json) ?? true)) await _put(cacheKey, json);
      return Result.ok(value);
    } on CatalogRemoteException catch (e) {
      // The code only (no book data), in release builds too, so a failure on
      // a phone can be told apart from the next one (TD-66).
      debugPrint('chapter.catalog: $callable failed: ${e.code}');
      final failure = _mapError(e);
      if (cacheKey != null && _servableFromCache(failure)) {
        final cached = await _get(cacheKey);
        if (cached != null) {
          final value = decode(cached);
          return Result.ok(value is SearchPage ? value.copyWith(fromCache: true) as T : value);
        }
      }
      return Result.err(failure);
    } on FormatException catch (e) {
      return Result.err(UnknownFailure('Malformed catalog response', cause: e));
    } on TypeError catch (e) {
      return Result.err(UnknownFailure('Malformed catalog response', cause: e));
    }
  }

  static Failure _mapError(CatalogRemoteException e) => switch (e.code) {
    'unavailable' || 'deadline-exceeded' => NetworkFailure(e.message ?? e.code, cause: e),
    'not-found' => NotFoundFailure(e.message ?? e.code, cause: e),
    'invalid-argument' => ValidationFailure(e.message ?? e.code, cause: e),
    'resource-exhausted' => RateLimitedFailure(e.message ?? e.code, cause: e),
    'unauthenticated' || 'permission-denied' => UnauthorizedFailure(e.message ?? e.code, cause: e),
    _ => UnknownFailure(e.message ?? e.code, cause: e),
  };

  /// Offline, or the reader's catalog budget is used up for this minute: a
  /// saved copy beats an error. Other failures (not found, invalid) are real.
  static bool _servableFromCache(Failure? f) => f is NetworkFailure || f is RateLimitedFailure;

  Future<CatalogCacheEntry?> _getRow(String key) =>
      (_db.select(_db.catalogCacheEntries)..where((t) => t.key.equals(key))).getSingleOrNull();

  Future<void> _put(String key, Map<String, dynamic> json) => _db
      .into(_db.catalogCacheEntries)
      .insertOnConflictUpdate(
        CatalogCacheEntriesCompanion.insert(
          key: key,
          json: jsonEncode(json),
          cachedAt: _clock.now(),
        ),
      );

  /// "Missing" depends on the admin's setting at the time, so it isn't kept.
  Future<void> _putWork(CatalogWork work) => _put(
    'work:${work.id}',
    (work.chapter == ChapterMatch.missing ? work.copyWith(chapter: null) : work).toJson(),
  );

  Future<Map<String, dynamic>?> _get(String key) async {
    final row = await (_db.select(
      _db.catalogCacheEntries,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row == null ? null : jsonDecode(row.json) as Map<String, dynamic>;
  }

  /// Offline search: cached books whose title or author contains the query.
  Future<List<WorkSummary>> _searchCachedWorks(String text) async {
    final needle = text.toLowerCase();
    final rows = await (_db.select(
      _db.catalogCacheEntries,
    )..where((t) => t.key.like('work:%'))).get();
    final matches = <WorkSummary>[];
    for (final row in rows) {
      final work = CatalogWork.fromJson(jsonDecode(row.json) as Map<String, dynamic>);
      final haystack = '${work.title} ${work.authorLine}'.toLowerCase();
      if (!haystack.contains(needle)) continue;
      final ref = work.providerIds.entries.firstOrNull;
      matches.add(
        WorkSummary(
          id: work.id,
          ref: ProviderRef(
            provider: CatalogProvider.values.firstWhere(
              (p) => p.name == ref?.key,
              orElse: () => CatalogProvider.openLibrary,
            ),
            externalId: ref?.value ?? work.id,
          ),
          title: work.title,
          subtitle: work.subtitle,
          authors: [for (final a in work.authors) a.name],
          coverUrl: work.coverUrl,
          pageCount: work.pageCount,
          seriesName: work.series.firstOrNull?.name,
          seriesPosition: work.series.firstOrNull?.position,
        ),
      );
      if (matches.length >= pageSize) break;
    }
    return matches;
  }
}
