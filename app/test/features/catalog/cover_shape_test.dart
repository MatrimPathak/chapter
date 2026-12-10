import 'package:chapter/app/providers.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/admin/presentation/admin_providers.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/catalog/presentation/book_detail_screen.dart';
import 'package:chapter/features/catalog/presentation/catalog_detail_providers.dart';
import 'package:chapter/features/catalog/presentation/cover_palette.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/domain/library_repository.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:chapter/features/library/presentation/library_sheets.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _print = 'https://covers.test/paperback';
const _audio = 'https://covers.test/audible';

/// A book with a paperback (portrait cover) and an Audible edition (square).
const _work = CatalogWork(
  id: 'w1',
  title: 'First Book',
  authors: [CatalogAuthorRef(name: 'An Author')],
  coverUrl: _print,
  defaultEditionId: 'pb',
  editions: [
    CatalogEdition(
      id: 'pb',
      workId: 'w1',
      format: 'paperback',
      language: 'eng',
      coverUrl: _print,
      pageCount: 400,
    ),
    CatalogEdition(
      id: 'au',
      workId: 'w1',
      format: 'audible',
      language: 'eng',
      asin: 'B0TESTASIN',
      coverUrl: _audio,
      audioDurationSec: 36000,
    ),
  ],
  refreshedAt: '2026-12-10',
);

/// Only what Change edition uses.
class _Library implements LibraryRepository {
  UserEdition? active;

  @override
  Stream<List<UserEdition>> watchEditions(String workId) => Stream.value(const []);

  @override
  Future<void> setActiveEdition(String workId, UserEdition edition) async => active = edition;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(Widget child) => MaterialApp(
  theme: ChapterTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

Future<void> _pumpBookPage(WidgetTester tester, {String? editionId}) async {
  tester.view.physicalSize = const Size(1080, 6000);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => BookDetailScreen(workKey: 'id:w1', editionId: editionId),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        workDetailProvider('id:w1').overrideWith((ref) async => _work),
        isAdminProvider.overrideWith((ref) async => false),
        libraryEntryProvider('w1').overrideWith((ref) => Stream.value(null)),
        libraryEntriesProvider.overrideWith((ref) => Stream.value(const [])),
        userEditionsProvider('w1').overrideWith((ref) => Stream.value(const [])),
        coverSchemeLoaderProvider.overrideWithValue((_, _) async => null),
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

void main() {
  group('which covers are square', () {
    test('audiobook formats are square; print, ebook and Kindle are portrait', () {
      expect(hasSquareCover('audible'), isTrue);
      expect(hasSquareCover('audiobook'), isTrue);
      for (final f in ['paperback', 'hardcover', 'ebook', 'kindle', 'other', null]) {
        expect(hasSquareCover(f), isFalse, reason: '$f');
      }
    });

    test('a cover takes the shape of the edition it belongs to', () {
      // The Audible edition with its own cover.
      expect(coverIsSquare(_work, format: 'audible', url: _audio), isTrue);
      // The paperback with its own cover.
      expect(coverIsSquare(_work, format: 'paperback', url: _print), isFalse);
      // An audiobook with no cover of its own shows the print one: portrait.
      expect(coverIsSquare(_work, format: 'audiobook', url: _print), isFalse);
      // A cover no edition claims, shown for an audiobook, is the audiobook's.
      expect(coverIsSquare(_work, format: 'audiobook', url: 'https://covers.test/x'), isTrue);
      // The work's own cover, claimed by no edition, is a print cover.
      final bare = _work.copyWith(editions: const []);
      expect(coverIsSquare(bare, format: 'audible', url: _print), isFalse);
      // No picture: the monogram follows the format.
      expect(coverIsSquare(_work, format: 'audible', url: null), isTrue);
      expect(coverIsSquare(_work, format: 'paperback', url: ''), isFalse);
    });
  });

  group('BookCover', () {
    testWidgets('is 2:3 by default and 1:1 when square', (tester) async {
      await tester.pumpWidget(
        _app(
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BookCover(key: Key('portrait'), title: 'P', width: 60),
              BookCover(key: Key('square'), title: 'S', width: 60, square: true),
            ],
          ),
        ),
      );
      expect(tester.getSize(find.byKey(const Key('portrait'))), const Size(60, 90));
      expect(tester.getSize(find.byKey(const Key('square'))), const Size(60, 60));
    });

    testWidgets('a square cover in a row of cards keeps the titles lined up', (tester) async {
      await tester.pumpWidget(
        _app(
          const Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookGridCard(coverWidth: 84, data: BookCardData(title: 'Paperback')),
              BookGridCard(coverWidth: 84, data: BookCardData(title: 'Audible', squareCover: true)),
            ],
          ),
        ),
      );
      final covers = tester.widgetList<BookCover>(find.byType(BookCover)).toList();
      expect(covers.map((c) => c.square), [false, true]);
      expect(tester.getSize(find.byType(BookCover).last), const Size(84, 84));
      // The square sits on the same line as the portrait cover's bottom edge.
      expect(
        tester.getBottomLeft(find.byType(BookCover).last).dy,
        tester.getBottomLeft(find.byType(BookCover).first).dy,
      );
      // The card titles (the monogram covers repeat them, so take the last).
      expect(
        tester.getTopLeft(find.text('Audible').last).dy,
        tester.getTopLeft(find.text('Paperback').last).dy,
      );
    });
  });

  group('book page', () {
    testWidgets('a paperback shows its cover in portrait', (tester) async {
      await _pumpBookPage(tester, editionId: 'pb');
      expect(find.byKey(const Key('book-cover-square')), findsNothing);
      expect(tester.getSize(find.byKey(const Key('book-cover-portrait'))), const Size(176, 264));
    });

    testWidgets('an Audible edition shows its cover square, uncropped', (tester) async {
      await _pumpBookPage(tester, editionId: 'au');
      final cover = find.byKey(const Key('book-cover-square'));
      expect(cover, findsOneWidget);
      expect(tester.widget<BookCover>(cover).imageUrl, _audio);
      expect(tester.getSize(cover), const Size(216, 216));
      // Still centred above the title.
      final title = find.byWidgetPredicate(
        (w) => w is Text && w.data == 'First Book' && w.textAlign == TextAlign.center,
      );
      expect(tester.getCenter(cover).dx, closeTo(tester.getCenter(title).dx, 0.5));
      expect(tester.getBottomLeft(cover).dy, lessThan(tester.getTopLeft(title).dy));
    });
  });

  testWidgets('Change edition shows each edition in its own shape', (tester) async {
    final library = _Library();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [libraryRepositoryProvider.overrideWithValue(library)],
        child: _app(
          Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => showEditionPicker(
                context,
                ref,
                _work,
                LibraryEntry(
                  workId: 'w1',
                  status: ReadingStatus.reading,
                  book: const BookSummary(title: 'First Book'),
                  addedAt: DateTime(2026),
                  activeEditionId: 'pb',
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    BookCover coverOf(String id) => tester.widget<BookCover>(
      find.descendant(
        of: find.byKey(ValueKey('change-edition-$id')),
        matching: find.byType(BookCover),
      ),
    );
    expect(coverOf('pb').square, isFalse);
    expect(coverOf('au').square, isTrue);
    expect(coverOf('au').imageUrl, _audio);
  });
}
