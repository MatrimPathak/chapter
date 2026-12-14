import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:home_widget/home_widget.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/lww_store.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/id_generator.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../library/data/lww_library_repository.dart';
import '../../reading/application/session_controller.dart' show lastSessionUsedFocusFlag;
import '../../reading/application/session_service.dart';
import '../../reading/data/channel_focus_mode.dart';
import '../../reading/data/drift_active_session_store.dart';
import '../../reading/data/local_session_notifications.dart';
import '../../reading/domain/reading_session.dart';
import '../application/widget_actions.dart';
import '../application/widget_snapshot_builder.dart' show widgetSessionOf;
import 'home_widget_store.dart';

/// Widget buttons that act without opening Chapter (docs/10 §3.2, HW4).
///
/// `home_widget` runs this in a background Flutter engine, with or without
/// the app. It opens the signed-in user's database (shared with the app, if
/// the app is running: `AppDatabase.forUser`), runs the action with
/// Chapter's own [SessionService], so the stored session, notifications and
/// Do Not Disturb behave exactly as from the app's buttons, then puts the
/// new session into the snapshot and redraws the widgets. Signed out, it
/// only redraws.
@pragma('vm:entry-point')
Future<void> widgetActionCallback(Uri? uri) {
  final action = WidgetAction.parse(uri);
  if (action == null) return Future.value();
  // One action at a time: two quick taps must not start two sessions.
  final next = _queue.then((_) => _run(action));
  _queue = next.catchError((Object _) {});
  return next;
}

Future<void> _queue = Future.value();

Future<void> _run(WidgetAction action) async {
  const store = HomeWidgetSnapshotStore();
  try {
    final uid = await HomeWidget.getWidgetData<String>(WidgetStorageKeys.user);
    if (uid == null) return;
    final snapshot = _decode(await HomeWidget.getWidgetData<String>(WidgetStorageKeys.snapshot));
    final db = AppDatabase.forUser(uid);
    try {
      const clock = SystemClock();
      const ids = UuidV7Generator();
      final library = LwwLibraryRepository(
        store: LwwStore(db: db, clock: clock, ids: ids),
        db: db,
        clock: clock,
        ids: ids,
        uid: uid,
        // Session actions only read the library; the app syncs what it writes.
        onLocalWrite: () {},
      );
      final service = SessionService(
        store: DriftActiveSessionStore(db, clock),
        library: library,
        notifications: _notifications(db, clock),
        focus: ChannelFocusMode(),
        clock: clock,
        ids: ids,
      );
      final minutes = (snapshot?['defaultTimerMin'] as num?)?.toInt() ?? 30;
      final session = await runWidgetAction(
        action,
        service: service,
        planned: Duration(minutes: minutes),
        focusWanted: () => db.hasFlag(lastSessionUsedFocusFlag),
      );
      await service.settled();
      // The app may have published a newer snapshot while the action ran:
      // change only the session in the latest one, so its books, shelves
      // and goals stay as the app wrote them.
      final latest = _decode(await HomeWidget.getWidgetData<String>(WidgetStorageKeys.snapshot));
      if (latest != null) {
        latest['session'] = session == null
            ? null
            : await _widgetSession(session, latest, clock.now(), library);
        await store.writeSnapshot(jsonEncode(latest));
      }
    } finally {
      await db.close();
    }
  } on Object catch (e) {
    // Never let a widget tap crash the background engine; the widget shows
    // whatever is stored.
    debugPrint('chapter.widget: action failed: ${e.runtimeType}');
  } finally {
    await store.refreshWidgets();
  }
}

Map<String, Object?>? _decode(String? json) {
  if (json == null) return null;
  try {
    return (jsonDecode(json) as Map).cast<String, Object?>();
  } on Object {
    return null;
  }
}

/// The session for the snapshot, with its book's title and cover from the
/// books the snapshot already has, or the library when it isn't one of them.
Future<Map<String, Object?>> _widgetSession(
  ActiveSession session,
  Map<String, Object?> snapshot,
  DateTime now,
  LwwLibraryRepository library,
) async {
  Map<String, Object?>? known;
  for (final b in (snapshot['reading'] as List? ?? const [])) {
    if (b is Map && b['workId'] == session.workId) known = b.cast<String, Object?>();
  }
  final previous = snapshot['session'];
  if (known == null && previous is Map && previous['workId'] == session.workId) {
    known = previous.cast<String, Object?>();
  }
  final title =
      known?['title'] as String? ?? (await library.watchEntry(session.workId).first)?.book.title;
  return widgetSessionOf(
    session,
    now,
    title: title,
    coverKey: known?['coverKey'] as String?,
    squareCover: known?['squareCover'] as bool? ?? false,
  ).toJson();
}

/// The app's session notifications, in the phone's language. The background
/// never asks for permission (it can't show the dialog); it only checks it.
LocalSessionNotifications _notifications(AppDatabase db, Clock clock) {
  final locale = PlatformDispatcher.instance.locale;
  final supported = AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );
  final l10n = lookupAppLocalizations(supported ? Locale(locale.languageCode) : const Locale('en'));
  return LocalSessionNotifications(
    permissionAsked: () async => true,
    markPermissionAsked: () async {},
    endTitle: l10n.sessionNotifEndTitle,
    endBody: l10n.sessionNotifEndBody,
    runningBody: l10n.sessionNotifRunning,
    pausedBody: l10n.sessionNotifPaused,
    channelName: l10n.sessionNotifChannel,
    clock: clock,
  );
}
