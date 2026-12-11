import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';

/// Builds a colour scheme from the cover at a URL, or `null` if it can't.
typedef CoverSchemeLoader = Future<ColorScheme?> Function(String url, Brightness brightness);

/// Decodes the cover (from the image cache when it's been shown) and lets
/// Material's generator pick a scheme close to its main colour. Tests
/// override it: there is no network there.
final coverSchemeLoaderProvider = Provider<CoverSchemeLoader>((_) => loadCoverScheme);

Future<ColorScheme?> loadCoverScheme(String url, Brightness brightness) async {
  try {
    return await ColorScheme.fromImageProvider(
      provider: CachedNetworkImageProvider(url),
      brightness: brightness,
      // Stays closer to the cover's own colour than the default tonal spot.
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ).timeout(const Duration(seconds: 10));
  } on Object {
    // A cover that won't load or decode keeps the normal theme.
    return null;
  }
}

/// The cover's scheme per URL and brightness. Kept for the session once
/// built, so returning to a book doesn't decode its cover again; a failure
/// isn't kept and is tried again next time.
final coverSchemeProvider = FutureProvider.autoDispose.family<ColorScheme?, (String, Brightness)>((
  ref,
  key,
) async {
  final scheme = await ref.watch(coverSchemeLoaderProvider)(key.$1, key.$2);
  if (scheme != null) ref.keepAlive();
  return scheme;
});

/// Gives [child] Chapter's theme in the colours of the cover at [coverUrl].
/// Until they're ready, or with no cover, [child] keeps the current theme;
/// then the colours switch in. When the cover changes, the last one's colours
/// stay until the new ones are ready, so nothing flashes in between. With [tinted], cards take the cover's colour too.
class CoverThemed extends ConsumerStatefulWidget {
  const CoverThemed({required this.coverUrl, required this.child, super.key, this.tinted = false});

  final String? coverUrl;
  final bool tinted;
  final Widget child;

  @override
  ConsumerState<CoverThemed> createState() => _CoverThemedState();
}

class _CoverThemedState extends ConsumerState<CoverThemed> {
  ColorScheme? _last;

  ColorScheme? _scheme(Brightness brightness) {
    final url = widget.coverUrl;
    if (url == null || url.isEmpty) return null;
    final next = ref.watch(coverSchemeProvider((url, brightness)));
    if (next.isLoading && !next.hasValue) {
      return _last?.brightness == brightness ? _last : null;
    }
    return next.value;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = _last = _scheme(theme.brightness);
    // Always the same widget, so [child] keeps its state when colours arrive.
    // Not animated: the app's theme is localized and a fresh one isn't, and
    // their text styles can't be interpolated.
    return Theme(
      data: scheme == null
          ? theme
          : ChapterTheme.fromColors(
              ChapterColors.fromScheme(scheme, base: context.chapterColors, tinted: widget.tinted),
              theme.brightness,
            ),
      child: widget.child,
    );
  }
}
