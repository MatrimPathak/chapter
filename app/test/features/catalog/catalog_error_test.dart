import 'package:chapter/core/error/failure.dart';
import 'package:chapter/features/catalog/presentation/catalog_error.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('names every known catalog failure instead of "Something went wrong"', () {
    expect(catalogErrorMessage(l10n, const NotFoundFailure('x')), l10n.bookNotFound);
    expect(catalogErrorMessage(l10n, const NetworkFailure('x')), l10n.catalogUnavailable);
    expect(catalogErrorMessage(l10n, const RateLimitedFailure('x')), l10n.catalogUnavailable);
    // App Check refused this copy of the app (TD-66).
    expect(catalogErrorMessage(l10n, const UnauthorizedFailure('x')), l10n.catalogNotVerified);
    expect(catalogErrorMessage(l10n, StateError('x')), l10n.genericError);
  });
}
