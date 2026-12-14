import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/catalog/domain/catalog_models.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:chapter/features/library/presentation/library_sheets.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_catalog.dart';

void main() {
  test('every book in the library gets a badge outside the Library tab', () {
    expect(libraryMarkOf(null), isNull);
    expect(libraryMarkOf(ReadingStatus.none), isNull);
    expect(libraryMarkOf(ReadingStatus.read), BookMark.read);
    expect(libraryMarkOf(ReadingStatus.reading), BookMark.reading);
    expect(libraryMarkOf(ReadingStatus.wantToRead), BookMark.inLibrary);
    expect(libraryMarkOf(ReadingStatus.dnf), BookMark.inLibrary);
  });

  test('the Library tab keeps its read and reading badges only', () {
    expect(bookMarkOf(ReadingStatus.wantToRead), isNull);
    expect(bookMarkOf(ReadingStatus.dnf), isNull);
  });

  testWidgets("a book Chapter's catalogue lacks can't be added, whoever asks", (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => showAddToLibrarySheet(
                  context,
                  ref,
                  theDeal.copyWith(chapter: ChapterMatch.missing),
                  isbn: '9780349440842',
                ),
                child: const Text('add'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('add'));
    await tester.pumpAndSettle();
    expect(find.text('Not in Chapter’s catalogue yet'), findsOneWidget);
    expect(find.text('Add to library'), findsNothing);
  });
}
