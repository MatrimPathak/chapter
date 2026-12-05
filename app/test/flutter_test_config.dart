import 'dart:async';

import 'package:chapter/core/design_system/design_system.dart';

/// Runs before every test file: skeletons stay still, so `pumpAndSettle`
/// never waits on a loading screen's pulse.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  ChapterSkeleton.animate = false;
  await testMain();
}
