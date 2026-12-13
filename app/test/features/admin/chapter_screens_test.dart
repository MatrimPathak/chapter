import 'dart:typed_data';

import 'package:chapter/app/providers.dart';
import 'package:chapter/app/router/routes.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/admin/data/admin_repository.dart';
import 'package:chapter/features/admin/domain/chapter_catalogue.dart';
import 'package:chapter/features/admin/domain/chapter_forms.dart';
import 'package:chapter/features/admin/presentation/admin_providers.dart';
import 'package:chapter/features/admin/presentation/admin_screens.dart';
import 'package:chapter/features/admin/presentation/chapter_book_screens.dart';
import 'package:chapter/features/admin/presentation/chapter_people_screens.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_catalog.dart';

final _blankPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

const _bookId = '01a1a6e7-6503-7188-8dc5-12ed96efef6a';

Map<String, dynamic> _book({String id = _bookId, String title = 'The Deal'}) => {
  'id': id,
  'title': title,
  'authors': [
    {'id': 'a1', 'name': 'Elle Kennedy'},
  ],
  'genres': ['Romance'],
  'series': [
    {'seriesId': 's1', 'name': 'Off-Campus', 'position': 1, 'isPrimary': true},
  ],
  'editions': [
    {'id': 'e1', 'format': 'paperback', 'isbn13': '9780306406157'},
  ],
  'defaultEditionId': 'e1',
};

