import 'dart:typed_data';

import 'package:chapter/app/app.dart';
import 'package:chapter/app/app_config.dart';
import 'package:chapter/app/providers.dart';
import 'package:chapter/app/telemetry.dart';
import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/features/catalog/domain/catalog_repository.dart';
import 'package:chapter/features/catalog/presentation/cover_palette.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repository.dart';
import 'fake_catalog.dart';
import 'fake_session_ports.dart';
import 'fake_sync_remote.dart';

/// Pumps the real [ChapterApp] with Firebase, plugins and the database
/// replaced by in-memory fakes.
Future<FakeAuthRepository> pumpChapterApp(
  WidgetTester tester, {
  FakeAuthRepository? auth,
  AppConfig? config,
  CatalogRepository? catalog,
  FakeClock? clock,
  AppDatabase? database,
  FakeSessionNotifications? notifications,
  FakeFocusMode? focus,
  List<Override> extraOverrides = const [],
  CoverSchemeLoader? coverLoader,
}) async {
  final fakeAuth = auth ?? FakeAuthRepository();
  final remote = FakeSyncRemote();
  addTearDown(remote.dispose);
  await tester.pumpWidget(
    // No network or disk cache in tests: covers and photos are a blank picture.
    ChapterImages(
      imageFor: (_) => MemoryImage(blankPng),
      child: ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          ...extraOverrides,
          appConfigProvider.overrideWithValue(config ?? AppConfig.dev()),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          syncRemoteProvider.overrideWithValue(remote),
          connectivityProvider.overrideWith((ref) => Stream.value(true)),
          telemetryControllerProvider.overrideWith((ref) {}),
          catalogRepositoryProvider.overrideWithValue(catalog ?? FakeCatalogRepository()),
          // No network in tests: covers keep the normal theme unless a test says otherwise.
          coverSchemeLoaderProvider.overrideWithValue(coverLoader ?? (_, _) async => null),
          clockProvider.overrideWithValue(clock ?? FakeClock(DateTime(2026, 11, 4, 9))),
          sessionNotificationsProvider.overrideWithValue(
            notifications ?? FakeSessionNotifications(),
          ),
          focusModeProvider.overrideWithValue(focus ?? FakeFocusMode()),
          appDatabaseProvider.overrideWith((ref) {
            ref.watch(currentUserIdProvider);
            if (database != null) return database; // shared across "launches"
            final db = AppDatabase(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
        ],
        child: const ChapterApp(),
      ),
    ),
  );
  await settle(tester);
  return fakeAuth;
}

/// Lets streams, Drift queries and the router settle.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Unmounts the app so Drift streams and the sync engine shut down, then
/// flushes the zero-length timers Drift schedules when streams close.
/// Call at the end of every test that used [pumpChapterApp].
Future<void> unmountApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await settle(tester);
}

/// A 1×1 transparent PNG, for covers and artwork in tests without the network.
final blankPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);
