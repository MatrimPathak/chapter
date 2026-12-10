import 'package:chapter/app/providers.dart';
import 'package:chapter/app/router/routes.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/admin/data/admin_repository.dart';
import 'package:chapter/features/admin/presentation/admin_providers.dart';
import 'package:chapter/features/admin/presentation/admin_screens.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/catalog/presentation/catalog_detail_providers.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_catalog.dart';

/// A book of the existing catalogue, whose language Hardcover stores as "eng".
const _work = CatalogWork(id: 'w1', title: 'The Deal', language: 'eng', refreshedAt: '2026-12-10');

Future<FakeCatalogRemote> _pump(WidgetTester tester) async {
  final remote = FakeCatalogRemote()
    ..handlers['adminUpsertWork'] = (_) => {
      'work': {'id': 'w1'},
    };
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const AdminBookFormScreen(workId: 'w1'),
      ),
      GoRoute(path: AppRoutes.bookPattern, builder: (_, _) => const Text('BOOK')),
    ],
  );
  addTearDown(router.dispose);
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        adminRepositoryProvider.overrideWithValue(AdminRepository(remote)),
        catalogRepositoryProvider.overrideWithValue(FakeCatalogRepository()),
        existingWorkProvider('w1').overrideWith((ref) async => _work),
      ],
      child: MaterialApp.router(
        theme: ChapterTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return remote;
}

Map<String, Object?> _fields(FakeCatalogRemote remote) =>
    remote.calls.lastWhere((c) => c.$1 == 'adminUpsertWork').$2['fields']! as Map<String, Object?>;

void main() {
  testWidgets('the language is picked by name, not typed as a code', (tester) async {
    final remote = await _pump(tester);
    final field = find.byKey(const ValueKey('admin-field-language'));
    expect(field, findsOneWidget);
    expect(find.descendant(of: field, matching: find.text('English')), findsOneWidget);
    expect(find.text('eng'), findsNothing);

    // Left alone, "eng" shown as English isn't sent as a change.
    await tester.tap(find.byKey(const Key('admin-save')));
    await tester.pumpAndSettle();
    expect(_fields(remote).containsKey('language'), isFalse);
  });

  testWidgets('a language picked from the list is saved as its code', (tester) async {
    final remote = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('admin-field-language')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('French').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-save')));
    await tester.pumpAndSettle();
    expect(_fields(remote)['language'], 'fr');
  });
}
