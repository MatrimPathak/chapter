import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/error/failure.dart';
import '../../library/domain/isbn_editions.dart';
import '../../library/presentation/library_providers.dart';
import '../domain/catalog_models.dart';

/// Route-friendly key for a work: `id:<uuid>` or `ref:<provider>:<externalId>`.
/// (Strings have value equality, so they work as provider family keys.)
WorkTarget workTargetFromKey(String key) {
  final parts = key.split(':');
  if (parts.first == 'ref' && parts.length >= 3) {
    return WorkByRef(
      ProviderRef(
        provider: CatalogProvider.values.byName(parts[1]),
        externalId: parts.sublist(2).join(':'),
      ),
    );
  }
  return WorkById(parts.length > 1 ? parts.sublist(1).join(':') : key);
}

String workKeyOf(WorkSummary summary) => summary.id != null
    ? 'id:${summary.id}'
    : 'ref:${summary.ref.provider.name}:${summary.ref.externalId}';

final workDetailProvider = FutureProvider.autoDispose.family<CatalogWork, String>((ref, key) async {
  var target = workTargetFromKey(key);
  // Chapter's id for a book the shelves have under another: open the
  // shelf's, so the page is the reader's copy, as from the library.
  if (target case WorkById(:final workId)) {
    final shelfId = ref.watch(shelfAliasesProvider.select((a) => a[workId]));
    if (shelfId != null) target = WorkById(shelfId);
  }
  // Added by hand: no catalog has it, so the library is the record.
  if (target case WorkById(:final workId) when isManualWork(workId)) {
    final entry = await ref.watch(libraryEntryProvider(workId).future);
    if (entry == null) throw const NotFoundFailure('Not in the library');
    final editions = await ref.watch(userEditionsProvider(workId).future);
    return manualWork(entry, editions);
  }
  final result = await ref.watch(catalogRepositoryProvider).getWork(target, forDisplay: true);
  return result.fold((work) => work, (failure) => throw failure);
});

/// The existing catalogue's own record of book [workId], for the admin forms
/// that correct or merge it: never Chapter's details.
final existingWorkProvider = FutureProvider.autoDispose.family<CatalogWork, String>((
  ref,
  workId,
) async {
  final result = await ref.watch(catalogRepositoryProvider).getWork(WorkById(workId));
  return result.fold((work) => work, (failure) => throw failure);
});

/// Author key: `id:<uuid>` or `ref:<provider>:<externalId>`.
final authorDetailProvider = FutureProvider.autoDispose.family<CatalogAuthor, String>((
  ref,
  key,
) async {
  final parts = key.split(':');
  final repo = ref.watch(catalogRepositoryProvider);
  final result = parts.first == 'ref' && parts.length >= 3
      ? await repo.getAuthor(
          ref: ProviderRef(
            provider: CatalogProvider.values.byName(parts[1]),
            externalId: parts.sublist(2).join(':'),
          ),
        )
      : await repo.getAuthor(authorId: parts.length > 1 ? parts.sublist(1).join(':') : key);
  return result.fold((author) => author, (failure) => throw failure);
});

final seriesDetailProvider = FutureProvider.autoDispose.family<CatalogSeries, String>((
  ref,
  seriesId,
) async {
  final result = await ref.watch(catalogRepositoryProvider).getSeries(seriesId);
  return result.fold((series) => series, (failure) => throw failure);
});
