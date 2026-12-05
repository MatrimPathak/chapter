import 'package:chapter/features/discover/domain/discover_taste.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 4);

LibraryEntry _entry(
  String id, {
  ReadingStatus status = ReadingStatus.read,
  List<String> genres = const [],
  bool favorite = false,
  double? rating,
  int daysAgo = 400,
  String? series,
}) => LibraryEntry(
  workId: id,
  status: status,
  book: BookSummary(title: 'Book $id', genres: genres, seriesName: series),
  addedAt: DateTime(2024),
  statusChangedAt: _now.subtract(Duration(days: daysAgo)),
  isFavorite: favorite,
  rating: rating,
);

const _reading = ReadingStatus.reading;

List<(String, SeedReason)> _seeds(Iterable<LibraryEntry> entries, {int day = 0}) => [
  for (final s in discoverSeeds(entries, now: _now, day: day)) (s.entry.workId, s.reason),
];

void main() {
  group('discoverSeeds', () {
    test('starts with what the reader is reading, newest first, then loved books', () {
      final seeds = _seeds([
        _entry('old-read', rating: 4),
        _entry('reading-a', status: _reading, daysAgo: 20),
        _entry('reading-b', status: _reading, daysAgo: 2),
        _entry('loved', favorite: true, daysAgo: 10),
      ]);
      expect(seeds, [
        ('reading-b', SeedReason.reading),
        ('reading-a', SeedReason.reading),
        ('loved', SeedReason.loved),
      ]);
    });

    test('takes at most two books being read, leaving room for finished ones', () {
      final seeds = _seeds([
        for (var i = 0; i < 4; i++) _entry('r$i', status: _reading, daysAgo: i),
        _entry('done', rating: 4),
      ]);
      expect(seeds.map((s) => s.$1), ['r0', 'r1', 'done']);
    });

    test('favours a recent read over an older one the reader liked as much', () {
      final seeds = _seeds([_entry('old', rating: 4), _entry('recent', rating: 4, daysAgo: 5)]);
      expect(seeds.first, ('recent', SeedReason.read));
    });

    test('never builds on a book rated 2 or less, or one not finished', () {
      final seeds = _seeds([
        _entry('disliked', rating: 2, daysAgo: 1),
        _entry('disliked-now', status: _reading, rating: 1.5),
        _entry('wanted', status: ReadingStatus.wantToRead),
        _entry('dropped', status: ReadingStatus.dnf),
      ]);
      expect(seeds, isEmpty);
    });

    test('builds one row per series', () {
      final seeds = _seeds([
        _entry('s2', status: _reading, series: 'Saga'),
        _entry('s1', rating: 5, series: 'Saga'),
        _entry('other', rating: 4),
      ]);
      expect(seeds.map((s) => s.$1), ['s2', 'other']);
    });

    test('rotates the finished books from one day to the next', () {
      final entries = [for (var i = 0; i < 4; i++) _entry('b$i', rating: 4, daysAgo: 10 + i)];
      expect(_seeds(entries).first.$1, 'b0');
      expect(_seeds(entries, day: 1).first.$1, 'b1');
      expect(_seeds(entries, day: 4).first.$1, 'b0');
    });
  });

  group('discoverThemes', () {
    test("ranks the tropes and genres of the reader's books, the catalog's included", () {
      final themes = discoverThemes(
        [
          _entry('a', status: _reading, genres: ['Fantasy']),
          _entry('b', rating: 5, genres: ['Fantasy', 'Romance']),
          _entry('c', rating: 4),
        ],
        themesByWork: {
          'a': ['Found Family'],
          'c': ['found family', 'Romance'],
        },
      );
      // Fantasy 2+2, Found Family 2+2, Romance 2+2: ties go alphabetically.
      expect(themes, ['Fantasy', 'Found Family']);
    });

    test('needs more than one finished book to make a theme', () {
      expect(
        discoverThemes([
          _entry('a', genres: ['Horror']),
        ]),
        isEmpty,
      );
      expect(
        discoverThemes([
          _entry('a', genres: ['Horror']),
          _entry('b', genres: ['Horror']),
        ]),
        ['Horror'],
      );
    });

    test('leaves out broad genres and catalogue subject headings', () {
      final themes = discoverThemes([
        _entry(
          'a',
          status: _reading,
          genres: ['Fiction', 'Fiction, romance, general', 'Man-woman relationships -- Fiction'],
        ),
      ]);
      expect(themes, isEmpty);
      expect(isUsableTheme('Enemies to Lovers'), isTrue);
      expect(isUsableTheme('Young Adult'), isTrue);
      expect(isUsableTheme('nonfiction'), isFalse);
      expect(isUsableTheme('20th century'), isFalse);
    });

    test("ignores books the reader didn't like or hasn't read", () {
      final themes = discoverThemes([
        _entry('a', rating: 1, genres: ['Thriller']),
        _entry('b', status: ReadingStatus.wantToRead, genres: ['Thriller']),
        _entry('c', status: ReadingStatus.dnf, genres: ['Thriller']),
      ]);
      expect(themes, isEmpty);
    });

    test('rotates among the best themes by day', () {
      final entries = [
        for (final g in ['A genre', 'B genre', 'C genre']) _entry(g, status: _reading, genres: [g]),
      ];
      expect(discoverThemes(entries, limit: 1), ['A genre']);
      expect(discoverThemes(entries, limit: 1, day: 1), ['B genre']);
    });
  });
}
