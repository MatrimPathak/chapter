import 'app/app_config.dart';
import 'bootstrap.dart';
import 'core/firebase/firebase_options_staging.dart';

/// Staging entry point, against the `chapter-reads-staging` project:
/// `flutter run --flavor staging -t lib/main_staging.dart` (Android installs
/// it beside the real app as "Chapter Staging"). See docs/08-staging.md.
Future<void> main() => bootstrap(AppConfig.staging(), StagingFirebaseOptions.currentPlatform);
