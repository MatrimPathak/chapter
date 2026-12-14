import 'package:meta/meta.dart';

/// What the home screen widgets show, written by the app for the native
/// widgets to read (docs/10 §5.1). Widgets never open the database or call
/// Firebase: this snapshot and the cover files it names are all they see.
///
/// Holds only what is drawn: titles, labels already in the reader's
/// language, progress numbers, the live session's clock and cover file keys.
/// Never a user id, email, notes or tokens.
@immutable
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.defaultTimerMin,
    this.reading = const [],
    this.moreReading = 0,
    this.session,
    this.shelves = const [],
    this.goals = const [],
    this.goalsDay,
  });

  /// Bumped when the JSON shape changes, so native code can ignore a
  /// snapshot it doesn't understand.
  static const version = 1;

  /// Most books the Continue reading stack holds; the rest are [moreReading].
  static const maxReading = 10;

  /// Most covers kept per shelf.
  static const maxShelfBooks = 12;

  /// The timer length a session started from the widget gets.
  final int defaultTimerMin;

  /// Books in progress, in Home's Continue reading order.
  final List<WidgetBook> reading;

  /// Books in progress beyond [maxReading] ("+N more").
  final int moreReading;

  /// The live session, or `null`.
  final WidgetSession? session;

  /// Favourites first, then the reader's own shelves.
  final List<WidgetShelf> shelves;

  /// Goals not yet ended on [goalsDay], daily first, as Home shows them
  /// (docs/10 §11).
  final List<WidgetGoal> goals;

  /// The reader's `YYYY-MM-DD` the goals' numbers are for. A widget drawing
  /// on a later day shows each daily goal's next-day texts (§11.4).
  final String? goalsDay;

  /// Covers that also need their colours and blurred backdrop: the books
  /// in progress (each card takes its book's), and each shelf's first cover
  /// (the shelf widget is tinted by it).
  Set<String> get artKeys => {
    for (final b in reading) ?b.coverKey,
    for (final s in shelves) ?s.books.firstOrNull?.coverKey,
  };

  /// Every cover file key the snapshot refers to.
  Set<String> get coverKeys => {
    ?session?.coverKey,
    for (final b in reading) ?b.coverKey,
    for (final s in shelves)
      for (final b in s.books) ?b.coverKey,
  };

  Map<String, Object?> toJson() => {
    'version': version,
    'defaultTimerMin': defaultTimerMin,
    'reading': [for (final b in reading) b.toJson()],
    'moreReading': moreReading,
    'session': session?.toJson(),
    'shelves': [for (final s in shelves) s.toJson()],
    'goals': [for (final g in goals) g.toJson()],
    'goalsDay': goalsDay,
  };
}

/// One reading goal, with its texts already in the reader's language, the
/// same words the Goals screen shows (docs/10 §11.2).
@immutable
class WidgetGoal {
  const WidgetGoal({
    required this.id,
    required this.daily,
    required this.start,
    required this.end,
    required this.fraction,
    required this.value,
    required this.period,
    this.nextValue,
    this.nextPeriod,
    this.laterPeriod,
  });

  final String id;
  final bool daily;

  /// Inclusive `YYYY-MM-DD` dates: before [start] the widget hides the
  /// goal, after [end] too.
  final String start;
  final String end;

  /// 0–1, for the ring and the bar.
  final double fraction;

  /// "18 of 30 pages today".
  final String value;

  /// "Every day · 12-day streak", "December 2026", …
  final String period;

  /// A daily goal the next day: "0 of 30 pages today".
  final String? nextValue;

  /// A daily goal's period line the next day: the streak kept only if
  /// today counts toward it.
  final String? nextPeriod;

  /// Two days or more later: no streak ("Every day").
  final String? laterPeriod;

  Map<String, Object?> toJson() => {
    'id': id,
    'daily': daily,
    'start': start,
    'end': end,
    'fraction': fraction,
    'value': value,
    'period': period,
    'nextValue': nextValue,
    'nextPeriod': nextPeriod,
    'laterPeriod': laterPeriod,
  };
}

/// One card of Continue reading, as Home's card shows it.
@immutable
class WidgetBook {
  const WidgetBook({
    required this.workId,
    required this.title,
    this.author,
    this.coverKey,
    this.squareCover = false,
    this.progress,
    this.progressLabel = '',
    this.isApproximate = false,
    this.seriesBadge,
    this.editions = const [],
    this.monogram = 0,
  });

  final String workId;
  final String title;
  final String? author;

  /// Which of the cover placeholder colours the monogram cover uses, the
  /// same one the app picks (`_MonogramCover`).
  final int monogram;

