import 'package:meta/meta.dart';

import '../../../app/router/routes.dart';

/// Where a tap on a home screen widget takes the reader (docs/10 §5.4).
///
/// Widgets open Chapter with a `chapter://` link. Only the links below are
/// understood; anything else (an old widget, a typo, a link from another app)
/// opens Home rather than an unchecked route.
@immutable
sealed class WidgetLink {
  const WidgetLink();

  static const scheme = 'chapter';

  /// Parses a widget's link. Never throws.
  static WidgetLink parse(Uri? uri) {
    if (uri == null || uri.scheme != scheme) return const WidgetHome();
    // `chapter://book/<id>`: the host is the first segment.
    final segments = [if (uri.host.isNotEmpty) uri.host, ...uri.pathSegments];
    final id = segments.length == 2 && segments[1].isNotEmpty ? segments[1] : null;
    return switch ((segments.firstOrNull, id, segments.length)) {
      ('book', final String id, _) => WidgetOpenRoute(AppRoutes.book('id:$id')),
      ('shelf', final String id, _) => WidgetOpenRoute(AppRoutes.shelf(id)),
      ('progress', final String id, _) => WidgetUpdateProgress(id),
      ('read', final String id, _) => WidgetStartSession(id),
      ('session', null, 1) => const WidgetOpenRoute(AppRoutes.session),
      ('library', null, 1) => const WidgetOpenRoute(AppRoutes.library),
      ('goals', null, 1) => const WidgetOpenRoute(AppRoutes.goals),
      _ => const WidgetHome(),
    };
  }

  /// The links widgets build. Kept here so the native side and the parser
  /// can't drift apart (the parser's tests use these).
  static Uri book(String workId) => Uri(scheme: scheme, host: 'book', path: '/$workId');
  static Uri shelf(String shelfId) => Uri(scheme: scheme, host: 'shelf', path: '/$shelfId');
  static Uri progress(String workId) => Uri(scheme: scheme, host: 'progress', path: '/$workId');
  static Uri read(String workId) => Uri(scheme: scheme, host: 'read', path: '/$workId');
  static final session = Uri(scheme: scheme, host: 'session');
  static final library = Uri(scheme: scheme, host: 'library');
  static final goals = Uri(scheme: scheme, host: 'goals');
}

/// Opens Home (the app's normal start).
class WidgetHome extends WidgetLink {
  const WidgetHome();

  @override
  bool operator ==(Object other) => other is WidgetHome;

  @override
  int get hashCode => 0;
}

/// Opens [location], one of the app's own routes.
class WidgetOpenRoute extends WidgetLink {
  const WidgetOpenRoute(this.location);

  final String location;

  @override
  bool operator ==(Object other) => other is WidgetOpenRoute && other.location == location;

  @override
  int get hashCode => location.hashCode;

  @override
  String toString() => 'WidgetOpenRoute($location)';
}

/// Opens Home with the Update progress sheet for [workId] over it.
class WidgetUpdateProgress extends WidgetLink {
  const WidgetUpdateProgress(this.workId);

  final String workId;

  @override
  bool operator ==(Object other) => other is WidgetUpdateProgress && other.workId == workId;

  @override
  int get hashCode => workId.hashCode;

  @override
  String toString() => 'WidgetUpdateProgress($workId)';
}

/// Starts a session for [workId], or opens the one already running (until
/// the widget can start it in place, HW4).
class WidgetStartSession extends WidgetLink {
  const WidgetStartSession(this.workId);

  final String workId;

  @override
  bool operator ==(Object other) => other is WidgetStartSession && other.workId == workId;

  @override
  int get hashCode => Object.hash('read', workId);

  @override
  String toString() => 'WidgetStartSession($workId)';
}
