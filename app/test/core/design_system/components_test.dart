import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/core/sync/sync_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

const _book = BookCardData(
  title: 'The Deal',
  author: 'Elle Kennedy',
  progress: 0.4675,
  progressLabel: 'p. 187 of 400 · 47%',
  caption: 'Last read 2 days ago',
  isApproximate: true,
);

const _editions = [
  EditionProgressData(label: 'Paperback', detail: '200/400', fraction: 0.5, percentLabel: '50%'),
  EditionProgressData(label: 'Hardcover', detail: '300/500', fraction: 0.6, percentLabel: '60%'),
  EditionProgressData(label: 'Audible', detail: '5h15m/10h30m', fraction: 0.5, percentLabel: '50%'),
];

Widget _gallery() => Padding(
  padding: const EdgeInsets.all(16),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ChapterButton(label: 'Primary', onPressed: () {}),
      ChapterButton(
        label: 'Secondary',
        onPressed: () {},
        variant: ChapterButtonVariant.secondary,
        icon: const Icon(Icons.add),
      ),
      const ChapterButton(label: 'Loading', onPressed: null, isLoading: true),
      const ChapterTextField(label: 'Search', hint: 'Title, author or ISBN'),
      const BookCover(title: 'The Deal', author: 'Elle Kennedy', width: 120),
      const BookCover(title: 'Tiny', width: 48),
      const BookGridCard(data: _book),
      const BookListTile(data: _book),
      ContinueReadingCard(data: _book, resumeLabel: 'Read', onResume: () {}),
      ContinueReadingCard(
        data: _book,
        resumeLabel: 'Read',
        secondaryLabel: 'Update progress',
        editionsTitle: 'Editions',
        editions: _editions,
        onResume: () {},
      ),
      const ChapterProgressBar(fraction: 0.5),
      const ChapterProgressRing(fraction: 0.25, center: Text('25%')),
      const RatingStars(rating: 3.5),
      RatingStars(rating: 4, onChanged: (_) {}),
      const ApproximateBadge(),
      const SyncBadge(status: SyncPending(3)),
      const SyncBadge(status: SyncOffline()),
      const SizedBox(
        height: 300,
        child: EmptyState(title: 'Empty', body: 'Nothing here yet.'),
      ),
      SizedBox(
        height: 200,
        child: ErrorState(message: 'Failed', retryLabel: 'Retry', onRetry: () {}),
      ),
      const LoadingSkeleton(width: 120),
      const LoadingSkeleton.cover(width: 60),
      const SkeletonContinueReadingCard(),
      const SkeletonGridRow(),
      const SkeletonListTiles(count: 2),
      const SkeletonHomeBookCard(),
      const SkeletonTextField(),
      const SkeletonChips(),
    ],
  ),
);

