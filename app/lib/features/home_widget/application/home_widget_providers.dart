import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/widgets.dart' show Locale, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../insights/presentation/insights_providers.dart' show goalsProvider, watchStatsIn;
import '../../library/domain/library_models.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_screen.dart' show LibrarySort;
import '../../reading/application/session_controller.dart';
import '../../shelves/presentation/shelf_sheets.dart';
import '../data/home_widget_store.dart';
import '../domain/widget_snapshot.dart';
import 'widget_ports.dart';
import 'widget_snapshot_builder.dart';
import 'widget_snapshot_publisher.dart';

/// `null` where Chapter has no widgets yet: iOS waits for its App Group
/// (HW5), and tests override it with a fake.
final widgetSnapshotStoreProvider = Provider<WidgetSnapshotStore?>(
  (ref) => Platform.isAndroid ? const HomeWidgetSnapshotStore() : null,
);

final coverLoaderProvider = Provider<CoverLoader>((ref) => const HttpCoverLoader());

final widgetLinkSourceProvider = Provider<WidgetLinkSource>(
  (ref) => Platform.isAndroid ? const HomeWidgetLinkSource() : const NoWidgetLinks(),
);

final widgetSnapshotPublisherProvider = Provider<WidgetSnapshotPublisher?>((ref) {
  final store = ref.watch(widgetSnapshotStoreProvider);
  if (store == null) return null;
  final publisher = WidgetSnapshotPublisher(store: store, covers: ref.watch(coverLoaderProvider));
  ref.onDispose(publisher.dispose);
  return publisher;
});

/// Lets widget buttons act in place for the signed-in reader (docs/10 §3.2).
/// Only the user id matters, so it runs once per sign-in, not on every
/// snapshot; sign-out forgets the id with the snapshot ([homeWidgetSyncProvider]).
final widgetActionsProvider = Provider<void>((ref) {
  final store = ref.watch(widgetSnapshotStoreProvider);
  final uid = ref.watch(currentUserIdProvider);
  if (store == null || uid == null) return;
  unawaited(store.enableActions(uid).catchError((Object _) {}));
});

/// Keeps the widget snapshot in step with the reader's data for as long as
/// the app runs (the app root listens to it). Signed out, it deletes the
/// snapshot and covers, so no title stays on the home screen.
final homeWidgetSyncProvider = Provider<void>((ref) {
  final publisher = ref.watch(widgetSnapshotPublisherProvider);
  if (publisher == null) return;
  final auth = ref.watch(authStateProvider);
  // Only a known sign-out clears: not the moment at launch before auth answers.
  if (auth case AsyncData(value: null)) {
    unawaited(publisher.clear());
    return;
  }
  if (ref.watch(currentUserIdProvider) == null) return;
  ref.watch(widgetActionsProvider);

  final shelfAsync = joinShelf(
    ref.watch(libraryEntriesProvider),
    ref.watch(editionProgressProvider),
  );
  final shelves = ref.watch(shelvesProvider);
  final links = ref.watch(shelfBooksProvider);
  final prefs = ref.watch(preferencesProvider);
  final session = ref.watch(sessionControllerProvider);
  final goals = ref.watch(goalsProvider);
  final stats = watchStatsIn(ref);
  // Still loading: keep what the widget shows rather than flash it empty.
  if (!shelfAsync.hasValue ||
      !shelves.hasValue ||
      !links.hasValue ||
      !prefs.hasValue ||
      !session.hasValue ||
      !goals.hasValue ||
      // Goals wait on the stats for their numbers, as on Home.
      (stats == null && goals.requireValue.isNotEmpty)) {
    return;
  }
  final shelf = shelfAsync.requireValue;
  final reading = continueReading(shelf).take(WidgetSnapshot.maxReading);
  final snapshot = buildWidgetSnapshot(
    l10n: _deviceLocalizations(),
    shelf: shelf,
    userEditions: {
      for (final item in reading)
        item.entry.workId:
            ref.watch(userEditionsProvider(item.entry.workId)).value ?? const <UserEdition>[],
    },
    session: session.requireValue,
    shelves: shelves.requireValue,
    links: links.requireValue,
    shelfSort: LibrarySort.values.asNameMap()[prefs.requireValue.shelfSort] ?? LibrarySort.recent,
    defaultTimerMin: prefs.requireValue.defaultTimerMin,
    now: ref.watch(clockProvider).now(),
    goals: goals.requireValue,
    stats: stats,
  );
  publisher.schedule(snapshot, coverUrlsOf(shelf));
});

/// The app's strings in the phone's language, English when Chapter doesn't
/// speak it (as the session notifications do).
AppLocalizations _deviceLocalizations() {
  final locale = WidgetsBinding.instance.platformDispatcher.locale;
  final supported = AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );
  return lookupAppLocalizations(supported ? Locale(locale.languageCode) : const Locale('en'));
}