  /// Key of the cover file; `null` draws the monogram cover.
  final String? coverKey;
  final bool squareCover;

  /// 0–1; `null` hides the bar.
  final double? progress;

  /// The meta line under the bar, e.g. "p. 142 of 380"; empty for none.
  final String progressLabel;
  final bool isApproximate;

  /// "#3" on the cover's corner.
  final String? seriesBadge;

  /// One row per edition read, only when there is more than one.
  final List<WidgetEdition> editions;

  Map<String, Object?> toJson() => {
    'workId': workId,
    'title': title,
    'author': author,
    'coverKey': coverKey,
    'squareCover': squareCover,
    'progress': progress,
    'progressLabel': progressLabel,
    'isApproximate': isApproximate,
    'seriesBadge': seriesBadge,
    'editions': [for (final e in editions) e.toJson()],
    'monogram': monogram,
  };
}

/// One edition's own progress on the Large card.
@immutable
class WidgetEdition {
  const WidgetEdition({
    required this.label,
    required this.fraction,
    required this.percentLabel,
    this.detail,
  });

  final String label;
  final String? detail;
  final double fraction;
  final String percentLabel;

  Map<String, Object?> toJson() => {
    'label': label,
    'detail': detail,
    'fraction': fraction,
    'percentLabel': percentLabel,
  };
}

enum WidgetSessionState { running, paused, ended }

/// The live session's clock. Native widgets count down from these
/// timestamps themselves (Android `Chronometer`, iOS `Text(timerInterval:)`),
/// so the time stays right without the app (TD-29).
@immutable
class WidgetSession {
  const WidgetSession({
    required this.workId,
    required this.state,
    required this.plannedSec,
    required this.remainingSec,
    this.endsAt,
    this.title,
    this.coverKey,
    this.squareCover = false,
  });

  final String workId;

  /// The book's title and cover for the timer, when Chapter knows them.
  final String? title;
  final String? coverKey;
  final bool squareCover;

  final WidgetSessionState state;
  final int plannedSec;

  /// Time left when the snapshot was written; what a paused or ended
  /// session shows.
  final int remainingSec;

  /// When a running session's timer reaches zero; `null` otherwise.
  final DateTime? endsAt;

  Map<String, Object?> toJson() => {
    'workId': workId,
    'state': state.name,
    'plannedSec': plannedSec,
    'remainingSec': remainingSec,
    'endsAtMs': endsAt?.millisecondsSinceEpoch,
    'title': title,
    'coverKey': coverKey,
    'squareCover': squareCover,
  };
}

/// One shelf for the Shelf widget.
@immutable
class WidgetShelf {
  const WidgetShelf({
    required this.id,
    required this.name,
    required this.total,
    this.books = const [],
  });

  final String id;
  final String name;

  /// All books on the shelf, including those past [WidgetSnapshot.maxShelfBooks].
  final int total;

  /// In the shelf's own order in the app.
  final List<WidgetShelfBook> books;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'total': total,
    'books': [for (final b in books) b.toJson()],
  };
}

@immutable
class WidgetShelfBook {
  const WidgetShelfBook({
    required this.workId,
    required this.title,
    this.coverKey,
    this.monogram = 0,
    this.seriesBadge,
  });

  final String workId;

  /// As [WidgetBook.monogram].
  final int monogram;

  /// "#3" in the cover's corner, as the app's shelves show it.
  final String? seriesBadge;

  /// For the monogram and for screen readers.
  final String title;

  /// Shelves show every cover portrait, as the app's shelves do.
  final String? coverKey;

  Map<String, Object?> toJson() => {
    'workId': workId,
    'title': title,
    'coverKey': coverKey,
    'monogram': monogram,
    'seriesBadge': seriesBadge,
  };
}

/// A stable file key for a cover URL: the same URL always gets the same
/// file, so an unchanged cover is never fetched twice. Two 32-bit FNV-1a
/// hashes (forwards and backwards) and the length, so a widget's few hundred
/// covers can't realistically collide.
String coverKeyFor(String url) {
  int fnv(Iterable<int> units) {
    var hash = 0x811c9dc5;
    for (final unit in units) {
      hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  final units = url.codeUnits;
  String hex(int v) => v.toRadixString(16).padLeft(8, '0');
  return 'cover_${hex(fnv(units))}${hex(fnv(units.reversed))}_${units.length}';
}

/// The monogram cover's placeholder colour for [title]: the same index the
/// app's `_MonogramCover` takes from its five placeholder colours.
int monogramIndex(String title, {int colors = 5}) => title.hashCode.abs() % colors;