void main() {
  for (final (brightness, scale) in themeVariants) {
    testWidgets('component gallery renders without overflow ($brightness, ${scale}x)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      await pumpThemed(tester, _gallery(), brightness: brightness, textScale: scale);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Primary'), findsOneWidget);
    });
  }

  testWidgets('Continue reading lists each edition under the overall bar', (tester) async {
    await pumpThemed(
      tester,
      const ContinueReadingCard(
        data: _book,
        resumeLabel: 'Read',
        editionsTitle: 'Editions',
        editions: _editions,
      ),
    );
    expect(find.text('Editions'), findsOneWidget);
    expect(find.text('Paperback (200/400)'), findsOneWidget);
    expect(find.text('Hardcover (300/500)'), findsOneWidget);
    expect(find.text('Audible (5h15m/10h30m)'), findsOneWidget);
    expect(find.byType(ChapterProgressBar), findsNWidgets(4), reason: 'overall + 3 editions');
  });

  testWidgets('Continue reading without editions shows no list', (tester) async {
    await pumpThemed(
      tester,
      const ContinueReadingCard(data: _book, resumeLabel: 'Read', editionsTitle: 'Editions'),
    );
    expect(find.text('Editions'), findsNothing);
    expect(find.byType(ChapterProgressBar), findsOneWidget);
  });

  testWidgets('BookCover without artwork shows a labelled monogram', (tester) async {
    await pumpThemed(
      tester,
      const BookCover(title: 'The Deal', author: 'Elle Kennedy', width: 120),
    );
    expect(find.bySemanticsLabel('Cover of The Deal by Elle Kennedy'), findsOneWidget);
    expect(find.text('The Deal'), findsOneWidget);
  });

  testWidgets('approximate progress is announced to screen readers', (tester) async {
    await pumpThemed(tester, const BookListTile(data: _book));
    expect(find.bySemanticsLabel(RegExp('The Deal, by Elle Kennedy.*approximate')), findsOneWidget);
  });

  testWidgets('a book in the library shows its status on the cover', (tester) async {
    for (final mark in BookMark.values) {
      await pumpThemed(
        tester,
        BookGridCard(
          data: BookCardData(
            title: 'The Deal',
            author: 'Elle Kennedy',
            mark: mark,
            markLabel: mark.name,
          ),
          onTap: () {},
        ),
      );
      expect(find.byKey(ValueKey('book-mark-${mark.name}')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('The Deal, by Elle Kennedy, ${mark.name}')),
        findsOneWidget,
      );
    }
  });

  testWidgets('a book not in the library has no badge', (tester) async {
    await pumpThemed(tester, const BookListTile(data: BookCardData(title: 'The Deal')));
    expect(find.byKey(const ValueKey('book-mark-read')), findsNothing);
  });

  testWidgets('loading button is disabled', (tester) async {
    var taps = 0;
    await pumpThemed(
      tester,
      ChapterButton(label: 'Save', onPressed: () => taps++, isLoading: true),
    );
    await tester.tap(find.byType(FilledButton));
    expect(taps, 0);
  });

  group('RatingStars', () {
    test('normalizes to half steps within 0.5–5', () {
      expect(RatingStars.normalize(3.3), 3.5);
      expect(RatingStars.normalize(0.1), 0.5);
      expect(RatingStars.normalize(7), 5);
      expect(RatingStars.normalize(null), isNull);
    });

    testWidgets('tapping halves sets half and whole stars; same value clears', (tester) async {
      double? value = 2;
      await pumpThemed(
        tester,
        StatefulBuilder(
          builder: (context, setState) =>
              RatingStars(rating: value, onChanged: (v) => setState(() => value = v)),
        ),
      );
      final fourth = find.byType(GestureDetector).at(6); // star 4, left half
      await tester.tap(fourth);
      await tester.pump();
      expect(value, 3.5);

      await tester.tap(find.byType(GestureDetector).at(7)); // star 4, right half
      await tester.pump();
      expect(value, 4);

      await tester.tap(find.byType(GestureDetector).at(7));
      await tester.pump();
      expect(value, isNull);
    });
  });

  testWidgets('nav bar marks the emphasized item and reports selection', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ChapterTheme.light(),
        home: Scaffold(
          bottomNavigationBar: ChapterNavBar(
            selectedIndex: 0,
            onSelected: (i) => selected = i,
            items: const [
              ChapterNavItem(label: 'Home', icon: Icons.home_outlined, selectedIcon: Icons.home),
              ChapterNavItem(label: 'Library', icon: Icons.book_outlined, selectedIcon: Icons.book),
              ChapterNavItem(label: 'Read', icon: Icons.timer_outlined, selectedIcon: Icons.timer),
              ChapterNavItem(label: 'Search', icon: Icons.search, selectedIcon: Icons.search),
              ChapterNavItem(
                label: 'Profile',
                icon: Icons.person_outline,
                selectedIcon: Icons.person,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Read'));
    expect(selected, 2);
  });

  testWidgets('SkeletonScreen is a skeleton announced as loading', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ChapterTheme.light(),
        home: const Scaffold(
          body: SkeletonScreen(label: 'Loading', children: [SkeletonListTiles()]),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(SkeletonListTile), findsNWidgets(6));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });

  testWidgets('skeletons pulse, and keep still when motion is reduced', (tester) async {
    ChapterSkeleton.animate = true;
    addTearDown(() => ChapterSkeleton.animate = false);
    await pumpThemed(tester, const SkeletonPulse(child: SkeletonBookTile()));
    double opacity() => tester
        .widget<FadeTransition>(
          find
              .descendant(of: find.byType(SkeletonBookTile), matching: find.byType(FadeTransition))
              .first,
        )
        .opacity
        .value;
    final first = opacity();
    await tester.pump(const Duration(milliseconds: 450));
    expect(opacity(), isNot(first));

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Theme(
            data: ChapterTheme.light(),
            child: const SkeletonPulse(child: SkeletonBookTile()),
          ),
        ),
      ),
    );
    final still = opacity();
    await tester.pump(const Duration(milliseconds: 450));
    expect(opacity(), still);
    expect(still, 1);
  });
}
