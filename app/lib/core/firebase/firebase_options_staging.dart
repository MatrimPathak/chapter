import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Staging Firebase options for `chapter-reads-staging` (docs/08-staging.md).
///
/// Like production's, these identify the project and aren't secrets. Fill in
/// the empty values from `firebase apps:sdkconfig ANDROID|IOS APP_ID
/// --project chapter-reads-staging`. Until then the staging build stops at
/// start-up with [StagingNotConfigured], rather than half-working.
abstract final class StagingFirebaseOptions {
  static const projectId = 'chapter-reads-staging';

  static const _android = FirebaseOptions(
    apiKey: '',
    appId: '',
    messagingSenderId: '',
    projectId: projectId,
  );

  static const _ios = FirebaseOptions(
    apiKey: '',
    appId: '',
    messagingSenderId: '',
    projectId: projectId,
    iosBundleId: 'com.chapterreads.chapter',
  );

  static FirebaseOptions get currentPlatform =>
      checked(defaultTargetPlatform == TargetPlatform.iOS ? _ios : _android);

  /// [options], or [StagingNotConfigured] when a value is still empty.
  @visibleForTesting
  static FirebaseOptions checked(FirebaseOptions options) {
    final empty = [
      if (options.apiKey.isEmpty) 'apiKey',
      if (options.appId.isEmpty) 'appId',
      if (options.messagingSenderId.isEmpty) 'messagingSenderId',
    ];
    if (empty.isNotEmpty) throw StagingNotConfigured(empty);
    return options;
  }
}

/// The staging Firebase options haven't been filled in yet.
final class StagingNotConfigured implements Exception {
  const StagingNotConfigured(this.fields);
  final List<String> fields;

  @override
  String toString() =>
      'Staging Firebase options are empty (${fields.join(', ')}). Fill in '
      'lib/core/firebase/firebase_options_staging.dart from `firebase apps:sdkconfig '
      '--project chapter-reads-staging` (docs/08-staging.md).';
}
