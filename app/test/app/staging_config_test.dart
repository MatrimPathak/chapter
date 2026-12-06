import 'package:chapter/app/app_config.dart';
import 'package:chapter/core/firebase/firebase_options_staging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('staging uses the real staging services, with no telemetry', () {
    final config = AppConfig.staging();
    expect(config.flavor, Flavor.staging);
    expect(config.useEmulators, isFalse);
    expect(config.telemetryAllowed, isFalse);
  });

  test('empty staging options stop start-up with instructions', () {
    expect(
      () => StagingFirebaseOptions.checked(
        const FirebaseOptions(apiKey: '', appId: 'a', messagingSenderId: '', projectId: 'p'),
      ),
      throwsA(
        isA<StagingNotConfigured>()
            .having((e) => e.fields, 'fields', ['apiKey', 'messagingSenderId'])
            .having((e) => e.toString(), 'message', contains('firebase_options_staging.dart')),
      ),
    );
    const filled = FirebaseOptions(
      apiKey: 'k',
      appId: 'a',
      messagingSenderId: 'm',
      projectId: StagingFirebaseOptions.projectId,
    );
    expect(StagingFirebaseOptions.checked(filled), same(filled));
  });
}
