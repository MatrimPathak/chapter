import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../library/domain/library_models.dart';
import '../../library/presentation/library_providers.dart';
import '../domain/bookstores.dart';

/// Books on the wishlist, newest first. Safe to watch while signed out.
final wishlistProvider = StreamProvider<List<LibraryEntry>>(
  (ref) => userScoped(ref, const [], (r) => r.watchWishlist()),
);

/// Work ids on the wishlist, for quick "is it wished for?" checks.
final wishlistIdsProvider = Provider<Set<String>>(
  (ref) => {for (final e in ref.watch(wishlistProvider).value ?? const <LibraryEntry>[]) e.workId},
);

/// The phone's region, e.g. "IN". Overridable in tests.
final deviceRegionProvider = Provider<String?>(
  (ref) => PlatformDispatcher.instance.locale.countryCode,
);

/// Country whose bookstores Buy offers: the reader's choice, else the phone's.
final storeCountryProvider = Provider<String?>(
  (ref) => storeCountry(
    chosen: ref.watch(preferencesProvider).value?.storeCountry,
    deviceRegion: ref.watch(deviceRegionProvider),
  ),
);
