import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../library/presentation/library_sheets.dart' show showProgressSheet;
import '../../reading/presentation/session_flow.dart' show startReadingSession;
import '../application/home_widget_providers.dart';
import '../application/widget_link.dart';

/// Opens where a home screen widget tap points (docs/10 §5.4): the link
/// Chapter was launched with, then any tapped while it runs. Lives in the
/// signed-in shell, so a link waits for sign-in instead of being lost.
class WidgetLinkListener extends ConsumerStatefulWidget {
  const WidgetLinkListener({required this.shell, required this.child, super.key});

  final StatefulNavigationShell shell;
  final Widget child;

  @override
  ConsumerState<WidgetLinkListener> createState() => _WidgetLinkListenerState();
}

/// The launch link is handled once per app run, not again after the shell
/// is rebuilt by signing out and in.
bool _launchLinkHandled = false;

/// For tests: lets the next shell handle a launch link again.
@visibleForTesting
void resetWidgetLaunchLink() => _launchLinkHandled = false;

class _WidgetLinkListenerState extends ConsumerState<WidgetLinkListener> {
  StreamSubscription<Uri?>? _clicks;

  @override
  void initState() {
    super.initState();
    final source = ref.read(widgetLinkSourceProvider);
    _clicks = source.clicks.listen((uri) {
      if (uri != null) _open(WidgetLink.parse(uri));
    });
    if (!_launchLinkHandled) {
      _launchLinkHandled = true;
      unawaited(
        source.initialLink().then((uri) {
          if (uri != null) _open(WidgetLink.parse(uri));
        }),
      );
    }
  }

  @override
  void dispose() {
    unawaited(_clicks?.cancel());
    super.dispose();
  }

  void _open(WidgetLink link) {
    // After this frame: the launch link can arrive while the shell builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final shell = widget.shell;
      switch (link) {
        case WidgetHome():
          shell.goBranch(0);
        case WidgetUpdateProgress(:final workId):
          shell.goBranch(0);
          unawaited(showProgressSheet(context, ref, workId));
        case WidgetStartSession(:final workId):
          unawaited(startReadingSession(context, ref, workId));
        case WidgetOpenRoute(:final location):
          final tab = AppRoutes.tabs.indexOf(location);
          if (tab >= 0) {
            shell.goBranch(tab, initialLocation: true);
          } else if (!_isOpen(location)) {
            unawaited(context.push(location));
          }
      }
    });
    // An idle app draws no frames by itself: ask for one so the link opens now.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Whether [location] is already on screen (a recovered session opens
  /// itself at launch; a widget link to it mustn't stack a second copy).
  bool _isOpen(String location) => GoRouter.of(
    context,
  ).routerDelegate.currentConfiguration.matches.any((m) => m.matchedLocation == location);

  @override
  Widget build(BuildContext context) => widget.child;
}
