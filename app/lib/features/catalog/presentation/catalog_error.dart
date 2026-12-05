import '../../../core/error/failure.dart';
import '../../../l10n/generated/app_localizations.dart';

/// What to tell the reader when the book catalog didn't answer: never a bare
/// "Something went wrong" for a cause we know (TD-66).
String catalogErrorMessage(AppLocalizations l10n, Object? error) => switch (error) {
  NotFoundFailure() => l10n.bookNotFound,
  // Offline or busy with nothing saved.
  NetworkFailure() || RateLimitedFailure() => l10n.catalogUnavailable,
  // The server refused this copy of the app (App Check) or the session.
  UnauthorizedFailure() => l10n.catalogNotVerified,
  _ => l10n.genericError,
};
