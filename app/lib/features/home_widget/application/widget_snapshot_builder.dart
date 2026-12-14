import '../../../l10n/generated/app_localizations.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goals_screen.dart'
    show dailyFirst, goalPeriodTextIn, goalValueText;
import '../../insights/domain/stats_engine.dart';
import '../../library/domain/library_models.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_screen.dart'
    show LibrarySort, cardData, shelfCoverIsSquare, seriesBadge;
import '../../library/presentation/progress_format.dart' show editionProgressData;
import '../../reading/domain/reading_session.dart';
import '../../reading/domain/session_clock.dart';
import '../../shelves/domain/shelf.dart';
import '../../shelves/presentation/shelves_screen.dart' show booksOnShelf, orderShelfBooks;
import '../domain/widget_snapshot.dart';

/// Everything the widgets show, built from the same data and the same
/// functions as Home and Shelves, so a widget can't say something the app
/// doesn't (docs/10 §2.1, §4.1). Pure: no I/O.
///
/// [userEditions] holds each reading book's editions by work id (for the
/// square audiobook cover and the per-edition rows); a book missing from it
/// is treated as having none yet.
WidgetSnapshot buildWidgetSnapshot({
  required AppLocalizations l10n,
  required List<ShelfItem> shelf,
  required Map<String, List<UserEdition>> userEditions,
  required ActiveSession? session,
  required List<Shelf> shelves,
  required List<ShelfBook> links,
  required LibrarySort shelfSort,
  required int defaultTimerMin,
  required DateTime now,
  List<Goal> goals = const [],
  StatsEngine? stats,
}) {
  final today = stats?.dayOf(now);
  final reading = continueReading(shelf);
  final sessionItem = session == null
      ? null
      : shelf.where((i) => i.entry.workId == session.workId).firstOrNull;
  final sessionBook = sessionItem == null
      ? null
      : _book(l10n, sessionItem, userEditions[sessionItem.entry.workId] ?? const []);
  return WidgetSnapshot(
    defaultTimerMin: defaultTimerMin,
    reading: [
      for (final item in reading.take(WidgetSnapshot.maxReading))
        _book(l10n, item, userEditions[item.entry.workId] ?? const []),
    ],
    moreReading: reading.length > WidgetSnapshot.maxReading
        ? reading.length - WidgetSnapshot.maxReading
        : 0,
    session: session == null
        ? null
        : widgetSessionOf(
            session,
            now,
            title: sessionBook?.title,
            coverKey: sessionBook?.coverKey,
            squareCover: sessionBook?.squareCover ?? false,
          ),
    shelves: [
      _shelf(l10n.shelfFavorites, favoritesShelfId, shelf, links, shelfSort),
      for (final s in shelves) _shelf(s.name, s.id, shelf, links, shelfSort),
    ],
    goals: stats == null || today == null ? const [] : widgetGoals(l10n, goals, stats, today),
    goalsDay: stats == null ? null : today,
  );
}

/// The goals Home shows on [today], in Home's order (daily first), with the
/// Goals screen's own words. Goals that start later are kept, so the widget
/// can show them on their first day without Chapter.
List<WidgetGoal> widgetGoals(
  AppLocalizations l10n,
  List<Goal> goals,
  StatsEngine stats,
  String today,
) {
  final shown = [
    for (final g in goals)
      if (!g.isEnded(today)) g,
  ]..sort(dailyFirst);
  final locale = l10n.localeName;
  return [
    for (final g in shown)
      if (stats.goalProgress(g, today: today) case final p)
        WidgetGoal(
          id: g.id,
          daily: g.period == GoalPeriod.daily,
          start: g.start,
          end: g.end,
          fraction: p.fraction,
          value: goalValueText(l10n, g, p),
          period: goalPeriodTextIn(l10n, locale, g, progress: p),
          // Tomorrow the day starts at nothing, and the streak (which runs
          // to yesterday while a day is open) lasts only if today counted.
          nextValue: g.period == GoalPeriod.daily
              ? goalValueText(l10n, g, GoalProgress(value: 0, target: g.target, streak: 0))
              : null,
          nextPeriod: g.period == GoalPeriod.daily
              ? goalPeriodTextIn(
                  l10n,
                  locale,
                  g,
                  progress: GoalProgress(
                    value: 0,
                    target: g.target,
                    streak: p.isMet ? p.streak : 0,
                  ),
                )
              : null,
          laterPeriod: g.period == GoalPeriod.daily ? goalPeriodTextIn(l10n, locale, g) : null,
        ),
  ];
}