/// Pumps the admin screens at [location] with [remote] behind them.
Future<void> pumpAdmin(WidgetTester tester, FakeCatalogRemote remote, String location) async {
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(path: AppRoutes.admin, builder: (_, _) => const AdminScreen()),
      GoRoute(
        path: AppRoutes.adminBooks,
        builder: (_, _) => const ChapterListScreen(kind: ChapterKind.books),
      ),
      GoRoute(
        path: AppRoutes.adminAuthors,
        builder: (_, _) => const ChapterListScreen(kind: ChapterKind.authors),
      ),
      GoRoute(
        path: AppRoutes.adminSeriesList,
        builder: (_, _) => const ChapterListScreen(kind: ChapterKind.series),
      ),
      GoRoute(
        path: AppRoutes.adminChapterBookPattern,
        builder: (_, s) => ChapterBookScreen(
          id: s.uri.queryParameters['id'],
          partOf: s.uri.queryParameters['part'],
        ),
      ),
      GoRoute(
        path: AppRoutes.adminChapterAuthorPattern,
        builder: (_, s) => ChapterAuthorScreen(id: s.uri.queryParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.adminChapterSeriesPattern,
        builder: (_, s) => ChapterSeriesScreen(id: s.uri.queryParameters['id']),
      ),
    ],
  );
  addTearDown(router.dispose);
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChapterImages(
      imageFor: (_) => MemoryImage(_blankPng),
      child: ProviderScope(
        retry: (_, _) => null,
        overrides: [
          adminRepositoryProvider.overrideWithValue(AdminRepository(remote)),
          catalogRepositoryProvider.overrideWithValue(FakeCatalogRepository()),
          isAdminProvider.overrideWith((ref) async => true),
        ],
        child: MaterialApp.router(
          theme: ChapterTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  late FakeCatalogRemote remote;

  setUp(() {
    remote = FakeCatalogRemote();
    remote.handlers['adminStats'] = (_) => {
      'chapterBooks': 12,
      'chapterAuthors': 4,
      'chapterSeries': 2,
    };
    remote.handlers['chapterFind'] = (data) => switch (data['kind']) {
      'books' => {
        'results': [_book()],
      },
      'authors' => {
        'results': [
          {'id': 'a1', 'name': 'Elle Kennedy', 'disambiguation': 'the romance writer'},
        ],
      },
      _ => {
        'results': [
          {'id': 's1', 'name': 'Off-Campus', 'isCompleted': true, 'plannedCount': 5},
        ],
      },
    };
  });

  testWidgets('Admin has no catalogue switch: every reader uses Chapter\'s', (tester) async {
    await pumpAdmin(tester, remote, AppRoutes.admin);
    expect(find.byKey(const Key('admin-use-chapter')), findsNothing);
    expect(find.byKey(const Key('admin-your-books')), findsOneWidget);
    expect(remote.calls.map((c) => c.$1), isNot(contains('adminCatalogSource')));
  });

  testWidgets('Admin shows your books, authors and series with their counts', (tester) async {
    await pumpAdmin(tester, remote, AppRoutes.admin);
    for (final (key, count) in [
      ('admin-your-books', '12'),
      ('admin-authors', '4'),
      ('admin-series', '2'),
    ]) {
      expect(find.descendant(of: find.byKey(Key(key)), matching: find.text(count)), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('admin-authors')));
    await tester.pumpAndSettle();
    expect(find.text('Elle Kennedy'), findsOneWidget);
    expect(find.text('the romance writer'), findsOneWidget);
  });

  testWidgets('the lists search your catalogue and open each record', (tester) async {
    await pumpAdmin(tester, remote, AppRoutes.adminSeriesList);
    expect(find.text('Off-Campus'), findsOneWidget);
    expect(find.text('Complete · 5 main books'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chapter-search')), 'off');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(remote.calls.where((c) => c.$1 == 'chapterFind').last.$2, {
      'kind': 'series',
      'text': 'off',
    });

    remote.handlers['chapterGet'] = (_) => {
      'series': {'id': 's1', 'name': 'Off-Campus', 'isCompleted': true, 'plannedCount': 5},
      'entries': [
        {
          'book': {
            'id': _bookId,
            'title': 'The Deal',
            'authors': ['Elle Kennedy'],
          },
          'position': 1,
          'isPrimary': true,
        },
      ],
    };
    await tester.tap(find.text('Off-Campus'));
    await tester.pumpAndSettle();
    expect(find.text('Edit series'), findsOneWidget);
    expect(find.text('Books in order'), findsOneWidget);
    expect(find.textContaining('Book 1'), findsOneWidget);
  });

  testWidgets('adding a book with a new author made from the picker', (tester) async {
    remote.handlers['chapterUpsertAuthor'] = (data) => {
      'author': {'id': 'a9', 'name': (data['fields']! as Map)['name']},
    };
    remote.handlers['chapterUpsertBook'] = (_) => {'work': _book(id: 'new-book')};
    remote.handlers['chapterGet'] = (_) => {'work': _book(id: 'new-book')};
    await pumpAdmin(tester, remote, AppRoutes.adminChapterBook(null));
    expect(find.text('Edition 1'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chapter-field-title')), 'The Mistake');
    await tester.enterText(find.byKey(const Key('chapter-field-genres')), 'Romance;Sports;');
    await tester.pump();
    expect(find.byKey(const Key('chip-genres-Romance')), findsOneWidget);
    expect(find.byKey(const Key('chip-genres-Sports')), findsOneWidget);

    await tester.tap(find.byKey(const Key('chapter-add-author')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('record-picker-search')), 'Jane Doe');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Add “Jane Doe” as a new author'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pick-add-new')));
    await tester.pumpAndSettle();
    // The full author form, with the typed name.
    expect(find.text('Add an author'), findsWidgets);
    await tester.enterText(find.byKey(const Key('chapter-field-birthDate')), '1980');
    await tester.tap(find.byKey(const Key('chapter-save')));
    await tester.pumpAndSettle();
    expect(remote.calls.firstWhere((c) => c.$1 == 'chapterUpsertAuthor').$2, {
      'fields': {'name': 'Jane Doe', 'birthDate': '1980'},
    });
    expect(find.byKey(const Key('chapter-author-chip-a9')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chapter-field-edition0-isbn')), '9780306406157');
    await tester.ensureVisible(find.byKey(const Key('chapter-save')));
    await tester.tap(find.byKey(const Key('chapter-save')));
    await tester.pumpAndSettle();
    expect(remote.calls.firstWhere((c) => c.$1 == 'chapterUpsertBook').$2, {
      'fields': {
        'title': 'The Mistake',
        'authors': [
          {'name': 'Jane Doe', 'id': 'a9'},
        ],
        'genres': ['Romance', 'Sports'],
        'editions': [
          {'isbn': '9780306406157', 'format': 'paperback'},
        ],
      },
    });
    // Then the saved book opens, with its editions to manage.
    expect(find.text('Edit book'), findsOneWidget);
    expect(find.byKey(const Key('chapter-add-edition')), findsOneWidget);
  });

  testWidgets('editions show what they use when empty as placeholders', (tester) async {
    await pumpAdmin(tester, remote, AppRoutes.adminChapterBook(null));
    String? hintOf(String key) => tester
        .widget<TextField>(
          find.descendant(
            of: find.byKey(Key('chapter-field-$key')),
            matching: find.byType(TextField),
          ),
        )
        .decoration
        ?.hintText;
    InputDecoration decorationOf(String key) => tester
        .widget<TextField>(
          find.descendant(
            of: find.byKey(Key('chapter-field-$key')),
            matching: find.byType(TextField),
          ),
        )
        .decoration!;

    await tester.enterText(find.byKey(const Key('chapter-field-title')), 'The Deal');
    await tester.enterText(find.byKey(const Key('chapter-field-subtitle')), 'Off-Campus 1');
    await tester.pump();
    // Edition 1 follows the book, with its label kept above so the hint shows.
    expect(hintOf('edition0-title'), 'The Deal');
    expect(hintOf('edition0-subtitle'), 'Off-Campus 1');
    expect(decorationOf('edition0-title').floatingLabelBehavior, FloatingLabelBehavior.always);

    await tester.enterText(find.byKey(const Key('chapter-field-edition0-publisher')), 'Piatkus');
    await tester.ensureVisible(find.byKey(const Key('chapter-add-draft-edition')));
    await tester.tap(find.byKey(const Key('chapter-add-draft-edition')));
    await tester.pumpAndSettle();
    // Edition 2 shows Edition 1's details.
    expect(hintOf('edition1-title'), 'The Deal');
    expect(hintOf('edition1-publisher'), 'Piatkus');
  });

  testWidgets('the format decides between pages and length, and whether there is an ASIN', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final (format, fields) in [
      ('paperback', ['isbn', 'pageCount']),
      ('kindle', ['asin', 'pageCount']),
      ('audiobook', ['isbn', 'audioLength', 'narrators']),
      ('audible', ['asin', 'audioLength', 'narrators']),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ChapterTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SingleChildScrollView(
              child: EditionFields(
                key: ValueKey(format),
                prefix: 'e',
                initial: EditionDraft(format: format),
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        [
          for (final k in ['asin', 'isbn', 'pageCount', 'audioLength', 'narrators'])
            if (find.byKey(Key('chapter-field-e-$k')).evaluate().isNotEmpty) k,
        ],
        fields,
        reason: format,
      );
    }
  });

  testWidgets('translators show only when an edition is in another language', (tester) async {
    await pumpAdmin(tester, remote, AppRoutes.adminChapterBook(null));
    Future<void> setLanguage(int edition, String name) async {
      final key = find.byKey(Key('chapter-field-edition$edition-language'));
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    final translators0 = find.byKey(const Key('chapter-field-edition0-translators'));
    final translators1 = find.byKey(const Key('chapter-field-edition1-translators'));
    await setLanguage(0, 'English');
    expect(translators0, findsNothing); // Edition 1 is the original
    await tester.ensureVisible(find.byKey(const Key('chapter-add-draft-edition')));
    await tester.tap(find.byKey(const Key('chapter-add-draft-edition')));
    await tester.pumpAndSettle();
    expect(translators1, findsNothing); // same language as Edition 1
    await setLanguage(1, 'French');
    expect(translators1, findsOneWidget);
    expect(find.textContaining('Translated from English'), findsOneWidget);
  });

  testWidgets('descriptions grow with their text', (tester) async {
    await pumpAdmin(tester, remote, AppRoutes.adminChapterBook(null));
    final field = find.byKey(const Key('chapter-field-description'));
    final box = find.descendant(of: field, matching: find.byType(TextField));
    expect(tester.widget<TextField>(box).maxLines, isNull);
    final before = tester.getSize(field).height;
    await tester.enterText(field, List.generate(20, (i) => 'Line ${i + 1}').join('\n'));
    await tester.pump();
    expect(tester.getSize(field).height, greaterThan(before * 2));
  });

  testWidgets('editing a book sends only what changed', (tester) async {
    remote.handlers['chapterGet'] = (_) => {'work': _book()};
    remote.handlers['chapterUpsertBook'] = (_) => {'work': _book(title: 'The Deal!')};
    await pumpAdmin(tester, remote, AppRoutes.adminChapterBook(_bookId));
    expect(find.text('Off-Campus'), findsOneWidget);
    expect(find.byKey(const Key('chapter-author-chip-a1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('chapter-save')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing changed'), findsOneWidget);
    expect(remote.calls.where((c) => c.$1 == 'chapterUpsertBook'), isEmpty);

    await tester.enterText(find.byKey(const Key('chapter-field-title')), 'The Deal!');
    await tester.ensureVisible(find.byKey(const Key('chapter-save')));
    await tester.tap(find.byKey(const Key('chapter-save')));
    await tester.pumpAndSettle();
    expect(remote.calls.firstWhere((c) => c.$1 == 'chapterUpsertBook').$2, {
      'workId': _bookId,
      'fields': {'title': 'The Deal!'},
    });
  });

  group('Published in parts', () {
    Finder field(String id) => find.byKey(Key('chapter-field-$id'));
    final saves = <Map<String, Object?>>[];

    Future<void> open(WidgetTester tester) async {
      saves.clear();
      var parts = [
        {'id': 'p1', 'title': 'Steel', 'partOf': _bookId, 'partNumber': 1, 'editionCount': 2},
      ];
      remote.handlers['chapterGet'] = (data) => data['id'] == 'p1'
          ? {
              'work': {
                ..._book(id: 'p1', title: 'Steel'),
                'partOf': {'bookId': _bookId, 'number': 1, 'title': 'The Deal'},
              },
              'parts': <Object?>[],
            }
          : {'work': _book(), 'parts': parts};
      remote.handlers['chapterUpsertBook'] = (data) {
        saves.add(data);
        if ((data['fields']! as Map)['partOf'] == null) parts = [];
        return {'work': _book()};
      };
      await pumpAdmin(tester, remote, AppRoutes.adminChapterBook(_bookId));
      await tester.scrollUntilVisible(
        find.byKey(const Key('chapter-link-part')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
    }

    testWidgets('lists the parts, and adds one asking only for its own details', (tester) async {
      await open(tester);
      expect(find.text('Part 1: Steel'), findsOneWidget);
      expect(find.text('2 editions'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chapter-add-part')));
      await tester.pumpAndSettle();
      expect(find.text('A part of The Deal'), findsOneWidget);
      expect(tester.widget<ChapterTextField>(field('partNumber')).controller!.text, '2');
      for (final id in ['genres', 'tropes', 'language']) {
        expect(field(id), findsNothing, reason: id);
      }
      expect(find.byKey(const Key('chapter-add-author')), findsNothing);
      expect(find.byKey(const Key('chapter-add-series-row')), findsNothing);

      await tester.enterText(field('title'), 'Blood');
      await tester.ensureVisible(find.byKey(const Key('chapter-save')));
      await tester.tap(find.byKey(const Key('chapter-save')));
      await tester.pumpAndSettle();
      expect(saves.single, {
        'fields': {
          'title': 'Blood',
          'editions': [
            {'format': 'paperback'},
          ],
          'partOf': {'bookId': _bookId, 'number': 2},
        },
      });
      // Back on the book.
      expect(find.text('Edit book'), findsOneWidget);
    });

    testWidgets('links a book already in the catalogue', (tester) async {
      remote.handlers['chapterFind'] = (_) => {
        'results': [
          _book(),
          _book(id: 'other', title: 'Blood'),
          {
            ..._book(id: 'p1', title: 'Steel'),
            'partOf': {'bookId': _bookId, 'number': 1, 'title': 'The Deal'},
          },
        ],
      };
      await open(tester);
      await tester.tap(find.byKey(const Key('chapter-link-part')));
      await tester.pumpAndSettle();
      // Not the book itself, nor one that's already a part.
      expect(find.byKey(const Key('pick-$_bookId')), findsNothing);
      expect(find.byKey(const Key('pick-p1')), findsNothing);
      expect(find.byKey(const Key('pick-add-new')), findsNothing);
      await tester.tap(find.byKey(const Key('pick-other')));
      await tester.pumpAndSettle();

      await tester.enterText(field('linkPartNumber'), '0');
      await tester.tap(find.byKey(const Key('chapter-link-save')));
      await tester.pumpAndSettle();
      expect(saves, isEmpty);
      await tester.enterText(field('linkPartNumber'), '2');
      await tester.tap(find.byKey(const Key('chapter-link-save')));
      await tester.pumpAndSettle();
      expect(saves.single, {
        'workId': 'other',
        'fields': {
          'partOf': {'bookId': _bookId, 'number': 2},
        },
      });
      expect(find.byKey(const Key('chapter-link-save')), findsNothing);
    });

    testWidgets('a part says whose it is, and can be unlinked', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('chapter-part-p1')));
      await tester.pumpAndSettle();
      expect(find.text('Part 1 of The Deal'), findsOneWidget);
      expect(find.byKey(const Key('chapter-add-part')), findsNothing);
      await tester.enterText(field('partNumber'), '3');
      await tester.ensureVisible(find.byKey(const Key('chapter-save')));
      await tester.tap(find.byKey(const Key('chapter-save')));
      await tester.pumpAndSettle();
      expect(saves.single, {
        'workId': 'p1',
        'fields': {
          'partOf': {'bookId': _bookId, 'number': 3},
        },
      });

      await open(tester);
      await tester.tap(find.byKey(const Key('chapter-unlink-p1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unlink'));
      await tester.pumpAndSettle();
      expect(saves.single, {
        'workId': 'p1',
        'fields': {'partOf': null},
      });
      expect(find.text('Part 1: Steel'), findsNothing);
    });
  });

  group('Contains', () {
    final saves = <Map<String, Object?>>[];

    testWidgets('lists the books it collects, adds one and removes one', (tester) async {
      saves.clear();
      var contained = [
        {
          'id': 'shadow',
          'title': 'Shadow Me',
          'authors': ['Tahereh Mafi'],
        },
      ];
      remote.handlers['chapterGet'] = (_) => {
        'work': {
          ..._book(),
          'contains': [for (final c in contained) c['id']],
        },
        'parts': <Object?>[],
        'contained': contained,
      };
      remote.handlers['chapterFind'] = (_) => {
        'results': [
          _book(),
          _book(id: 'shadow', title: 'Shadow Me'),
          _book(id: 'reveal', title: 'Reveal Me'),
        ],
      };
      remote.handlers['chapterUpsertBook'] = (data) {
        saves.add(data);
        final ids = ((data['fields']! as Map)['contains']! as List).cast<String>();
        contained = [
          for (final id in ids) {'id': id, 'title': id == 'shadow' ? 'Shadow Me' : 'Reveal Me'},
        ];
        return {'work': _book()};
      };
      await pumpAdmin(tester, remote, AppRoutes.adminChapterBook(_bookId));
      await tester.scrollUntilVisible(
        find.byKey(const Key('chapter-add-contained')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shadow Me'), findsOneWidget);
      expect(find.text('Tahereh Mafi'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chapter-add-contained')));
      await tester.pumpAndSettle();
      // Not the book itself, nor one it already collects.
      expect(find.byKey(const Key('pick-$_bookId')), findsNothing);
      expect(find.byKey(const Key('pick-shadow')), findsNothing);
      await tester.tap(find.byKey(const Key('pick-reveal')));
      await tester.pumpAndSettle();
      expect(saves.single, {
        'workId': _bookId,
        'fields': {
          'contains': ['shadow', 'reveal'],
        },
      });
      expect(find.text('Added'), findsOneWidget);

      saves.clear();
      await tester.tap(find.byKey(const Key('chapter-remove-contained-shadow')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Remove').last);
      await tester.pumpAndSettle();
      expect(saves.single, {
        'workId': _bookId,
        'fields': {
          'contains': ['reveal'],
        },
      });
    });
  });
}
