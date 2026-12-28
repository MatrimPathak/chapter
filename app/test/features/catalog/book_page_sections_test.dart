import 'package:chapter/app/router/routes.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/admin/presentation/admin_providers.dart';
import 'package:chapter/features/admin/presentation/chapter_widgets.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/catalog/presentation/book_detail_screen.dart';
import 'package:chapter/features/catalog/presentation/catalog_detail_providers.dart';
import 'package:chapter/features/catalog/presentation/cover_palette.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _ref = ProviderRef(provider: CatalogProvider.hardcover, externalId: '1');

WorkSummary _summary(String id, String title) => WorkSummary(id: id, ref: _ref, title: title);

const _work = CatalogWork(
  id: 'w1',
  title: 'First Book',
  subtitle: 'Flammen und Finsternis',
  authors: [CatalogAuthorRef(id: 'a1', name: 'An Author')],
  series: [CatalogSeriesRef(seriesId: 's1', name: 'The Saga', position: 1, positionLabel: '1')],
  refreshedAt: '2026-11-09',
);

final _workWithCovers = _work.copyWith(
  coverUrl: 'https://covers.test/main',
  defaultEditionId: 'e1',
  editions: const [
    CatalogEdition(id: 'e1', workId: 'w1', language: 'eng', coverUrl: 'https://covers.test/e1'),
    CatalogEdition(id: 'e2', workId: 'w1', language: 'eng', coverUrl: 'https://covers.test/e2'),
  ],
);