/// Home's featured card for [item]: the overall bar is the furthest edition,
/// and with more than one edition read each gets its own row while the main
/// label shows the percent only.
WidgetBook _book(AppLocalizations l10n, ShelfItem item, List<UserEdition> editions) {
  final rows = editionProgressData(l10n, item.editions, editions);
  final several = rows.length > 1;
  final data = cardData(
    l10n,
    item,
    percentOnly: several,
    squareCover: shelfCoverIsSquare(item.entry, editions),
  );
  return WidgetBook(
    workId: item.entry.workId,
    title: data.title,
    author: data.author,
    coverKey: _coverKey(data.coverUrl),
    squareCover: data.squareCover,
    progress: data.progress,
    // The card's meta line: label and caption, as `_MetaLine` joins them.
    progressLabel: [?data.progressLabel, ?data.caption].join(' · '),
    isApproximate: data.isApproximate,
    seriesBadge: data.seriesBadge,
    monogram: monogramIndex(data.title),
    editions: several
        ? [
            for (final r in rows)
              WidgetEdition(
                label: r.label,
                detail: r.detail,
                fraction: r.fraction,
                percentLabel: r.percentLabel,
              ),
          ]
        : const [],
  );
}

/// The widgets' view of [s] at [now]: its state, and the time left that a
/// paused or ended session shows. A running one also carries its end, which
/// the native timer counts down to (TD-29). Also used by widget actions
/// (`widget_background.dart`).
WidgetSession widgetSessionOf(
  ActiveSession s,
  DateTime now, {
  String? title,
  String? coverKey,
  bool squareCover = false,
}) {
  final clock = s.clock;
  return WidgetSession(
    title: title,
    coverKey: coverKey,
    squareCover: squareCover,
    workId: s.workId,
    state: switch (clock.state) {
      ClockState.running => WidgetSessionState.running,
      ClockState.paused => WidgetSessionState.paused,
      ClockState.ended => WidgetSessionState.ended,
    },
    plannedSec: clock.planned.inSeconds,
    remainingSec: clock.remaining(now).inSeconds,
    endsAt: clock.state == ClockState.running ? clock.plannedEndAt(now) : null,
  );
}

/// [id]'s books in the order the Shelves page shows them.
WidgetShelf _shelf(
  String name,
  String id,
  List<ShelfItem> all,
  List<ShelfBook> links,
  LibrarySort sort,
) {
  final books = orderShelfBooks(id, booksOnShelf(id, all, links), links, sort);
  return WidgetShelf(
    id: id,
    name: name,
    total: books.length,
    books: [
      for (final b in books.take(WidgetSnapshot.maxShelfBooks))
        WidgetShelfBook(
          workId: b.entry.workId,
          title: b.entry.book.title,
          coverKey: _coverKey(b.entry.book.coverUrl),
          monogram: monogramIndex(b.entry.book.title),
          seriesBadge: seriesBadge(b.entry.book.seriesPosition),
        ),
    ],
  );
}

String? _coverKey(String? url) => url == null || url.isEmpty ? null : coverKeyFor(url);

/// Each cover key used for a book in [shelf], with the URL it stands for.
Map<String, String> coverUrlsOf(List<ShelfItem> shelf) => {
  for (final i in shelf)
    if (i.entry.book.coverUrl case final String url when url.isNotEmpty) coverKeyFor(url): url,
};
