import 'package:meta/meta.dart';

import '../../library/domain/library_models.dart';

/// Why a book is recommended.
enum RecommendationReason {
  /// By an author the reader likes.
  author,

  /// In a genre the reader reads a lot.
  genre,
}

/// A Want to Read book from the reader's own library, and why it fits.
@immutable
class Recommendation {
  const Recommendation({required this.entry, required this.reason, required this.basis});

  final LibraryEntry entry;
  final RecommendationReason reason;

  /// The author or genre that matched.
  final String basis;
}

/// What the reader's taste is built from: a finished book counts 1, a rating
/// of 4 or more adds 1, a favourite adds 2. A book rated 2 or less counts
/// only if it's a favourite.
int tasteWeight(LibraryEntry e) {
  final rating = e.rating;
  if (rating != null && rating <= 2 && !e.isFavorite) return 0;
  var w = 0;
  if (e.status == ReadingStatus.read) w += 1;
  if (rating != null && rating >= 4) w += 1;
  if (e.isFavorite) w += 2;
  return w;
}

String _key(String s) => s.trim().toLowerCase();

/// The Want to Read book in [entries] that best fits the reader's taste, or
/// `null` when none matches it. A book scores twice its authors' taste plus
/// its genres' taste; ties go to the most recently added. Books in [exclude]
/// (already shown in Continue your series) and books past the first of a
/// series are skipped: series are read in order. So are books not out by
/// [year] (only the release year is known).
Recommendation? recommendFromLibrary(
  Iterable<LibraryEntry> entries, {
  required int year,
  Set<String> exclude = const {},
}) {
  final authors = <String, int>{};
  final genres = <String, int>{};
  for (final e in entries) {
    final w = tasteWeight(e);
    if (w == 0) continue;
    for (final a in e.book.authorNames) {
      if (_key(a).isNotEmpty) authors[_key(a)] = (authors[_key(a)] ?? 0) + w;
    }
    for (final g in e.book.genres) {
      if (_key(g).isNotEmpty) genres[_key(g)] = (genres[_key(g)] ?? 0) + w;
    }
  }

  // The best-liked of [names], as (name, taste).
  (String, int)? top(Iterable<String> names, Map<String, int> taste) {
    (String, int)? out;
    for (final n in names) {
      final t = taste[_key(n)] ?? 0;
      if (t > 0 && (out == null || t > out.$2)) out = (n.trim(), t);
    }
    return out;
  }

  int sum(Iterable<String> names, Map<String, int> taste) =>
      names.fold(0, (total, n) => total + (taste[_key(n)] ?? 0));

  Recommendation? best;
  var bestScore = 0;
  for (final e in entries) {
    if (e.status != ReadingStatus.wantToRead || exclude.contains(e.workId)) continue;
    final position = e.book.seriesPosition;
    if (position != null && position > 1) continue;
    final released = e.book.firstPublishedYear;
    if (released != null && released > year) continue;
    final byAuthor = 2 * sum(e.book.authorNames, authors);
    final byGenre = sum(e.book.genres, genres);
    final score = byAuthor + byGenre;
    if (score == 0) continue;
    if (score < bestScore || (score == bestScore && !e.addedAt.isAfter(best!.entry.addedAt))) {
      continue;
    }
    bestScore = score;
    final author = top(e.book.authorNames, authors);
    final genre = top(e.book.genres, genres);
    // Name whichever side added more to the score, all its matches counted.
    best = author != null && byAuthor >= byGenre
        ? Recommendation(entry: e, reason: RecommendationReason.author, basis: author.$1)
        : Recommendation(entry: e, reason: RecommendationReason.genre, basis: genre!.$1);
  }
  return best;
}
