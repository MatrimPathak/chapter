import 'package:flutter/material.dart';

import '../../../core/design_system/tokens/chapter_colors.dart';

/// The colour roles the native widgets draw with, as ARGB ints, taken from
/// [c] exactly as the app's card and its parts take them:
/// - `card`: the card colour (`ChapterCard`: surface in dark, raised in light),
///   also the wash over the backdrop (`_CoverBackdrop`, at 72 %);
/// - `paper`: under the card; `line`: its outline (at 50 %);
/// - `ink`, `inkMuted`: title and secondary text;
/// - `accent`, `onAccent`: the Read button and the progress fill;
/// - `muted`: the Update button and the empty part of bars.
Map<String, int> widgetColors(ChapterColors c, Brightness brightness) => {
  'card': (brightness == Brightness.dark ? c.surface : c.surfaceRaised).toARGB32(),
  'paper': c.paper.toARGB32(),
  'line': c.line.toARGB32(),
  'ink': c.ink.toARGB32(),
  'inkMuted': c.inkMuted.toARGB32(),
  'accent': c.accent.toARGB32(),
  'onAccent': c.onAccent.toARGB32(),
  'muted': c.surfaceMuted.toARGB32(),
};

/// The featured card's colours for a cover's light and dark [schemes], as
/// `CoverThemed(tinted: true)` builds them.
Map<String, Object?> coverWidgetColors({required ColorScheme light, required ColorScheme dark}) => {
  'light': widgetColors(
    ChapterColors.fromScheme(light, base: ChapterColors.light, tinted: true),
    Brightness.light,
  ),
  'dark': widgetColors(
    ChapterColors.fromScheme(dark, base: ChapterColors.dark, tinted: true),
    Brightness.dark,
  ),
};
