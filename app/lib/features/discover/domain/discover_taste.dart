import 'package:meta/meta.dart';

import '../../home/domain/recommendation.dart' show tasteWeight;
import '../../library/domain/library_models.dart';

/// Why Discover shows a row of books like [entry].
enum SeedReason {
  /// The reader is reading it now.
  reading,

  /// The reader finished it and loved it (4½ stars or more, or a favourite).
  loved,

  /// The reader finished it recently, or liked it.
  read,
}

/// A book Discover builds a "Because you …" row on.
@immutable
class DiscoverSeed {
  const DiscoverSeed(this.entry, this.reason);

  final LibraryEntry entry;
  final SeedReason reason;
}

const _day = Duration(days: 1);

String _key(String s) => s.trim().toLowerCase();

String? _seriesKey(BookSummary b) {
  final id = b.seriesId;
  if (id != null && id.isNotEmpty) return 'id:$id';
  final name = b.seriesName;
  return name == null || _key(name).isEmpty ? null : 'name:${_key(name)}';
}

/// Up to [limit] books from the reader's own reading to base Discover on:
/// what they're reading now (most recently started first, at most two), then
/// books they finished and liked, favouring recent ones. The finished books
/// rotate by [day] (days since the epoch) among the best few, so Discover
/// changes from one day to the next. One book per series, so two rows aren't
/// built on the same series. Books rated 2 or less are never used.
List<DiscoverSeed> discoverSeeds(
  Iterable<LibraryEntry> entries, {
  required DateTime now,
  int day = 0,
  int limit = 3,
}) {
  DateTime changed(LibraryEntry e) => e.statusChangedAt ?? e.addedAt;
  final reading = [
    for (final e in entries)
      if (e.status == ReadingStatus.reading && !(e.rating != null && e.rating! <= 2)) e,
  ]..sort((a, b) => changed(b).compareTo(changed(a)));

  // A finished book's pull: its taste weight, plus a boost while it's recent.
  int pull(LibraryEntry e) {
    final age = now.difference(changed(e));
    final recent = age < _day * 60
        ? 3
        : age < _day * 365
        ? 1
        : 0;
    return tasteWeight(e) + recent;
  }

  final read =
      [
        for (final e in entries)
          if (e.status == ReadingStatus.read && tasteWeight(e) > 0) e,
      ]..sort((a, b) {
        final byPull = pull(b).compareTo(pull(a));
        if (byPull != 0) return byPull;
        final byDate = changed(b).compareTo(changed(a));
        return byDate != 0 ? byDate : a.workId.compareTo(b.workId);
      });
  // Rotate among the best few, so the row isn't the same book every day.
  final best = read.take(6).toList();
  final shift = best.isEmpty ? 0 : day % best.length;
  final rotated = [...best.skip(shift), ...best.take(shift), ...read.skip(6)];

  final picks = <DiscoverSeed>[];
  final series = <String>{};
  bool add(LibraryEntry e, SeedReason reason) {
    final key = _seriesKey(e.book);
    if (key != null && !series.add(key)) return false;
    picks.add(DiscoverSeed(e, reason));
    return true;
  }

  var current = 0;
  for (final e in reading) {
    if (current == 2 || picks.length == limit) break;
    if (add(e, SeedReason.reading)) current++;
  }
  for (final e in rotated) {
    if (picks.length == limit) break;
    final loved = e.isFavorite || (e.rating ?? 0) >= 4.5;
    add(e, loved ? SeedReason.loved : SeedReason.read);
  }
  return picks;
}

/// Genres too broad to make a row of their own.
const _tooBroad = {
  'fiction',
  'nonfiction',
  'non-fiction',
  'general',
  'novel',
  'novels',
  'literature',
  'adult',
  'adult fiction',
  'books',
  'audiobook',
  'ebook',
  'english',
  'large type books',
  'fiction in english',
};

/// Whether [theme] reads as a genre, mood or trope worth a row: not too
/// broad, and not a library-catalogue subject heading ("Fiction, romance,
/// general", "Man-woman relationships -- Fiction").
bool isUsableTheme(String theme) {
  final t = _key(theme);
  if (t.length < 3 || t.length > 32) return false;
  if (_tooBroad.contains(t)) return false;
  return !RegExp(r'[,:;()\[\]]|--|\d').hasMatch(t);
}

/// Up to [limit] genres or tropes the reader keeps coming back to,
/// from the books they're reading and the ones they liked: each book's own
/// genres plus [themesByWork] (what the catalog says those books are about,
/// keyed by work id). A book being read counts 2; a finished one its taste
/// weight. A theme needs at least 2 to count, so one book alone doesn't make
/// a row. The best few rotate by [day]. Names keep the first spelling seen.
List<String> discoverThemes(
  Iterable<LibraryEntry> entries, {
  Map<String, List<String>> themesByWork = const {},
  Set<String> exclude = const {},
  int day = 0,
  int limit = 2,
}) {
  final taste = <String, (String, int)>{};
  for (final e in entries) {
    final weight = switch (e.status) {
      ReadingStatus.reading => (e.rating != null && e.rating! <= 2) ? 0 : 2,
      ReadingStatus.read => tasteWeight(e),
      _ => 0,
    };
    if (weight == 0) continue;
    final seen = <String>{};
    for (final theme in [...e.book.genres, ...?themesByWork[e.workId]]) {
      final k = _key(theme);
      if (!isUsableTheme(theme) || exclude.contains(k) || !seen.add(k)) continue;
      final (shown, total) = taste[k] ?? (theme.trim(), 0);
      taste[k] = (shown, total + weight);
    }
  }
  final ranked = taste.values.where((t) => t.$2 >= 2).toList()
    ..sort((a, b) {
      final byTaste = b.$2.compareTo(a.$2);
      return byTaste != 0 ? byTaste : a.$1.compareTo(b.$1);
    });
  final best = [for (final (name, _) in ranked.take(5)) name];
  if (best.isEmpty) return best;
  final shift = day % best.length;
  return [...best.skip(shift), ...best.take(shift)].take(limit).toList();
}
