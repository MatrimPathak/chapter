import 'dart:math' as math;

import 'package:chapter/core/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG 2.x relative luminance contrast ratio.
double contrast(Color a, Color b) {
  double channel(double c) =>
      c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double luminance(Color c) =>
      0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  final la = luminance(a);
  final lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, c) in [('light', ChapterColors.light), ('dark', ChapterColors.dark)]) {
    group('$name palette meets WCAG AA', () {
      final pairs = {
        'ink on paper': (c.ink, c.paper, 4.5),
        'ink on surface': (c.ink, c.surface, 4.5),
        'muted on paper': (c.inkMuted, c.paper, 4.5),
        'muted on surface': (c.inkMuted, c.surface, 4.5),
        'onAccent on accent': (c.onAccent, c.accent, 4.5),
        'accent on paper': (c.accent, c.paper, 4.5),
        'accent text on accentSoft': (c.accent, c.accentSoft, 3.0),
        'ink on accentSoft': (c.ink, c.accentSoft, 4.5),
        'error on paper': (c.error, c.paper, 4.5),
        'ink on raised surface': (c.ink, c.surfaceRaised, 4.5),
        'muted on raised surface': (c.inkMuted, c.surfaceRaised, 4.5),
        'onHighlight on highlight': (c.onHighlight, c.highlight, 4.5),
        'highlight on paper': (c.highlight, c.paper, 4.5),
        'onHighlightSoft on highlightSoft': (c.onHighlightSoft, c.highlightSoft, 4.5),
        'ink on cover placeholders': (c.ink, c.coverPlaceholders.first, 4.5),
      };
      pairs.forEach((label, pair) {
        test(label, () {
          final ratio = contrast(pair.$1, pair.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(pair.$3),
            reason: '$label = ${ratio.toStringAsFixed(2)}',
          );
        });
      });
      test('ink on every cover placeholder', () {
        for (final bg in c.coverPlaceholders) {
          expect(contrast(c.ink, bg), greaterThanOrEqualTo(4.5));
        }
      });
    });
  }

  // Colours taken from book covers: a spread of seeds standing in for covers.
  const seeds = {
    'red': Color(0xFFB3261E),
    'yellow': Color(0xFFF2D024),
    'teal': Color(0xFF00897B),
    'navy': Color(0xFF1A237E),
    'pink': Color(0xFFF48FB1),
    'grey': Color(0xFF808080),
  };
  for (final brightness in Brightness.values) {
    for (final MapEntry(key: name, value: seed) in seeds.entries) {
      for (final tinted in [false, true]) {
        test(
          'cover colours ($name, ${brightness.name}${tinted ? ', tinted' : ''}) meet WCAG AA',
          () {
            final scheme = ColorScheme.fromSeed(
              seedColor: seed,
              brightness: brightness,
              dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
            );
            final base = brightness == Brightness.light ? ChapterColors.light : ChapterColors.dark;
            final c = ChapterColors.fromScheme(scheme, base: base, tinted: tinted);
            final card = brightness == Brightness.dark ? c.surface : c.surfaceRaised;
            final pairs = {
              'ink on paper': (c.ink, c.paper, 4.5),
              'ink on surface': (c.ink, c.surface, 4.5),
              'ink on raised surface': (c.ink, c.surfaceRaised, 4.5),
              'muted on surface': (c.inkMuted, c.surface, 4.5),
              'muted on raised surface': (c.inkMuted, c.surfaceRaised, 4.5),
              'onAccent on accent': (c.onAccent, c.accent, 4.5),
              'accent on raised surface': (c.accent, c.surfaceRaised, 3.0),
              'onHighlight on highlight': (c.onHighlight, c.highlight, 4.5),
              'onHighlightSoft on highlightSoft': (c.onHighlightSoft, c.highlightSoft, 4.5),
              'ink on muted fill': (c.ink, c.surfaceMuted, 4.5),
              'ink on accentSoft': (c.ink, c.accentSoft, 4.5),
              'accent text on accentSoft': (c.accent, c.accentSoft, 3.0),
              // Progress bars: the filled part against the empty track (WCAG
              // non-text 3:1), and the empty track still visible on the card.
              'progress fill on track': (c.accent, c.surfaceMuted, 3.0),
              if (tinted) 'progress track on card': (c.surfaceMuted, card, 1.4),
            };
            pairs.forEach((label, pair) {
              final ratio = contrast(pair.$1, pair.$2);
              expect(
                ratio,
                greaterThanOrEqualTo(pair.$3),
                reason: '$label = ${ratio.toStringAsFixed(2)}',
              );
            });
          },
        );
      }
    }
  }
}
