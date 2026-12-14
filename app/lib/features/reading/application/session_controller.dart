import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/analytics.dart';
import '../../../app/providers.dart';
import '../../progress/domain/reading_position.dart';
import '../domain/reading_session.dart';
import 'session_service.dart';

/// Local, per-device flag: the reader's last explicit choice was to read with
/// Do Not Disturb on. A session started from a home screen widget turns it on
/// when this is set and access is still granted (docs/10 §3.2, HW4). Per
/// device because Do Not Disturb access is.
const lastSessionUsedFocusFlag = 'last_session_used_focus';

/// The live reading session for the signed-in user, or `null`.
///
/// Loading it runs crash recovery ([SessionService.load]). Transitions are
/// serialized, so the 1-second ticker can't race a button press.
class SessionController extends AsyncNotifier<ActiveSession?> {
  Future<void> _queue = Future.value();

  SessionService get _svc => ref.read(sessionServiceProvider);

  @override
  Future<ActiveSession?> build() async {
    if (ref.watch(currentUserIdProvider) == null) return null;
    _watchOutsideChanges();
    return _svc.load();
  }

  /// A home screen widget can start, pause or stop the session while the app
  /// is open (docs/10 §3.2, AC-T4). It writes the same stored row, through
  /// the same database connection, so the app takes the stored session
  /// whenever the row changes and differs from what it holds. Its own writes
  /// change nothing: by the time this runs, the state already matches.
  void _watchOutsideChanges() {
    final db = ref.read(appDatabaseProvider);
    final sub = db
        .tableUpdates(TableUpdateQuery.onTable(db.activeSessions))
        .listen((_) => unawaited(_takeStored()));
    ref.onDispose(sub.cancel);
  }

  Future<void> _takeStored() => _serial(() async {
    if (!state.hasValue) return; // still loading: build() reads it anyway
    final stored = await ref.read(activeSessionStoreProvider).read();
    if (_same(stored, state.value)) return;
    state = AsyncData(stored);
  });

  static bool _same(ActiveSession? a, ActiveSession? b) =>
      jsonEncode(a?.toJson()) == jsonEncode(b?.toJson());

  Future<T> _serial<T>(Future<T> Function() op) {
    final next = _queue.then((_) => op());
    _queue = next.then((_) {}, onError: (Object _) {});
    return next;
  }

  ActiveSession? get _current => state.value;

  Future<ActiveSession> start(String workId, Duration planned) => _serial(() async {
    final s = await _svc.start(workId: workId, planned: planned);
    state = AsyncData(s);
    unawaited(ref.read(profileRepositoryProvider).setDefaultTimer(planned.inMinutes));
    return s;
  });

  Future<void> pause() => _apply(_svc.pause);

  Future<void> resume() => _apply(_svc.resume);

  Future<void> end() => _apply(_svc.end);

  /// Ticker hook: ends the session when its time is up.
  Future<void> tick() => _apply(_svc.checkOverdue);

  Future<FocusResult> enableFocus() => _serial(() async {
    final s = _current;
    if (s == null) return FocusResult.failed;
    final (next, result) = await _svc.enableFocus(s);
    state = AsyncData(next);
    if (result == FocusResult.enabled) await _rememberFocus(on: true);
    return result;
  });

  Future<void> disableFocus() => _serial(() async {
    final s = _current;
    if (s == null) return;
    final next = await _svc.disableFocus(s);
    if (!identical(next, s)) state = AsyncData(next);
    await _rememberFocus(on: false);
  });

  /// The reader chose to start without Do Not Disturb.
  Future<void> rememberNoFocus() => _rememberFocus(on: false);

  Future<void> _rememberFocus({required bool on}) async {
    try {
      final db = ref.read(appDatabaseProvider);
      await (on ? db.setFlag(lastSessionUsedFocusFlag) : db.clearFlag(lastSessionUsedFocusFlag));
    } on Object {
      // Only a convenience for the widget: never fails the session.
    }
  }

  Future<ReadingSession?> save({required Duration readingTime, ReadingPosition? endPosition}) =>
      _serial(() async {
        final s = _current;
        if (s == null) return null;
        final saved = await _svc.save(s, readingTime: readingTime, endPosition: endPosition);
        ref.read(analyticsProvider)(AppEvent.sessionCompleted, duration: readingTime);
        state = const AsyncData(null);
        return saved;
      });

  Future<void> discard() => _serial(() async {
    final s = _current;
    if (s == null) return;
    await _svc.discard(s);
    state = const AsyncData(null);
  });

  Future<void> _apply(Future<ActiveSession> Function(ActiveSession) op) => _serial(() async {
    final s = _current;
    if (s == null) return;
    final next = await op(s);
    if (!identical(next, s)) state = AsyncData(next);
  });
}

final sessionControllerProvider = AsyncNotifierProvider<SessionController, ActiveSession?>(
  SessionController.new,
);
