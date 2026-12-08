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

/// A series by catalog id, else by name; `null` outside a series.
String? _seriesKey(BookSummary b) {
  final id = b.seriesId;
  if (id != null && id.isNotEmpty) return 'id:$id';
  final name = b.seriesName;
  return name == null || _key(name).isEmpty ? null : 'name:${_key(name)}';
}

/// Up to [limit] Want to Read books in [entries] that fit the reader's
/// taste, best first, then rotated by [day] (days since the epoch) so the row
/// on Home changes from one day to the next while keeping the same best
/// picks. A book scores twice its authors' taste plus its genres' taste; ties
/// go to the most recently added. Books in [exclude] (already shown in
/// Continue your series) are skipped. Series are read in order, so a book
/// past the first of its series only counts once the reader has read the
/// book before it (or a later one); a book read in parts counts once all of
/// them are read, and its parts are read in order too. Books not out by [year] are skipped too
/// (only the release year is known). Empty when none matches the reader's
/// taste.
List<Recommendation> recommendFromLibrary(
  Iterable<LibraryEntry> entries, {
  required int year,
  Set<String> exclude = const {},
  int limit = 5,
  int day = 0,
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

  // The furthest book read in each series.
  final furthestRead = <String, double>{};
  final partsRead = <String, Set<int>>{};
  // Books read as a single volume, and in parts.
  final readWhole = <String>{};
  final readInParts = <String>{};
  for (final e in entries) {
    final key = _seriesKey(e.book);
    final p = e.book.seriesPosition;
    if (e.status != ReadingStatus.read || key == null || p == null) continue;
    if (e.book.partNumber case final part?) {
      final read = (partsRead['$key|$p'] ??= {})..add(part);
      if (read.length < (e.book.partCount ?? 1)) {
        // Partway through it: only the book before counts.
        final before = p.ceil() - 1.0;
        if (before > (furthestRead[key] ?? double.negativeInfinity)) furthestRead[key] = before;
        continue;
      }
      readInParts.add('$key|$p');
    } else {
      readWhole.add('$key|$p');
    }
    if (p > (furthestRead[key] ?? double.negativeInfinity)) furthestRead[key] = p;
  }

  final scored = <(Recommendation, int)>[];
  for (final e in entries) {
    if (e.status != ReadingStatus.wantToRead || exclude.contains(e.workId)) continue;
    final position = e.book.seriesPosition;
    final part = e.book.partNumber;
    final story = '${_seriesKey(e.book)}|$position';
    // Already read the other way it's published.
    if ((part == null ? readInParts : readWhole).contains(story)) continue;
    final before = e.book.partBefore;
    if (before != null && !(partsRead[story]?.contains(before) ?? false)) continue;
    if (position != null && position > 1) {
      final read = furthestRead[_seriesKey(e.book)];
      // The book before it (1.5 counts for 2, as novellas sit between) is read.
      if (read == null || read < position.ceil() - 1) continue;
    }
    final released = e.book.firstPublishedYear;
    if (released != null && released > year) continue;
    final byAuthor = 2 * sum(e.book.authorNames, authors);
    final byGenre = sum(e.book.genres, genres);
    final score = byAuthor + byGenre;
    if (score == 0) continue;
    final author = top(e.book.authorNames, authors);
    final genre = top(e.book.genres, genres);
    // Name whichever side added more to the score, all its matches counted.
    final rec = author != null && byAuthor >= byGenre
        ? Recommendation(entry: e, reason: RecommendationReason.author, basis: author.$1)
        : Recommendation(entry: e, reason: RecommendationReason.genre, basis: genre!.$1);
    scored.add((rec, score));
  }
  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    if (byScore != 0) return byScore;
    final byAdded = b.$1.entry.addedAt.compareTo(a.$1.entry.addedAt);
    return byAdded != 0 ? byAdded : a.$1.entry.workId.compareTo(b.$1.entry.workId);
  });
  final picks = [for (final (r, _) in scored.take(limit)) r];
  if (picks.length < 2) return picks;
  final shift = day % picks.length;
  return [...picks.skip(shift), ...picks.take(shift)];
}

/// Days since the epoch for [now]'s calendar date, for [recommendFromLibrary].
int dayNumber(DateTime now) =>
    DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// The reader's favourite authors and genres, most liked first (at most
/// [limit] each), from the same taste as [recommendFromLibrary]. Names keep
/// the spelling of the first book they were seen on.
({List<String> authors, List<String> genres}) topTastes(
  Iterable<LibraryEntry> entries, {
  int limit = 3,
}) {
  final authors = <String, (String, int)>{};
  final genres = <String, (String, int)>{};
  void count(Map<String, (String, int)> into, String name, int w) {
    final k = _key(name);
    if (k.isEmpty) return;
    final (shown, total) = into[k] ?? (name.trim(), 0);
    into[k] = (shown, total + w);
  }

  for (final e in entries) {
    final w = tasteWeight(e);
    if (w == 0) continue;
    for (final a in e.book.authorNames) {
      count(authors, a, w);
    }
    for (final g in e.book.genres) {
      count(genres, g, w);
    }
  }
  List<String> best(Map<String, (String, int)> m) {
    final list = m.values.toList()
      ..sort((a, b) {
        final byTaste = b.$2.compareTo(a.$2);
        return byTaste != 0 ? byTaste : a.$1.compareTo(b.$1);
      });
    return [for (final (name, _) in list.take(limit)) name];
  }

  return (authors: best(authors), genres: best(genres));
}
