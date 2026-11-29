import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

void main() {
  testWidgets('Up Next shows only the ten most recently added books', (tester) async {
    final entries = [
      for (var i = 0; i < 14; i++)
        LibraryEntry(
          workId: 'w$i',
          status: ReadingStatus.wantToRead,
          book: BookSummary(title: 'Book $i'),
          addedAt: DateTime(2026, 11, 1 + i),
        ),
    ];
    await pumpChapterApp(
      tester,
      auth: FakeAuthRepository(initialUser: FakeAuthRepository.testUser),
      extraOverrides: [
        libraryEntriesProvider.overrideWith((ref) => Stream.value(entries)),
        latestProgressProvider.overrideWith((ref) => Stream.value(const {})),
      ],
    );
    // Past the first-run screen.
    await tester.scrollUntilVisible(find.text('Start reading'), 200);
    await tester.ensureVisible(find.text('Start reading'));
    await tester.pump();
    await tester.tap(find.text('Start reading'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('up-next')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final list = tester.widget<ListView>(find.byKey(const Key('up-next')));
    expect(list.childrenDelegate.estimatedChildCount, 10 * 2 - 1); // with separators
    // Newest first: Book 13 leads.
    final row = find.byKey(const Key('up-next'));
    expect(find.descendant(of: row, matching: find.text('Book 13')), findsWidgets);
    await unmountApp(tester);
  });
}
