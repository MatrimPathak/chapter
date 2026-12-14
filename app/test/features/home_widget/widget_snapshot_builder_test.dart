import 'dart:convert';

import 'package:chapter/features/goals/domain/goal.dart';
import 'package:chapter/features/goals/presentation/goals_screen.dart';
import 'package:chapter/features/home_widget/application/widget_snapshot_builder.dart';
import 'package:chapter/features/home_widget/domain/widget_snapshot.dart';
import 'package:chapter/features/insights/domain/stats_engine.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/library_providers.dart';
import 'package:chapter/features/library/presentation/library_screen.dart';
import 'package:chapter/features/progress/domain/progress_event.dart';
import 'package:chapter/features/progress/domain/reading_position.dart';
import 'package:chapter/features/reading/domain/reading_session.dart';
import 'package:chapter/features/reading/domain/session_clock.dart';
import 'package:chapter/features/shelves/domain/shelf.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final l10n = lookupAppLocalizations(const Locale('en'));
final t0 = DateTime(2026, 12, 13, 9);

LibraryEntry entry(
  String id, {
  ReadingStatus status = ReadingStatus.reading,
  String? cover,
  bool favorite = false,
  double? series,
  String? activeEdition,
}) => LibraryEntry(
  workId: id,
  status: status,
  book: BookSummary(
    title: 'Title $id',
    authorNames: const ['Author'],
    coverUrl: cover,
    seriesName: series == null ? null : 'Saga',
    seriesPosition: series,
  ),
  addedAt: t0.subtract(const Duration(days: 30)),
  statusChangedAt: t0.subtract(const Duration(days: 20)),
  isFavorite: favorite,
  activeEditionId: activeEdition,
  activeReadThroughId: 'rt-$id',
);

ProgressEvent page(String workId, int page, double fraction, {String? edition, int ago = 1}) =>
    ProgressEvent(
      id: 'p-$workId-$page-$edition',
      workId: workId,
      readThroughId: 'rt-$workId',
      editionId: edition,
      position: ReadingPosition.page(page: page),
      fraction: fraction,
      isApproximate: false,
      source: ProgressSource.manual,
      recordedAt: t0.subtract(Duration(hours: ago)),
    );

ShelfItem item(LibraryEntry e, [List<ProgressEvent> editions = const []]) =>
    ShelfItem(e, ProgressEvent.furthest(editions), editions: editions);

WidgetSnapshot build(
  List<ShelfItem> shelf, {
  Map<String, List<UserEdition>> editions = const {},
  ActiveSession? session,
  List<Shelf> shelves = const [],
  List<ShelfBook> links = const [],
  LibrarySort sort = LibrarySort.recent,
}) => buildWidgetSnapshot(
  l10n: l10n,
  shelf: shelf,
  userEditions: editions,
  session: session,
  shelves: shelves,
  links: links,
  shelfSort: sort,
  defaultTimerMin: 25,
  now: t0,
);

