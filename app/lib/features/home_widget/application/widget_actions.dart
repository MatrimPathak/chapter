import '../../reading/application/session_service.dart';
import '../../reading/domain/reading_session.dart';
import '../../reading/domain/session_clock.dart';

/// What a widget button asks for (docs/10 §3.2).
enum WidgetActionKind { start, pause, resume, stop }

/// A button on a home screen widget that acts without opening Chapter:
/// `chapter-widget://start/{workId}`, `chapter-widget://pause`,
/// `chapter-widget://resume` and `chapter-widget://stop`. The Android widgets
/// build the same links (`WidgetLinks.kt`).
class WidgetAction {
  const WidgetAction(this.kind, [this.workId]);

  static const scheme = 'chapter-widget';

  final WidgetActionKind kind;

  /// The book to start; only for [WidgetActionKind.start].
  final String? workId;

  /// The action [uri] asks for, or `null` for anything else.
  static WidgetAction? parse(Uri? uri) {
    if (uri == null || uri.scheme != scheme) return null;
    final kind = WidgetActionKind.values.asNameMap()[uri.host];
    if (kind == null) return null;
    if (kind != WidgetActionKind.start) return WidgetAction(kind);
    final id = uri.pathSegments.firstOrNull;
    return id == null || id.isEmpty ? null : WidgetAction(kind, id);
  }

  Uri toUri() => Uri(scheme: scheme, host: kind.name, pathSegments: [?workId]);

  @override
  bool operator ==(Object other) =>
      other is WidgetAction && other.kind == kind && other.workId == workId;

  @override
  int get hashCode => Object.hash(kind, workId);

  @override
  String toString() => toUri().toString();
}

/// Runs [action] with Chapter's own [service], as the app's buttons do, and
/// returns the live session afterwards (`null` when there is none).
///
/// The stored session is loaded first, with the app's crash recovery, so a
/// session that ran out while nobody looked is ended at its planned end.
/// Anything that doesn't fit the session's state is ignored: a stale widget
/// can send Start during a session, or Pause after it ended.
///
/// Start uses [planned] (the reader's default length) and turns Do Not
/// Disturb on when [focusWanted] says the last session used it; without
/// access the session starts without it (Q5).
Future<ActiveSession?> runWidgetAction(
  WidgetAction action, {
  required SessionService service,
  required Duration planned,
  required Future<bool> Function() focusWanted,
}) async {
  final current = await service.load();
  switch (action.kind) {
    case WidgetActionKind.start:
      if (current != null) return current;
      final ActiveSession started;
      try {
        started = await service.start(workId: action.workId!, planned: planned);
      } on StateError {
        // The app started one at the same moment, or the book has left the
        // library: show whatever is stored.
        return service.load();
      }
      if (!await focusWanted()) return started;
      try {
        final (withFocus, _) = await service.enableFocus(started);
        return withFocus;
      } on Object {
        return started; // DND is a convenience; the session stands without it
      }
    case WidgetActionKind.pause:
      if (current == null || current.clock.state != ClockState.running) return current;
      return service.pause(current);
    case WidgetActionKind.resume:
      if (current == null || current.clock.state != ClockState.paused) return current;
      return service.resume(current);
    case WidgetActionKind.stop:
      if (current == null || current.isEnded) return current;
      return service.end(current);
  }
}