CatalogSeries _series(int count) => CatalogSeries(
  id: 's1',
  name: 'The Saga',
  entries: [
    SeriesEntry(work: _summary('w1', 'First Book'), position: 1, positionLabel: '1'),
    if (count > 1)
      SeriesEntry(work: _summary('w2', 'Second Book'), position: 2, positionLabel: '2'),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  CatalogSeries? series,
  Object? seriesError,
  CatalogWork work = _work,
  String? editionId,
  bool tall = true,
  CoverSchemeLoader? coverLoader,
  bool admin = false,
  List<String> shelf = const [],
  Map<String, String> aliases = const {},
}) async {
  tester.view.physicalSize = tall ? const Size(1080, 6000) : const Size(1080, 1800);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => BookDetailScreen(workKey: 'id:w1', editionId: editionId),
      ),
      GoRoute(path: '/book/:key', builder: (_, s) => Text('BOOK ${s.pathParameters['key']}')),
      GoRoute(
        path: AppRoutes.adminChapterBookPattern,
        builder: (_, s) => Text("edits Chapter's ${s.uri.queryParameters['id']}"),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        workDetailProvider('id:w1').overrideWith((ref) async => work),
        isAdminProvider.overrideWith((ref) async => admin),
        seriesDetailProvider('s1').overrideWith((ref) async {
          if (seriesError != null) throw seriesError;
          return series ?? _series(2);
        }),
        authorDetailProvider('id:a1').overrideWith(
          (ref) async => const CatalogAuthor(id: 'a1', name: 'An Author', bio: 'Writes books.'),
        ),
        libraryEntryProvider(work.id).overrideWith((ref) => Stream.value(null)),
        if (work.id != 'w1') libraryEntryProvider('w1').overrideWith((ref) => Stream.value(null)),
        libraryEntryProvider('w2').overrideWith((ref) => Stream.value(null)),
        shelfAliasesProvider.overrideWithValue(aliases),
        for (final id in aliases.values)
          libraryEntryProvider(id).overrideWith(
            (ref) => Stream.value(
              LibraryEntry(
                workId: id,
                status: ReadingStatus.wantToRead,
                book: BookSummary(title: id),
                addedAt: DateTime(2026),
              ),
            ),
          ),
        for (final id in ['p1', 'p2'])
          if (id != work.id) libraryEntryProvider(id).overrideWith((ref) => Stream.value(null)),
        libraryEntriesProvider.overrideWith(
          (ref) => Stream.value([
            for (final id in shelf)
              LibraryEntry(
                workId: id,
                status: ReadingStatus.wantToRead,
                book: BookSummary(title: id),
                addedAt: DateTime(2026),
              ),
          ]),
        ),
        userEditionsProvider(work.id).overrideWith((ref) => Stream.value(const [])),
        coverSchemeLoaderProvider.overrideWithValue(coverLoader ?? (_, _) async => null),
      ],
      child: MaterialApp.router(
        theme: ChapterTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const _catalogId = '01a1a6e7-6503-7188-8dc5-12ed96efef6a';

Set<String> _menuKeys(WidgetTester tester) => {
  for (final key in ['report-problem', 'admin-edit-book', 'admin-merge-into', 'admin-copy-id'])
    if (find.byKey(Key(key)).evaluate().isNotEmpty) key,
};

void main() {
  for (final (who, admin, chapter, items) in [
    ('a reader', false, null, {'report-problem'}),
    (
      'an admin',
      true,
      null,
      {'report-problem', 'admin-edit-book', 'admin-merge-into', 'admin-copy-id'},
    ),
    // Reports and merging are for the existing catalogue.
    (
      "an admin, on a book of Chapter's own",
      true,
      ChapterMatch.own,
      {'admin-edit-book', 'admin-copy-id'},
    ),
  ]) {
    testWidgets('the menu for $who', (tester) async {
      await _pump(
        tester,
        work: _work.copyWith(id: _catalogId, chapter: chapter),
        admin: admin,
      );
      expect(_menuKeys(tester), isEmpty);
      await tester.tap(find.byKey(const Key('book-menu')));
      await tester.pumpAndSettle();
      expect(_menuKeys(tester), items);
    });
  }

  testWidgets("says when a book isn't in Chapter's catalogue, and only then", (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('not-in-chapter')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester, work: _work.copyWith(chapter: ChapterMatch.missing));
    expect(find.byKey(const Key('not-in-chapter')), findsOneWidget);
  });

  testWidgets("a book Chapter doesn't have can be seen, not added (TD-77)", (tester) async {
    await _pump(tester);
    expect(find.text('Add to library'), findsOneWidget);
    expect(find.byKey(const Key('wishlist-add')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester, work: _work.copyWith(chapter: ChapterMatch.missing));
    expect(find.text('Add to library'), findsNothing);
    expect(find.byKey(const Key('wishlist-add')), findsNothing);
  });

  testWidgets('Details shows the pages', (tester) async {
    await _pump(tester, work: _work.copyWith(pageCount: 374));
    expect(find.text('Pages'), findsOneWidget);
    expect(find.text('374'), findsOneWidget);
  });

  testWidgets('lists the books in the series and marks this one', (tester) async {
    await _pump(tester);
    expect(find.text('In this series'), findsOneWidget);
    expect(find.text('Second Book'), findsWidgets);
    expect(find.text('Book 2'), findsWidgets);
    expect(find.text('This book'), findsWidgets);
  });

  testWidgets("marks this book by Chapter's id too", (tester) async {
    await _pump(
      tester,
      work: _work.copyWith(id: _catalogId, chapter: ChapterMatch.own, chapterId: 'w1'),
    );
    expect(find.text('This book'), findsWidgets);
  });

  testWidgets("Edit opens Chapter's book, not the id on the shelf", (tester) async {
    await _pump(
      tester,
      work: _work.copyWith(id: _catalogId, chapter: ChapterMatch.own, chapterId: 'w1'),
      admin: true,
    );
    await tester.tap(find.byKey(const Key('book-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-edit-book')));
    await tester.pumpAndSettle();
    expect(find.text("edits Chapter's w1"), findsOneWidget);
  });

  testWidgets('shows the series in one sideways row', (tester) async {
    await _pump(tester);
    final list = tester.widget<ListView>(
      find.descendant(
        of: find.byKey(const Key('book-series-list')),
        matching: find.byType(ListView),
      ),
    );
    expect(list.scrollDirection, Axis.horizontal);
  });

  testWidgets('keeps the cover that was tapped when no edition was chosen', (tester) async {
    await _pump(tester, work: _workWithCovers);
    final cover = tester.widget<BookCover>(find.byType(BookCover).first);
    expect(cover.imageUrl, 'https://covers.test/main');
  });

  testWidgets('shows the chosen edition cover', (tester) async {
    await _pump(tester, work: _workWithCovers, editionId: 'e2');
    final cover = tester.widget<BookCover>(find.byType(BookCover).first);
    expect(cover.imageUrl, 'https://covers.test/e2');
  });

  testWidgets('the whole page takes the colours of the cover it shows', (tester) async {
    final red = ColorScheme.fromSeed(seedColor: const Color(0xFFB3261E));
    final asked = <String>[];
    await _pump(
      tester,
      work: _workWithCovers,
      editionId: 'e2',
      coverLoader: (url, _) async {
        asked.add(url);
        return red;
      },
    );
    expect(asked, ['https://covers.test/e2']);
    final page = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(page).colorScheme.primary, red.primary);
    expect(Theme.of(page).scaffoldBackgroundColor, red.surface);
  });

  testWidgets('without cover colours the page keeps the app theme', (tester) async {
    await _pump(tester, work: _workWithCovers);
    final page = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(page).colorScheme.primary, ChapterColors.light.accent);
  });

  testWidgets('the app bar shows the title only once it has scrolled away', (tester) async {
    await _pump(tester, tall: false);
    final inBar = find.descendant(of: find.byType(AppBar), matching: find.text('First Book'));
    expect(inBar, findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(inBar, findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(inBar, findsNothing);
  });

  testWidgets("a series book the shelf has under an older id shows it's in the library", (
    tester,
  ) async {
    // The series lists Chapter's id; the reader's copy is saved under another.
    await _pump(tester, shelf: const ['old-w2'], aliases: const {'w2': 'old-w2'});
    expect(
      find.descendant(
        of: find.byKey(const Key('book-series-list')),
        matching: find.byKey(const ValueKey('book-mark-inLibrary')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('leaves out the series list for a single book', (tester) async {
    await _pump(tester, series: _series(1));
    expect(find.text('In this series'), findsNothing);
  });

  testWidgets('leaves out the series list when it cannot load', (tester) async {
    await _pump(tester, seriesError: StateError('down'));
    expect(find.text('In this series'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the author biography', (tester) async {
    await _pump(tester);
    expect(find.text('About the author'), findsOneWidget);
    expect(find.text('Writes books.'), findsOneWidget);

    // One line: photo, name, then View author at the far right.
    final card = find.byKey(const Key('book-about-author'));
    Rect rect(Finder f) => tester.getRect(find.descendant(of: card, matching: f));
    final photo = rect(find.byType(AuthorPhoto));
    final name = rect(find.text('An Author'));
    final view = rect(find.widgetWithText(TextButton, 'View author'));
    expect(photo.right, lessThan(name.left));
    expect(name.right, lessThan(view.left));
    expect(view.center.dy, photo.center.dy);
    expect(view.right, rect(find.byType(ChapterCard)).right - ChapterSpacing.lg);
  });

  testWidgets('does not show a subtitle in another language', (tester) async {
    await _pump(tester);
    expect(find.text('Flammen und Finsternis'), findsNothing);
    expect(find.byKey(const Key('book-subtitle')), findsNothing);
  });

  testWidgets("shows a subtitle in the book's language", (tester) async {
    await _pump(tester, work: _work.copyWith(subtitle: 'A Novel of the Saga'));
    expect(find.byKey(const Key('book-subtitle')), findsOneWidget);
    expect(find.text('A Novel of the Saga'), findsOneWidget);
  });

  testWidgets("judges the subtitle by the shown edition's language", (tester) async {
    await _pump(
      tester,
      work: _workWithCovers.copyWith(
        editions: const [
          CatalogEdition(
            id: 'e1',
            workId: 'w1',
            language: 'ger',
            coverUrl: 'https://covers.test/e1',
          ),
        ],
      ),
    );
    expect(find.text('Flammen und Finsternis'), findsOneWidget);
    // Details writes the language in full.
    expect(find.text('German'), findsOneWidget);
  });

  testWidgets('an Audible edition shows its length and ASIN, not pages', (tester) async {
    await _pump(
      tester,
      work: _work.copyWith(
        pageCount: 400,
        editions: const [
          CatalogEdition(
            id: 'e1',
            workId: 'w1',
            format: 'audible',
            language: 'eng',
            asin: 'B002V1A0WE',
            audioDurationSec: 36300,
            coverUrl: 'https://covers.test/e1',
          ),
        ],
      ),
    );
    expect(find.text('Length'), findsOneWidget);
    expect(find.text('10:05:00'), findsOneWidget);
    expect(find.text('B002V1A0WE'), findsOneWidget);
    expect(find.text('Pages'), findsNothing);
    expect(find.textContaining('400'), findsNothing);
  });

  testWidgets('each edition of a translated book has its own title and details', (tester) async {
    final work = _work.copyWith(
      title: 'The Girl',
      subtitle: null,
      language: 'sv',
      originalTitle: 'Flickan',
      editions: const [
        CatalogEdition(
          id: 'sv',
          workId: 'w1',
          language: 'sv',
          text: EditionText(title: 'Flickan', description: 'En flicka.'),
        ),
        CatalogEdition(
          id: 'en',
          workId: 'w1',
          language: 'en',
          text: EditionText(title: 'The Girl', description: 'A girl.'),
          translators: ['Reg Keeland'],
        ),
      ],
    );
    final rows = ['Translated by', 'Reg Keeland', 'Original title', 'Original language'];
    await _pump(tester, work: work);
    expect(find.text('A girl.'), findsOneWidget);
    for (final t in [...rows, 'Flickan', 'Swedish', 'English']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, work: work, editionId: 'sv');
    expect(find.text('En flicka.'), findsOneWidget);
    expect(find.text('The Girl'), findsNothing);
    for (final t in rows) {
      expect(find.text(t), findsNothing, reason: t);
    }
  });

  testWidgets('leaves out the subtitle when there is none', (tester) async {
    await _pump(tester, work: _work.copyWith(subtitle: null));
    expect(find.byKey(const Key('book-subtitle')), findsNothing);
  });

  testWidgets('leaves out a blank subtitle', (tester) async {
    await _pump(tester, work: _work.copyWith(subtitle: '   '));
    expect(find.byKey(const Key('book-subtitle')), findsNothing);
  });

  group('a book also published in parts', () {
    SeriesEntry entry(String id, String title, {int? part}) => SeriesEntry(
      work: _summary(id, title),
      position: 1,
      positionLabel: part == null ? '1' : '1, Part $part',
      isPrimary: part == null,
      chapterId: id,
      partOf: part == null ? null : 'w1',
      partNumber: part,
    );
    final series = CatalogSeries(
      id: 's1',
      name: 'The Saga',
      entries: [
        entry('w1', 'First Book'),
        entry('p1', 'Steel', part: 1),
        entry('p2', 'Blood', part: 2),
        SeriesEntry(work: _summary('w2', 'Second Book'), position: 2, positionLabel: '2'),
      ],
    );
    const single = BookVersion(workId: 'w1', chapterId: 'w1', title: 'First Book');
    const parts = [
      BookVersion(workId: 'p1', chapterId: 'p1', title: 'Steel', number: 1),
      BookVersion(workId: 'p2', chapterId: 'p2', title: 'Blood', number: 2),
    ];
    final whole = _work.copyWith(single: single, parts: parts);
    final part1 = whole.copyWith(id: 'p1', title: 'Steel', partNumber: 1);

    testWidgets('the single volume lists itself once and opens its parts', (tester) async {
      await _pump(tester, work: whole, series: series);
      expect(find.text('Second Book'), findsWidgets);
      expect(find.text('Steel'), findsNothing);
      expect(find.byKey(const Key('have-other-version')), findsNothing);
      await tester.tap(find.text('Also published in 2 parts'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('book-part-p2')));
      await tester.pumpAndSettle();
      expect(find.text('BOOK id:p2'), findsOneWidget);
    });

    testWidgets('a part lists the parts, says you have the other, and opens it', (tester) async {
      await _pump(tester, work: part1, series: series, shelf: ['w1']);
      expect(find.text('Blood'), findsWidgets);
      expect(find.text('Book 1, Part 2'), findsWidgets);
      expect(find.text('First Book'), findsNothing);
      expect(find.byKey(const Key('have-other-version')), findsOneWidget);
      await tester.tap(find.text('Also published as a single volume'));
      await tester.pumpAndSettle();
      expect(find.text('BOOK id:w1'), findsOneWidget);
    });
  });

  group('a book that collects others', () {
    const bound = BookVersion(workId: 'b1', chapterId: 'b1', title: 'Bound');
    const unbound = BookVersion(workId: 'b2', chapterId: 'b2', title: 'Unbound');
    const both = BookVersion(workId: 'bu', chapterId: 'bu', title: 'Bound and Unbound');

    testWidgets('a collection shows the books it holds as cards and opens one', (tester) async {
      await _pump(tester, work: _work.copyWith(contained: [bound, unbound]));
      expect(find.byKey(const Key('book-collected-in')), findsNothing);
      expect(find.text('In this book'), findsOneWidget);
      expect(find.text('1 of 2'), findsWidgets);
      expect(find.text('2 of 2'), findsWidgets);
      await tester.ensureVisible(find.byKey(const Key('book-linked-b2')));
      await tester.tap(find.byKey(const Key('book-linked-b2')));
      await tester.pumpAndSettle();
      expect(find.text('BOOK id:b2'), findsOneWidget);
    });

    testWidgets('a book in a collection shows it as a card and opens it', (tester) async {
      await _pump(tester, work: _work.copyWith(collectedIn: [both]));
      expect(find.byKey(const Key('book-contained')), findsNothing);
      expect(find.text('Also in'), findsOneWidget);
      expect(find.text('Collection'), findsWidgets);
      await tester.ensureVisible(find.byKey(const Key('book-linked-bu')));
      await tester.tap(find.byKey(const Key('book-linked-bu')));
      await tester.pumpAndSettle();
      expect(find.text('BOOK id:bu'), findsOneWidget);
    });

    testWidgets('a book on its own says neither', (tester) async {
      await _pump(tester);
      expect(find.byKey(const Key('book-contained')), findsNothing);
      expect(find.byKey(const Key('book-collected-in')), findsNothing);
    });
  });
}
