import 'dart:io';

import 'package:chapter/core/design_system/tokens/chapter_colors.dart';
import 'package:chapter/features/home_widget/application/widget_colors.dart';
import 'package:chapter/features/home_widget/domain/widget_snapshot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('roles are taken as the app card takes them', () {
    final light = widgetColors(ChapterColors.light, Brightness.light);
    final dark = widgetColors(ChapterColors.dark, Brightness.dark);
    // ChapterCard: raised in light, surface in dark.
    expect(light['card'], ChapterColors.light.surfaceRaised.toARGB32());
    expect(dark['card'], ChapterColors.dark.surface.toARGB32());
    expect(light['accent'], ChapterColors.light.accent.toARGB32());
    expect(light['muted'], ChapterColors.light.surfaceMuted.toARGB32());
    expect(light.keys, ['card', 'paper', 'line', 'ink', 'inkMuted', 'accent', 'onAccent', 'muted']);
  });

  test("a cover's colours are tinted as the featured card's", () {
    final light = ColorScheme.fromSeed(seedColor: const Color(0xFF8B2E2E));
    final dark = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8B2E2E),
      brightness: Brightness.dark,
    );
    final colors = coverWidgetColors(light: light, dark: dark);
    final expected = ChapterColors.fromScheme(light, base: ChapterColors.light, tinted: true);
    expect((colors['light']! as Map)['accent'], expected.accent.toARGB32());
    expect((colors['light']! as Map)['card'], expected.surfaceRaised.toARGB32());
    expect(colors.keys, ['light', 'dark']);
  });

  test('the monogram colour is the one the app picks', () {
    expect(monogramIndex('The Deal'), 'The Deal'.hashCode.abs() % 5);
    for (final t in ['', 'A', 'The Deal', 'Fourth Wing']) {
      expect(monogramIndex(t), inInclusiveRange(0, 4));
    }
  });

  // The native widgets can't read Dart, so they carry the same colours.
  group('Android widget colours match ChapterColors', () {
    const res = 'android/app/src/main/res';
    const kotlin = 'android/app/src/main/kotlin/com/chapterreads/chapter/widget/WidgetPalette.kt';

    String hex(Color c) => c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();

    Map<String, String> xml(String path) => {
      for (final m in RegExp(
        r'<color name="widget_(\w+)">#([0-9A-Fa-f]+)</color>',
      ).allMatches(File(path).readAsStringSync()))
        m[1]!: m[2]!.length == 6 ? 'FF${m[2]!.toUpperCase()}' : m[2]!.toUpperCase(),
    };

    for (final (name, c, folder) in [
      ('light', ChapterColors.light, 'values'),
      ('dark', ChapterColors.dark, 'values-night'),
    ]) {
      test(name, () {
        final card = name == 'light' ? c.surfaceRaised : c.surface;
        final expected = {
          'paper': hex(c.paper),
          'card': hex(card),
          'line': hex(c.line),
          'ink': hex(c.ink),
          'ink_muted': hex(c.inkMuted),
          'accent': hex(c.accent),
          'on_accent': hex(c.onAccent),
          'muted': hex(c.surfaceMuted),
          'on_badge': hex(c.paper),
        };
        final found = xml('$res/$folder/colors.xml');
        for (final e in expected.entries) {
          expect(found[e.key], e.value, reason: 'widget_${e.key}');
        }
        expect(found['badge'], hex(c.ink.withValues(alpha: 0.85)), reason: 'badge');

        final source = File(kotlin).readAsStringSync();
        final block = RegExp(
          'val ${name.toUpperCase()} =\\s*WidgetColors\\((.*?)\\n\\s*\\)',
          dotAll: true,
        ).firstMatch(source)![1]!;
        final kt = {
          for (final m in RegExp(r'(\w+) = 0x([0-9A-F]{8})').allMatches(block)) m[1]!: m[2]!,
        };
        expect(kt, {
          'card': hex(card),
          'paper': hex(c.paper),
          'line': hex(c.line),
          'ink': hex(c.ink),
          'inkMuted': hex(c.inkMuted),
          'accent': hex(c.accent),
          'onAccent': hex(c.onAccent),
          'muted': hex(c.surfaceMuted),
        });

        final placeholders = RegExp(
          'PLACEHOLDERS_${name.toUpperCase()} =\\s*intArrayOf\\((.*?)\\)\\s*\\n',
          dotAll: true,
        ).firstMatch(source)![1]!;
        expect(
          [for (final m in RegExp(r'0x([0-9A-F]{8})').allMatches(placeholders)) m[1]],
          [for (final p in c.coverPlaceholders) hex(p)],
        );
      });
    }
  });
}
