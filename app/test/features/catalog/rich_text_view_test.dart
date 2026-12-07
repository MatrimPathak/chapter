import 'package:chapter/app/providers.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/catalog/presentation/rich_text_view.dart';
import 'package:chapter/features/integrations/data/platform_ports.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Opener implements LinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

Map<String, dynamic> _p(List<Map<String, dynamic>> content, {String type = 'paragraph'}) => {
  'type': type,
  'content': content,
};

void main() {
  late _Opener opener;

  Future<void> pump(WidgetTester tester, Widget child) {
    opener = _Opener();
    return tester.pumpWidget(
      ProviderScope(
        overrides: [linkOpenerProvider.overrideWithValue(opener)],
        child: MaterialApp(
          theme: ChapterTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }

  TextStyle? styleOf(WidgetTester tester, String text) {
    TextStyle? found;
    for (final t in tester.widgetList<RichText>(find.byType(RichText))) {
      t.text.visitChildren((span) {
        if (span is TextSpan && span.text == text) found = span.style;
        return found == null;
      });
    }
    return found;
  }

  testWidgets('shows marks, line breaks, headings, quotes and lists', (tester) async {
    await pump(
      tester,
      RichTextView([
        _p([
          {'text': 'Lethal.', 'bold': true},
          {'br': true},
          {'text': 'Loyal.', 'italic': true},
          {'text': 'Old', 'strike': true, 'underline': true},
        ]),
        _p([
          {'text': 'Praise'},
        ], type: 'heading3'),
        _p([
          {'text': 'Wow'},
        ], type: 'quote'),
        const {
          'type': 'orderedList',
          'items': [
            {
              'content': [
                {'text': 'One'},
              ],
            },
            {
              'content': [
                {'text': 'Two'},
              ],
            },
          ],
        },
        const {'type': 'rule'},
        // Not known to this version.
        _p([
          {'text': 'Later'},
        ], type: 'aside'),
      ]),
    );
    expect(find.text('Lethal.\nLoyal.Old', findRichText: true), findsOneWidget);
    expect(styleOf(tester, 'Lethal.')?.fontWeight, FontWeight.w700);
    expect(styleOf(tester, 'Loyal.')?.fontStyle, FontStyle.italic);
    expect(styleOf(tester, 'Old')?.decoration?.contains(TextDecoration.lineThrough), isTrue);
    for (final text in ['Praise', 'Wow', '2.', 'Two', 'Later']) {
      expect(find.text(text, findRichText: true), findsOneWidget, reason: text);
    }
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('opens web links, and no other kind', (tester) async {
    await pump(
      tester,
      RichTextView([
        _p([
          {'text': 'Site', 'link': 'https://example.com/a'},
        ]),
        _p([
          {'text': 'Bad', 'link': 'javascript:alert(1)'},
        ]),
      ]),
    );
    await tester.tapOnText(find.textRange.ofSubstring('Site'));
    expect(opener.opened, [Uri.parse('https://example.com/a')]);
    expect(styleOf(tester, 'Bad')?.decoration, isNull);
  });

  testWidgets('a long formatted text is cut short until Show more', (tester) async {
    final text = 'Word ' * 200;
    await pump(
      tester,
      ExpandableText(
        text: text,
        rich: [
          _p([
            {'text': text, 'bold': true},
          ]),
        ],
      ),
    );
    final short = tester.getSize(find.byType(ExpandableText)).height;
    await tester.tap(find.text('Show more'));
    await tester.pump();
    expect(tester.getSize(find.byType(ExpandableText)).height, greaterThan(short));
    expect(find.text('Show less'), findsOneWidget);
  });
}
