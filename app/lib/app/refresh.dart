import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../features/catalog/domain/catalog_repository.dart';
import '../features/catalog/presentation/catalog_detail_providers.dart';
import '../features/catalog/presentation/search_controller.dart';
import '../features/discover/presentation/discover_providers.dart';
import '../features/library/presentation/library_providers.dart';
import '../features/series_progress/presentation/series_progress_section.dart';
import 'providers.dart';

/// Everything that shows the catalogue's details asks for them again.
Future<void> refreshShownBooks(
  CatalogRepository catalog,
  void Function(ProviderOrFamily) invalidate,
) async {
  final lists = catalog.forgetLists();
  <ProviderOrFamily>[workDetailProvider, shelfDetailsProvider].forEach(invalidate);
  await lists;
  <ProviderOrFamily>[
    trendingProvider,
    similarBooksProvider,
    discoverSeriesProvider,
    seriesCatalogProvider,
    seriesDetailProvider,
    authorDetailProvider,
    editionLengthRefreshProvider,
  ].forEach(invalidate);
}

/// Pull to refresh, on every screen: sends changes still waiting (and retries
/// ones the server refused), and has everything from the catalogue fetched
/// again — books, editions' lengths, authors, series and Discover's lists.
/// The reader's own library is live already. Completes once [reload], the
/// screen's own content, has loaded again, so the spinner stays till then.
Future<void> refreshEverything(WidgetRef ref, {Future<Object?> Function()? reload}) async {
  final sync = ref.read(syncEngineProvider);
  await Future.wait([
    sync.retryRejected().then((_) => sync.flush()),
    refreshShownBooks(ref.read(catalogRepositoryProvider), ref.invalidate),
  ]);
  if (reload != null) {
    try {
      await reload();
    } on Object {
      // The screen shows its own error state.
    }
  }
}

/// [child] with pull to refresh that runs [refreshEverything].
class RefreshEverything extends ConsumerWidget {
  const RefreshEverything({required this.child, this.reload, this.nested = false, super.key})
    : fill = false;

  /// For a [child] that doesn't scroll, such as an empty state: it fills the
  /// screen and can still be pulled.
  const RefreshEverything.fill({required this.child, this.reload, super.key})
    : fill = true,
      nested = false;

  final Widget child;
  final Future<Object?> Function()? reload;
  final bool fill;

  /// The list that scrolls is inside swipeable pages (Library's shelves, a
  /// TabBarView): the pull follows the list in the page shown, one level in.
  final bool nested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final behavior = ScrollConfiguration.of(context);
    return RefreshIndicator(
      onRefresh: () => refreshEverything(ref, reload: reload),
      notificationPredicate: nested
          ? (n) => n.depth == 1 && n.metrics.axis == Axis.vertical
          : defaultScrollNotificationPredicate,
      // So a page shorter than the screen can still be pulled. On top of the
      // platform's own physics, so a page still stops at its ends (Android
      // clamps; the indicator shows instead of the page moving down).
      child: ScrollConfiguration(
        behavior: behavior.copyWith(
          physics: AlwaysScrollableScrollPhysics(parent: behavior.getScrollPhysics(context)),
        ),
        child: fill ? _filled(behavior) : child,
      ),
    );
  }

  /// [child] centred in the whole screen, which scrolls as one: a scroll view
  /// of its own (an empty state has one) would take the pull instead.
  Widget _filled(ScrollBehavior behavior) => CustomScrollView(
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: ScrollConfiguration(
          behavior: behavior.copyWith(physics: const NeverScrollableScrollPhysics()),
          child: child,
        ),
      ),
    ],
  );
}
