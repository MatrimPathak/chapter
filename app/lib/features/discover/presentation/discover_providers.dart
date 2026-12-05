import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/presentation/catalog_detail_providers.dart' show workTargetFromKey;

/// Catalog books by one author or in one genre, for "Because you like …".
/// Kept for the app session, so revisiting Discover doesn't search again
/// (the Hardcover budget is shared, TD-56). Errors surface as an error state
/// and the row is simply left out.
final discoverSearchProvider = FutureProvider.family<List<WorkSummary>, (SearchField, String)>((
  ref,
  key,
) async {
  final (field, query) = key;
  final result = await ref.read(catalogRepositoryProvider).search(query, field: field);
  return result.fold((page) => page.results, (failure) => throw failure);
});

/// Books like one of the reader's books, and what it's about (its tropes and
/// genres). Kept for the app session; the repository keeps a copy for days.
final similarBooksProvider = FutureProvider.family<SimilarBooks, String>((ref, workId) async {
  final result = await ref.read(catalogRepositoryProvider).similar(workId);
  return result.fold((books) => books, (failure) => throw failure);
});

/// The whole series a catalog book (by work key, `id:` or `ref:`) belongs to,
/// for Discover's "Start a series" row. Two catalog calls: the book, for its
/// series id, then the series. `null` when the book isn't in a series.
final discoverSeriesProvider = FutureProvider.family<CatalogSeries?, String>((ref, workKey) async {
  final repo = ref.read(catalogRepositoryProvider);
  final work = (await repo.getWork(workTargetFromKey(workKey))).fold((w) => w, (f) => throw f);
  final link = [
    ...work.series.where((s) => s.isPrimary),
    ...work.series,
  ].where((s) => s.seriesId != null).firstOrNull;
  if (link == null) return null;
  final series = await repo.getSeries(link.seriesId!);
  return series.fold((s) => s, (f) => throw f);
});
