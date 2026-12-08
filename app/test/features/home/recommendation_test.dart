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
  int? part,
  int? partBefore,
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
    partNumber: part,
    partCount: part == null ? null : 2,
    partBefore: partBefore,
  ),
  addedAt: DateTime(2026, 1, addedDay),
  isFavorite: favorite,
  rating: rating,
);

const _want = ReadingStatus.wantToRead;

/// The first pick on day 0: the best match.
Recommendation? pickOne(
  Iterable<LibraryEntry> entries, {
  required int year,
  Set<String> exclude = const {},
}) => recommendFromLibrary(entries, year: year, exclude: exclude).firstOrNull;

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
      final pick = pickOne([
        _entry('read', authors: ['Ann']),
        _entry('reading', status: ReadingStatus.reading, authors: ['Ann']),
        _entry('dnf', status: ReadingStatus.dnf, authors: ['Ann']),
        _entry('next', status: _want, authors: ['Ann']),
      ], year: 2026);
      expect(pick?.entry.workId, 'next');
      expect((pick?.reason, pick?.basis), (RecommendationReason.author, 'Ann'));
    });

    test('a favourite author beats a common genre', () {
      final pick = pickOne([
        _entry('1', authors: ['Bo'], favorite: true, rating: 5),
        _entry('2', genres: ['Fantasy']),
        _entry('3', genres: ['Fantasy']),
        _entry('byGenre', status: _want, genres: ['Fantasy']),
        _entry('byAuthor', status: _want, authors: ['Bo']),
      ], year: 2026);
      expect(pick?.entry.workId, 'byAuthor');
    });

    test('names the genre when only the genre matches', () {
      final pick = pickOne([
        _entry('1', genres: ['Mystery']),
        _entry('w', status: _want, authors: ['Nobody'], genres: ['Mystery']),
      ], year: 2026);
      expect((pick?.reason, pick?.basis), (RecommendationReason.genre, 'Mystery'));
    });

    test('names the genre when its matches together outweigh the author', () {
      // Author taste 1 (counts 2); two genres at 2 each (count 4).
      final pick = pickOne([
        _entry('1', authors: ['Ann'], genres: ['Fantasy', 'Romance']),
        _entry('2', genres: ['Fantasy', 'Romance']),
        _entry('w', status: _want, authors: ['Ann'], genres: ['Fantasy', 'Romance']),
      ], year: 2026);
      expect(pick?.reason, RecommendationReason.genre);
    });

    test('skips excluded books and books past the first of a series', () {
      final pick = pickOne(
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

    test('a later series book counts once the book before it is read', () {
      final picks = recommendFromLibrary([
        _entry('s1', authors: ['Ann'], position: 1),
        _entry('s2', authors: ['Ann'], position: 2),
        _entry('s3', status: _want, authors: ['Ann'], position: 3),
        _entry('s5', status: _want, authors: ['Ann'], position: 5),
      ], year: 2026);
      // Book 3 follows book 2, which is read; book 5 would skip book 4.
      expect([for (final r in picks) r.entry.workId], ['s3']);
    });

    test('a series is matched by name too, and novellas need the book before', () {
      final picks = recommendFromLibrary([
        _entry('s1', authors: ['Ann'], position: 1),
        _entry('s1.5', status: _want, authors: ['Ann'], position: 1.5),
        _entry('s2.5', status: _want, authors: ['Ann'], position: 2.5),
      ], year: 2026);
      expect([for (final r in picks) r.entry.workId], ['s1.5']);
    });

    test('ties go to the most recently added', () {
      final pick = pickOne([
        _entry('1', authors: ['Ann']),
        _entry('old', status: _want, authors: ['Ann']),
        _entry('new', status: _want, authors: ['Ann'], addedDay: 9),
      ], year: 2026);
      expect(pick?.entry.workId, 'new');
    });

    test('skips a book whose release year is still ahead', () {
      final pick = pickOne([
        _entry('1', authors: ['Ann']),
        _entry('future', status: _want, authors: ['Ann'], year: 2027, addedDay: 9),
        _entry('out', status: _want, authors: ['Ann'], year: 2026),
      ], year: 2026);
      expect(pick?.entry.workId, 'out');
    });

    test('nothing when no Want to Read book matches your taste', () {
      expect(pickOne(const [], year: 2026), isNull);
      expect(
        pickOne([
          _entry('1', authors: ['Ann']),
          _entry('w', status: _want, authors: ['Someone else']),
        ], year: 2026),
        isNull,
      );
    });
  });

  group('several picks', () {
    final library = [
      _entry('liked', authors: ['Ann'], genres: ['Fantasy'], favorite: true),
      for (var i = 0; i < 7; i++)
        _entry(
          'w$i',
          status: _want,
          authors: i.isEven ? ['Ann'] : [],
          genres: ['Fantasy'],
          addedDay: i + 1,
        ),
    ];

    test('returns at most five, best first on day 0', () {
      final picks = recommendFromLibrary(library, year: 2026);
      expect(picks, hasLength(5));
      // Ann's books score highest; newest first among equals.
      expect(picks.take(4).map((r) => r.entry.workId), ['w6', 'w4', 'w2', 'w0']);
    });

    test('rotates by day and comes back after a full turn', () {
      final day0 = recommendFromLibrary(library, year: 2026).map((r) => r.entry.workId).toList();
      final day1 = recommendFromLibrary(
        library,
        year: 2026,
        day: 1,
      ).map((r) => r.entry.workId).toList();
      final day5 = recommendFromLibrary(
        library,
        year: 2026,
        day: 5,
      ).map((r) => r.entry.workId).toList();
      expect(day1, [...day0.skip(1), day0.first]);
      expect(day5, day0);
      expect(day1.toSet(), day0.toSet());
    });

    test('dayNumber changes at midnight, not with the hour', () {
      expect(dayNumber(DateTime(2026, 12, 4, 1)), dayNumber(DateTime(2026, 12, 4, 23)));
      expect(dayNumber(DateTime(2026, 12, 5)), dayNumber(DateTime(2026, 12, 4)) + 1);
    });
  });

  test('a book in two parts is read once both are, in order', () {
    LibraryEntry mine(String id, double position, {int? part, bool read = false}) => _entry(
      id,
      authors: ['Ann'],
      position: position,
      part: part,
      partBefore: part == null || part == 1 ? null : 1,
      status: read ? ReadingStatus.read : _want,
    );
    Set<String> picks(List<LibraryEntry> entries) => {
      for (final r in recommendFromLibrary(entries, year: 2026)) r.entry.workId,
    };
    final two = mine('2', 2, read: true);
    final part2 = mine('3b', 3, part: 2);
    final four = mine('4', 4);
    expect(picks([two, mine('3a', 3, part: 1), part2, four]), {'3a'});
    expect(picks([mine('3a', 3, part: 1, read: true), part2, four]), {'3b'});
    expect(picks([mine('3a', 3, part: 1, read: true), mine('3b', 3, part: 2, read: true), four]), {
      '4',
    });
    // Numbered 1 and 3: part 1 is still the one before.
    expect(picks([two, mine('3a', 3, part: 1), mine('3c', 3, part: 3)]), {'3a'});
    expect(picks([mine('3a', 3, part: 1, read: true), mine('3c', 3, part: 3)]), {'3c'});
    // Read the other way already.
    expect(picks([mine('3', 3, read: true), mine('3a', 3, part: 1), four]), {'4'});
  });
}
