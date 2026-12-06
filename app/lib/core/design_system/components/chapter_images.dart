import 'package:flutter/widgets.dart';

/// Swaps where network pictures (covers, author photos) come from for
/// everything below it. The app doesn't use it: pictures load from the
/// network and are cached on disk. Tests put a blank in-memory picture here,
/// as they have no network or disk cache.
class ChapterImages extends InheritedWidget {
  const ChapterImages({required this.imageFor, required super.child, super.key});

  /// The picture to show for a URL.
  final ImageProvider Function(String url) imageFor;

  /// The swapped-in source, or null to load from the network.
  static ImageProvider Function(String url)? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChapterImages>()?.imageFor;

  @override
  bool updateShouldNotify(ChapterImages oldWidget) => imageFor != oldWidget.imageFor;
}
