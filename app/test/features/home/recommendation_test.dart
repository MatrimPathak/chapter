import 'package:chapter/features/home/domain/recommendation.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:flutter_test/flutter_test.dart';

LibraryEntry _entry(
  String id, {
  ReadingStatus status = ReadingStatus.read,
  List<String> authors = const [],
  List<String> genres = const [],
  bool favorite = false,
  double? rating,
  double? position,
  int addedDay = 1,
  int? year,
}) => LibraryEntry(
  workId: id,
  status: status,
  book: BookSummary(
    title: 'Title $id',
    authorNames: authors,
    genres: genres,
    seriesName: position == null ? null : 'Saga',
    seriesPosition: position,
    firstPublishedYear: year,
  ),
  addedAt: DateTime(2026, 1, addedDay),
  isFavorite: favorite,
  rating: rating,
);

const _want = ReadingStatus.wantToRead;

void main() {
  group('tasteWeight', () {
    test('read 1, rated 4+ adds 1, favourite adds 2', () {
      expect(tasteWeight(_entry('a')), 1);
      expect(tasteWeight(_entry('a', rating: 4.5)), 2);
      expect(tasteWeight(_entry('a', rating: 5, favorite: true)), 4);
      expect(tasteWeight(_entry('a', status: _want, favorite: true)), 2);
      expect(tasteWeight(_entry('a', status: _want)), 0);
    });

    test('a low rating cancels a finished book unless it is a favourite', () {
      expect(tasteWeight(_entry('a', rating: 2)), 0);
      expect(tasteWeight(_entry('a', rating: 1, favorite: true)), 3);
    });
  });

  group('recommendFromLibrary', () {
    test('only ever picks a Want to Read book from the library', () {
      final pick = recommendFromLibrary([
        _entry('read', authors: ['Ann']),
        _entry('reading', status: ReadingStatus.reading, authors: ['Ann']),
        _entry('dnf', status: ReadingStatus.dnf, authors: ['Ann']),
        _entry('next', status: _want, authors: ['Ann']),
      ], year: 2026);
      expect(pick?.entry.workId, 'next');
      expect((pick?.reason, pick?.basis), (RecommendationReason.author, 'Ann'));
    });

    test('a favourite author beats a common genre', () {
      final pick = recommendFromLibrary([
        _entry('1', authors: ['Bo'], favorite: true, rating: 5),
        _entry('2', genres: ['Fantasy']),
        _entry('3', genres: ['Fantasy']),
        _entry('byGenre', status: _want, genres: ['Fantasy']),
        _entry('byAuthor', status: _want, authors: ['Bo']),
      ], year: 2026);
      expect(pick?.entry.workId, 'byAuthor');
    });

    test('names the genre when only the genre matches', () {
      final pick = recommendFromLibrary([
        _entry('1', genres: ['Mystery']),
        _entry('w', status: _want, authors: ['Nobody'], genres: ['Mystery']),
      ], year: 2026);
      expect((pick?.reason, pick?.basis), (RecommendationReason.genre, 'Mystery'));
    });

    test('names the genre when its matches together outweigh the author', () {
      // Author taste 1 (counts 2); two genres at 2 each (count 4).
      final pick = recommendFromLibrary([
        _entry('1', authors: ['Ann'], genres: ['Fantasy', 'Romance']),
        _entry('2', genres: ['Fantasy', 'Romance']),
        _entry('w', status: _want, authors: ['Ann'], genres: ['Fantasy', 'Romance']),
      ], year: 2026);
      expect(pick?.reason, RecommendationReason.genre);
    });

    test('skips excluded books and books past the first of a series', () {
      final pick = recommendFromLibrary(
        [
          _entry('1', authors: ['Ann']),
          _entry('shown', status: _want, authors: ['Ann']),
          _entry('book3', status: _want, authors: ['Ann'], position: 3),
          _entry('book1', status: _want, authors: ['Ann'], position: 1),
        ],
        year: 2026,
        exclude: {'shown'},
      );
      expect(pick?.entry.workId, 'book1');
    });

    test('ties go to the most recently added', () {
      final pick = recommendFromLibrary([
        _entry('1', authors: ['Ann']),
        _entry('old', status: _want, authors: ['Ann']),
        _entry('new', status: _want, authors: ['Ann'], addedDay: 9),
      ], year: 2026);
      expect(pick?.entry.workId, 'new');
    });

    test('skips a book whose release year is still ahead', () {
      final pick = recommendFromLibrary([
        _entry('1', authors: ['Ann']),
        _entry('future', status: _want, authors: ['Ann'], year: 2027, addedDay: 9),
        _entry('out', status: _want, authors: ['Ann'], year: 2026),
      ], year: 2026);
      expect(pick?.entry.workId, 'out');
    });

    test('nothing when no Want to Read book matches your taste', () {
      expect(recommendFromLibrary(const [], year: 2026), isNull);
      expect(
        recommendFromLibrary([
          _entry('1', authors: ['Ann']),
          _entry('w', status: _want, authors: ['Someone else']),
        ], year: 2026),
        isNull,
      );
    });
  });
}
