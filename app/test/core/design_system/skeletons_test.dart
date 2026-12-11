import 'package:chapter/core/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

// A skeleton stands in for a widget: nothing should move when the content
// arrives. Each is measured against the real widget with one-line text, at
// every text size the app supports.

// Short words: the test font is wider than the app's, and a name that wraps
// is a different layout, not a mismatch.
const _book = BookCardData(title: 'Dune', author: 'Herbert');

Future<Size> _size(WidgetTester tester, Widget child, {required double scale}) async {
  await pumpThemed(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: 360, child: child),
    ),
    textScale: scale,
  );
  return tester.getSize(find.byKey(const Key('measured')));
}

void main() {
  for (final scale in [1.0, 1.3, 2.0]) {
    group('at ${scale}x text', () {
      testWidgets('a line of skeleton text is as tall as the text', (tester) async {
        for (final style in [
          ChapterTheme.light().textTheme.displayMedium,
          ChapterTheme.light().textTheme.titleLarge,
          ChapterTheme.light().textTheme.bodySmall,
        ]) {
          final text = await _size(
            tester,
            Text('Dune', key: const Key('measured'), style: style),
            scale: scale,
          );
          final skeleton = await _size(
            tester,
            SkeletonText(key: const Key('measured'), style: style),
            scale: scale,
          );
          expect(skeleton.height, text.height, reason: '$style');
        }
      });

      testWidgets('SkeletonListTile matches BookListTile', (tester) async {
        final real = await _size(
          tester,
          const BookListTile(key: Key('measured'), data: _book),
          scale: scale,
        );
        final skeleton = await _size(
          tester,
          const SkeletonListTile(key: Key('measured')),
          scale: scale,
        );
        expect(skeleton, real);
      });

      testWidgets('SkeletonListTile with meta matches a tile with a caption', (tester) async {
        final real = await _size(
          tester,
          const BookListTile(
            key: Key('measured'),
            data: BookCardData(title: 'Dune', author: 'Herbert', caption: 'Read'),
          ),
          scale: scale,
        );
        final skeleton = await _size(
          tester,
          const SkeletonListTile(key: Key('measured'), meta: true),
          scale: scale,
        );
        expect(skeleton, real);
      });

      testWidgets('SkeletonGridCard matches BookGridCard', (tester) async {
        final real = await _size(
          tester,
          const BookGridCard(key: Key('measured'), data: _book),
          scale: scale,
        );
        final skeleton = await _size(
          tester,
          const SkeletonGridCard(key: Key('measured')),
          scale: scale,
        );
        expect(skeleton, real);
      });

      testWidgets('SkeletonContinueReadingCard matches ContinueReadingCard', (tester) async {
        final real = await _size(
          tester,
          const ContinueReadingCard(
            key: Key('measured'),
            data: BookCardData(
              title: 'Dune',
              author: 'Herbert',
              progress: 0.4,
              progressLabel: '40%',
            ),
            resumeLabel: 'Go',
            secondaryLabel: 'Up',
          ),
          scale: scale,
        );
        final skeleton = await _size(
          tester,
          const SkeletonContinueReadingCard(key: Key('measured')),
          scale: scale,
        );
        expect(skeleton, real);
      });

      testWidgets('SkeletonReadingNowCard matches ReadingNowCard', (tester) async {
        final real = await _size(
          tester,
          const ReadingNowCard(
            key: Key('measured'),
            data: BookCardData(
              title: 'Dune',
              author: 'Herbert',
              progress: 0.4,
              progressLabel: '40%',
            ),
          ),
          scale: scale,
        );
        final skeleton = await _size(
          tester,
          const SkeletonReadingNowCard(key: Key('measured')),
          scale: scale,
        );
        expect(skeleton, real);
      });

      testWidgets('SkeletonSectionHeader matches ChapterSectionHeader', (tester) async {
        final real = await _size(
          tester,
          const ChapterSectionHeader(key: Key('measured'), title: 'Goals'),
          scale: scale,
        );
        final skeleton = await _size(
          tester,
          const SkeletonSectionHeader(key: Key('measured')),
          scale: scale,
        );
        expect(skeleton.height, real.height);
      });

      testWidgets('SkeletonTextField matches ChapterTextField', (tester) async {
        final real = await _size(
          tester,
          const ChapterTextField(
            key: Key('measured'),
            hint: 'Search',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          scale: scale,
        );
        final skeleton = await _size(
          tester,
          const SkeletonTextField(key: Key('measured')),
          scale: scale,
        );
        expect(skeleton.height, real.height);
      });
    });
  }
}