void main() {
  group('Continue reading', () {
    test("same books, order and words as Home's Continue reading", () {
      final shelf = [
        item(entry('old', cover: 'https://c/old.jpg', series: 3), [page('old', 50, 0.25, ago: 48)]),
        item(entry('new'), [page('new', 142, 0.5)]),
        item(entry('done', status: ReadingStatus.read)),
        item(entry('unstarted')),
      ];
      final snap = build(shelf);
      final home = continueReading(shelf);
      expect([for (final b in snap.reading) b.workId], [for (final i in home) i.entry.workId]);
      expect(snap.reading.map((b) => b.workId), isNot(contains('done')));
      for (final (i, b) in snap.reading.indexed) {
        final card = cardData(l10n, home[i]);
        expect(b.title, card.title);
        expect(b.author, card.author);
        expect(b.progress, card.progress);
        expect(b.progressLabel, [?card.progressLabel, ?card.caption].join(' · '));
        expect(b.seriesBadge, card.seriesBadge);
      }
      final old = snap.reading.firstWhere((b) => b.workId == 'old');
      expect(old.progressLabel, 'p. 50 of 200 · 25%');
      expect(old.seriesBadge, '#3');
      expect(old.coverKey, coverKeyFor('https://c/old.jpg'));
      expect(snap.reading.firstWhere((b) => b.workId == 'unstarted').coverKey, isNull);
      expect(snap.defaultTimerMin, 25);
    });

    test('holds 10 books and counts the rest', () {
      final shelf = [
        for (var i = 0; i < 13; i++) item(entry('b$i'), [page('b$i', 10, 0.1, ago: i)]),
      ];
      final snap = build(shelf);
      expect(snap.reading, hasLength(WidgetSnapshot.maxReading));
      expect(snap.moreReading, 3);
      expect(snap.reading.first.workId, 'b0', reason: 'most recent first');
    });

    test('edition rows only with more than one edition; then the label is percent only', () {
      const pb = UserEdition(editionId: 'pb', workId: 'w', format: 'paperback', pageCount: 400);
      const kindle = UserEdition(editionId: 'k', workId: 'w', format: 'kindle', pageCount: 300);
      final one = build(
        [
          item(entry('w', activeEdition: 'pb'), [page('w', 200, 0.5, edition: 'pb')]),
        ],
        editions: const {
          'w': [pb, kindle],
        },
      );
      expect(one.reading.single.editions, isEmpty);
      expect(one.reading.single.progressLabel, 'p. 200 of 400 · 50%');

      final two = build(
        [
          item(entry('w', activeEdition: 'pb'), [
            page('w', 200, 0.5, edition: 'pb'),
            page('w', 60, 0.2, edition: 'k', ago: 5),
          ]),
        ],
        editions: const {
          'w': [pb, kindle],
        },
      );
      final book = two.reading.single;
      expect(book.progressLabel, '50%');
      expect([for (final e in book.editions) e.label], ['Paperback', 'Kindle']);
      expect(book.editions.first.percentLabel, '50%');
    });

    test('an audiobook with its own art is square', () {
      const audible = UserEdition(
        editionId: 'a',
        workId: 'w',
        format: 'audible',
        coverUrl: 'https://c/a.jpg',
      );
      final snap = build(
        [item(entry('w', cover: 'https://c/a.jpg', activeEdition: 'a'))],
        editions: const {
          'w': [audible],
        },
      );
      expect(snap.reading.single.squareCover, isTrue);
    });
  });

  group('session', () {
    ActiveSession session(SessionClock clock) => ActiveSession(id: 's', workId: 'w', clock: clock);
    final started = t0.subtract(const Duration(minutes: 10));

    test('running: counts down to the planned end', () {
      final snap = build(
        const [],
        session: session(SessionClock.start(started, const Duration(minutes: 30))),
      );
      final s = snap.session!;
      expect(s.state, WidgetSessionState.running);
      expect(s.plannedSec, 1800);
      expect(s.remainingSec, 1200);
      expect(s.endsAt, t0.add(const Duration(minutes: 20)));
    });

    test('paused: no end time, the time left stays put', () {
      final clock = SessionClock.start(
        started,
        const Duration(minutes: 30),
      ).pause(t0.subtract(const Duration(minutes: 5)));
      final s = build(const [], session: session(clock)).session!;
      expect(s.state, WidgetSessionState.paused);
      expect(s.remainingSec, 25 * 60);
      expect(s.endsAt, isNull);
    });

    test("carries its book's title and cover, for the widget's timer", () {
      final snap = build([
        item(entry('w', cover: 'https://covers/w.jpg')),
      ], session: session(SessionClock.start(started, const Duration(minutes: 30))));
      final s = snap.session!;
      expect(s.title, 'Title w');
      expect(s.coverKey, coverKeyFor('https://covers/w.jpg'));
      expect(snap.coverKeys, contains(s.coverKey));
      expect(s.toJson()['title'], 'Title w');
      // A book no longer on the shelf: the session still shows, untitled.
      expect(
        build(
          const [],
          session: session(SessionClock.start(started, const Duration(minutes: 30))),
        ).session!.title,
        isNull,
      );
    });

    test('ended but unsaved, and no session', () {
      final clock = SessionClock.start(started, const Duration(minutes: 30)).end(t0);
      expect(build(const [], session: session(clock)).session!.state, WidgetSessionState.ended);
      expect(build(const []).session, isNull);
    });
  });

  group('shelves', () {
    test('Favourites first, then your shelves, each in the order the app shows', () {
      final shelf = [
        item(entry('a', status: ReadingStatus.read, favorite: true, cover: 'https://c/a.jpg')),
        item(entry('b', status: ReadingStatus.read)),
        item(entry('c', status: ReadingStatus.read)),
      ];
      final snap = build(
        shelf,
        shelves: const [Shelf(id: 's1', name: 'Comfort reads')],
        links: const [
          ShelfBook(shelfId: 's1', workId: 'b', position: 1),
          ShelfBook(shelfId: 's1', workId: 'c', position: 0),
        ],
        sort: LibrarySort.manual,
      );
      expect([for (final s in snap.shelves) s.name], ['Favourites', 'Comfort reads']);
      expect(snap.shelves.first.id, favoritesShelfId);
      expect([for (final b in snap.shelves.first.books) b.workId], ['a']);
      expect(snap.shelves.first.books.single.coverKey, coverKeyFor('https://c/a.jpg'));
      expect([for (final b in snap.shelves.last.books) b.workId], ['c', 'b']);
    });

    test('keeps 12 covers and the full count', () {
      final shelf = [
        for (var i = 0; i < 15; i++) item(entry('f$i', status: ReadingStatus.read, favorite: true)),
      ];
      final fav = build(shelf).shelves.first;
      expect(fav.books, hasLength(WidgetSnapshot.maxShelfBooks));
      expect(fav.total, 15);
    });
  });

  test('the JSON holds nothing about the account', () {
    final snap = build(
      [
        item(entry('w', cover: 'https://c/w.jpg'), [page('w', 10, 0.1)]),
      ],
      session: ActiveSession(
        id: 's',
        workId: 'w',
        clock: SessionClock.start(t0, const Duration(minutes: 30)),
      ),
    );
    final json = jsonEncode(snap.toJson());
    expect(json, isNot(contains('uid')));
    expect(json, isNot(contains('email')));
    expect(json, isNot(contains('rt-w')), reason: 'no internal read-through ids');
    expect(snap.toJson()['version'], WidgetSnapshot.version);
    expect(snap.coverKeys, {coverKeyFor('https://c/w.jpg')});
  });

  test('cover keys are stable, distinct and safe as file names', () {
    const a = 'https://covers.example/a.jpg';
    expect(coverKeyFor(a), coverKeyFor(a));
    expect(coverKeyFor(a), isNot(coverKeyFor('https://covers.example/b.jpg')));
    expect(coverKeyFor(a), matches(RegExp(r'^cover_[0-9a-f]{16}_\d+$')));
    final shelf = [item(entry('w', cover: a))];
    expect(coverUrlsOf(shelf), {coverKeyFor(a): a});
  });

  group('goals (HW7, docs/10 §11)', () {
    // The app has these from its Material localizations before any snapshot.
    setUpAll(() => initializeDateFormatting('en'));
    ReadingSession read(String id, String day, int minutes) => ReadingSession(
      id: id,
      workId: 'w',
      readThroughId: 'r',
      startedAt: DateTime.parse('${day}T08:00:00'),
      endedAt: DateTime.parse('${day}T09:00:00'),
      plannedDurationSec: minutes * 60,
      activeDurationSec: minutes * 60,
      localDate: day,
      tzOffsetMin: 0,
      completion: SessionCompletion.completed,
    );
    StatsEngine stats(int todayMinutes) => StatsEngine(
      StatsInput(
        sessions: [
          read('a', '2026-12-11', 30),
          read('b', '2026-12-12', 30),
          read('c', '2026-12-13', todayMinutes),
        ],
      ),
      toLocal: (t) => t,
    );
    const daily = Goal(
      id: 'daily',
      metric: GoalMetric.minutes,
      period: GoalPeriod.daily,
      start: '2026-12-01',
      end: '9999-12-31',
      target: 20,
    );
    const december = Goal(
      id: 'dec',
      metric: GoalMetric.minutes,
      period: GoalPeriod.month,
      start: '2026-12-01',
      end: '2026-12-31',
      target: 600,
    );
    const november = Goal(
      id: 'nov',
      metric: GoalMetric.books,
      period: GoalPeriod.month,
      start: '2026-11-01',
      end: '2026-11-30',
      target: 3,
    );
    const nextYear = Goal(
      id: 'y27',
      metric: GoalMetric.books,
      period: GoalPeriod.year,
      start: '2027-01-01',
      end: '2027-12-31',
      target: 24,
    );
    WidgetSnapshot withGoals(StatsEngine s, [List<Goal> goals = const []]) => buildWidgetSnapshot(
      l10n: l10n,
      shelf: const [],
      userEditions: const {},
      session: null,
      shelves: const [],
      links: const [],
      shelfSort: LibrarySort.recent,
      defaultTimerMin: 25,
      now: t0,
      goals: goals,
      stats: s,
    );

    test("AC-GL1/GL2: Home's goals in Home's order, in the Goals screen's words", () {
      final s = stats(10);
      final snap = withGoals(s, [december, november, nextYear, daily]);
      expect(snap.goalsDay, '2026-12-13');
      expect([for (final g in snap.goals) g.id], ['daily', 'dec', 'y27']);
      for (final (goal, w) in [(daily, snap.goals[0]), (december, snap.goals[1])]) {
        final p = s.goalProgress(goal, today: '2026-12-13');
        expect(w.value, goalValueText(l10n, goal, p));
        expect(w.period, goalPeriodTextIn(l10n, 'en', goal, progress: p));
        expect(w.fraction, p.fraction);
      }
      expect(snap.goals[0].value, '10 of 20 minutes today');
      expect(snap.goals[0].period, 'Every day · 2-day streak');
      expect(snap.goals[2].start, '2027-01-01', reason: 'kept, to show on its first day');
      expect(snap.goals[1].nextValue, isNull, reason: 'only daily goals roll over');
    });

    test('AC-GL3: tomorrow starts at nothing; the streak lasts only if today counted', () {
      final open = withGoals(stats(10), [daily]).goals.single;
      expect(open.nextValue, '0 of 20 minutes today');
      expect(open.nextPeriod, 'Every day', reason: 'today missed: no streak tomorrow');
      expect(open.laterPeriod, 'Every day');

      final met = withGoals(stats(25), [daily]).goals.single;
      expect(met.period, 'Every day · 3-day streak');
      expect(met.nextPeriod, 'Every day · 3-day streak');
      expect(met.laterPeriod, 'Every day');
    });

    test('no stats yet, or no goals: no goals and no day', () {
      final none = buildWidgetSnapshot(
        l10n: l10n,
        shelf: const [],
        userEditions: const {},
        session: null,
        shelves: const [],
        links: const [],
        shelfSort: LibrarySort.recent,
        defaultTimerMin: 25,
        now: t0,
        goals: const [daily],
      );
      expect(none.goals, isEmpty);
      expect(none.goalsDay, isNull);
      final json = jsonDecode(jsonEncode(withGoals(stats(10), [daily]).toJson())) as Map;
      expect((json['goals'] as List).single, containsPair('nextValue', '0 of 20 minutes today'));
      expect(json['goalsDay'], '2026-12-13');
    });
  });
}
