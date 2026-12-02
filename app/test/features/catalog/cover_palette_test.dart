import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/catalog/presentation/cover_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _red = ColorScheme.fromSeed(
  seedColor: const Color(0xFFB3261E),
  dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
);

Future<void> _pump(
  WidgetTester tester, {
  required String? url,
  bool tinted = false,
  CoverSchemeLoader? loader,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [coverSchemeLoaderProvider.overrideWithValue(loader ?? (u, _) async => _red)],
      child: MaterialApp(
        theme: ChapterTheme.light(),
        home: Column(
          children: [
            const Text('outside'),
            CoverThemed(coverUrl: url, tinted: tinted, child: const Text('inside')),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

ThemeData _themeOf(WidgetTester tester, String text) => Theme.of(tester.element(find.text(text)));

void main() {
  testWidgets('a cover gives its child the cover colours, and only its child', (tester) async {
    await _pump(tester, url: 'https://covers/red.jpg');
    expect(_themeOf(tester, 'inside').colorScheme.primary, _red.primary);
    expect(
      _themeOf(tester, 'inside').extension<ChapterThemeExtension>()!.colors.accent,
      _red.primary,
    );
    expect(_themeOf(tester, 'outside').colorScheme.primary, ChapterColors.light.accent);
  });

  testWidgets('tinted cards carry a wash of the cover colour', (tester) async {
    await _pump(tester, url: 'https://covers/red.jpg', tinted: true);
    final card = _themeOf(tester, 'inside').cardTheme.color!;
    expect(card, isNot(_red.surfaceContainerLowest));
    expect(
      card,
      Color.alphaBlend(_red.primary.withValues(alpha: 0.14), _red.surfaceContainerLowest),
    );
  });

  testWidgets('no cover, or one that fails, keeps the app theme', (tester) async {
    await _pump(tester, url: null);
    expect(_themeOf(tester, 'inside').colorScheme.primary, ChapterColors.light.accent);
    await _pump(tester, url: 'https://covers/broken.jpg', loader: (_, _) async => null);
    expect(_themeOf(tester, 'inside').colorScheme.primary, ChapterColors.light.accent);
  });
}
