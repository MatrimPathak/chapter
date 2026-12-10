import 'dart:async';

import 'package:chapter/app/providers.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/reading/application/session_controller.dart';
import 'package:chapter/features/reading/domain/reading_session.dart';
import 'package:chapter/features/reading/presentation/session_screen.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_session_ports.dart';

/// Never finishes restoring, so the screen stays on its skeleton.
class _Restoring extends SessionController {
  @override
  Future<ActiveSession?> build() => Completer<ActiveSession?>().future;
}

void main() {
  testWidgets('the timer skeleton scrolls instead of overflowing on a short screen', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(720, 1000)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(_Restoring.new),
          focusModeProvider.overrideWithValue(FakeFocusMode()),
        ],
        child: MaterialApp(
          theme: ChapterTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 2,
            maxScaleFactor: 2,
            child: const SessionScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(SkeletonButton), findsNWidgets(2));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });
}
