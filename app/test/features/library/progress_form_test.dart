import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/library/presentation/library_sheets.dart';
import 'package:chapter/features/progress/domain/progress_mapper.dart';
import 'package:chapter/features/progress/domain/reading_position.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required double start,
    void Function(ReadingPosition)? onSubmit,
    EditionMetrics metrics = const EditionMetrics(format: 'paperback', pageCount: 300),
  }) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ChapterTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProgressForm(
              metrics: metrics,
              initialFraction: start,
              autofocus: false,
              onSubmit: onSubmit ?? (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  String page(WidgetTester tester) =>
      tester.widget<TextField>(find.byKey(const Key('progress-input'))).controller!.text;

  testWidgets('the page buttons move the page and saving uses it', (tester) async {
    ReadingPosition? saved;
    await pump(tester, start: 1 / 3, onSubmit: (p) => saved = p);
    expect(page(tester), '100');

    await tester.tap(find.byKey(const Key('progress-nudge-10')));
    await tester.pump();
    expect(page(tester), '110');

    await tester.tap(find.byKey(const Key('progress-nudge--1')));
    await tester.pump();
    expect(page(tester), '109');

    await tester.tap(find.byType(FilledButton));
    expect(saved, const ReadingPosition.page(page: 109));
  });

  testWidgets('the page buttons stop at the last page', (tester) async {
    await pump(tester, start: 295 / 300);
    await tester.tap(find.byKey(const Key('progress-nudge-10')));
    await tester.pump();
    expect(page(tester), '300');
  });

  testWidgets('the page buttons stop at the first page', (tester) async {
    await pump(tester, start: 0.01);
    expect(page(tester), '3');
    await tester.tap(find.byKey(const Key('progress-nudge--10')));
    await tester.pump();
    expect(page(tester), '0');
  });

  testWidgets('in Percent the buttons move the percent', (tester) async {
    ReadingPosition? saved;
    await pump(tester, start: 0.5, onSubmit: (p) => saved = p);
    await tester.tap(find.text('Percent'));
    await tester.pump();
    expect(page(tester), '50');
    await tester.tap(find.byKey(const Key('progress-nudge-10')));
    await tester.tap(find.byKey(const Key('progress-nudge-1')));
    await tester.pump();
    expect(page(tester), '61');
    expect(find.text('183 / 300 · 61%'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(saved, const ReadingPosition.percent(percent: 61));
  });

  const audible = EditionMetrics(format: 'audible', audioDurationSec: 10 * 3600 + 30 * 60);

  testWidgets('an audiobook takes time left, stepped by hours and minutes', (tester) async {
    ReadingPosition? saved;
    await pump(tester, start: 0.5, metrics: audible, onSubmit: (p) => saved = p);
    expect(find.text('Time left'), findsOneWidget);
    expect(find.text('Page'), findsNothing);
    expect(page(tester), '5h 15m');
    expect(find.text('5h 15m left of 10h 30m · 50%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('progress-nudge--1h')));
    await tester.tap(find.byKey(const Key('progress-nudge-+10m')));
    await tester.tap(find.byKey(const Key('progress-nudge--1m')));
    await tester.pump();
    expect(page(tester), '4h 24m');

    await tester.tap(find.byType(FilledButton));
    // 10h 30m long, 4h 24m left: 6h 6m listened.
    expect(saved, const ReadingPosition.audio(seconds: 6 * 3600 + 6 * 60));
  });

  testWidgets('time left stops at the whole length and at the end', (tester) async {
    await pump(tester, start: 0.02, metrics: audible);
    await tester.tap(find.byKey(const Key('progress-nudge-+1h')));
    await tester.pump();
    expect(page(tester), '10h 30m');
    await tester.enterText(find.byKey(const Key('progress-input')), '20m');
    await tester.tap(find.byKey(const Key('progress-nudge--1h')));
    await tester.pump();
    expect(page(tester), '0m');
  });

  testWidgets('typed time left: forms people write, and too much refused', (tester) async {
    ReadingPosition? saved;
    await pump(tester, start: 0, metrics: audible, onSubmit: (p) => saved = p);
    await tester.enterText(find.byKey(const Key('progress-input')), '5h15min');
    await tester.tap(find.byType(FilledButton));
    expect(saved, const ReadingPosition.audio(seconds: 5 * 3600 + 15 * 60));

    await tester.enterText(find.byKey(const Key('progress-input')), '11h');
    await tester.pump();
    expect(find.text('Enter a value within the book’s length.'), findsOneWidget);
  });
}
