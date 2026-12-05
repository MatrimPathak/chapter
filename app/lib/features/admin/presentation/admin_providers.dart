import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(catalogRemoteProvider)),
);

/// Whether the signed-in account is an admin. Asks for a fresh token once per
/// sign-in, so a claim granted since the last sign-in shows.
final isAdminProvider = FutureProvider<bool>((ref) async {
  if (ref.watch(currentUserIdProvider) == null) return false;
  return ref.read(authRepositoryProvider).isAdmin(refresh: true);
});

final adminStatsProvider = FutureProvider.autoDispose<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).stats(),
);

final adminReportsProvider = FutureProvider.autoDispose.family<List<CatalogReport>, ReportStatus>(
  (ref, status) => ref.watch(adminRepositoryProvider).reports(status),
);
