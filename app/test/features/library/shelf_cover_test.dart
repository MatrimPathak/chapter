import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  LibraryEntry entry({String? cover, String? active = 'aud'}) => LibraryEntry(
    workId: 'w',
    status: ReadingStatus.reading,
    book: BookSummary(title: 'Throne of Glass', coverUrl: cover),
    addedAt: DateTime(2026),
    activeEditionId: active,
  );
  const audible = UserEdition(editionId: 'aud', workId: 'w', format: 'audible', coverUrl: 'a.jpg');
  const paperback = UserEdition(
    editionId: 'pb',
    workId: 'w',
    format: 'paperback',
    coverUrl: 'p.jpg',
  );
  const editions = [audible, paperback];

  test('an audiobook read with its own cover is square', () {
    expect(shelfCoverIsSquare(entry(cover: 'a.jpg'), editions), isTrue);
    expect(shelfCoverIsSquare(entry(), editions), isTrue, reason: 'monogram follows the format');
  });

  test('a print edition, or an audiobook showing a print cover, stays portrait', () {
    expect(shelfCoverIsSquare(entry(cover: 'p.jpg', active: 'pb'), editions), isFalse);
    expect(shelfCoverIsSquare(entry(cover: 'p.jpg'), editions), isFalse);
    expect(shelfCoverIsSquare(entry(cover: 'a.jpg', active: null), editions), isFalse);
  });
}
