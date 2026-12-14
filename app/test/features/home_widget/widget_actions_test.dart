import 'package:chapter/core/database/app_database.dart';
import 'package:chapter/core/sync/lww_store.dart';
import 'package:chapter/core/utils/clock.dart';
import 'package:chapter/core/utils/id_generator.dart';
import 'package:chapter/features/home_widget/application/widget_actions.dart';
import 'package:chapter/features/library/data/lww_library_repository.dart';
import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/reading/application/session_service.dart';
import 'package:chapter/features/reading/data/drift_active_session_store.dart';
import 'package:chapter/features/reading/domain/reading_session.dart';
import 'package:chapter/features/reading/domain/session_clock.dart';
import 'package:chapter/features/reading/domain/session_ports.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_session_ports.dart';

const book = BookSummary(title: 'The Deal', authorNames: ['Elle Kennedy'], pageCount: 400);
const kindle = UserEdition(editionId: 'e1', workId: 'w1', format: 'kindle', pageCount: 400);

/// Widget buttons that act in place (docs/10 §3.2, HW4), run with Chapter's
/// own session service as the background engine runs them.
void main() {
  final t0 = DateTime.utc(2026, 12, 13, 20);
  late AppDatabase db;
  late FakeClock clock;
  late LwwLibraryRepository library;
  late FakeSessionNotifications notifications;
  late FakeFocusMode focus;
  late ActiveSessionStore store;

  /// Each engine builds its own service over the one database.
  SessionService service() => SessionService(
    store: DriftActiveSessionStore(db, clock),
    library: library,
    notifications: notifications,
    focus: focus,
    clock: clock,
    ids: const UuidV7Generator(),
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = FakeClock(t0);
    library = LwwLibraryRepository(
      store: LwwStore(db: db, clock: clock, ids: const UuidV7Generator()),
      db: db,
      clock: clock,
      ids: const UuidV7Generator(),
      uid: 'u1',
      onLocalWrite: () {},
    );
    notifications = FakeSessionNotifications();
    focus = FakeFocusMode();
    store = DriftActiveSessionStore(db, clock);
    await library.add(workId: 'w1', book: book, edition: kindle);
    await library.add(
      workId: 'w2',
      book: const BookSummary(title: 'The Mistake', authorNames: ['Elle Kennedy']),
    );
  });

  tearDown(() => db.close());

  Future<ActiveSession?> act(WidgetAction a, {bool focusWanted = false}) => runWidgetAction(
    a,
    service: service(),
    planned: const Duration(minutes: 20),
    focusWanted: () async => focusWanted,
  );

  group('links', () {
    test('parse what the Android widgets send, and nothing else', () {
      expect(
        WidgetAction.parse(Uri.parse('chapter-widget://start/w%201')),
        const WidgetAction(WidgetActionKind.start, 'w 1'),
      );
      expect(
        WidgetAction.parse(Uri.parse('chapter-widget://pause')),
        const WidgetAction(WidgetActionKind.pause),
      );
      expect(
        WidgetAction.parse(Uri.parse('chapter-widget://resume')),
        const WidgetAction(WidgetActionKind.resume),
      );
      expect(
        WidgetAction.parse(Uri.parse('chapter-widget://stop')),
        const WidgetAction(WidgetActionKind.stop),
      );
      for (final bad in [
        null,
        'chapter-widget://start',
        'chapter-widget://start/',
        'chapter-widget://delete',
        'chapter://pause',
        'https://pause',
      ]) {
        expect(WidgetAction.parse(bad == null ? null : Uri.parse(bad)), isNull, reason: bad);
      }
      const a = WidgetAction(WidgetActionKind.start, 'w/1');
      expect(WidgetAction.parse(a.toUri()), a);
    });
  });

  test('start: the default length, Do Not Disturb only when the last session used it', () async {
    final s = await act(const WidgetAction(WidgetActionKind.start, 'w1'));
    await settle();
    expect(s, isNotNull);
    final stored = (await store.read())!;
    expect(stored.workId, 'w1');
    expect(stored.clock.planned, const Duration(minutes: 20));
    expect(stored.clock.state, ClockState.running);
    expect(stored.focusModeOn, isFalse);
    expect(focus.applied, isFalse);
    expect(notifications.scheduledEnd, t0.add(const Duration(minutes: 20)));
  });

  test('start with Do Not Disturb wanted and granted turns it on', () async {
    await act(const WidgetAction(WidgetActionKind.start, 'w1'), focusWanted: true);
    expect((await store.read())!.focusModeOn, isTrue);
    expect(focus.applied, isTrue);
  });

  test('start with Do Not Disturb wanted but no access still starts, without it', () async {
    focus.accessState = FocusAccess.denied;
    await act(const WidgetAction(WidgetActionKind.start, 'w1'), focusWanted: true);
    final stored = (await store.read())!;
    expect(stored.clock.state, ClockState.running);
    expect(stored.focusModeOn, isFalse);
  });

  test('a stale start during a session keeps that session', () async {
    await act(const WidgetAction(WidgetActionKind.start, 'w1'));
    final first = (await store.read())!;
    await act(const WidgetAction(WidgetActionKind.start, 'w2'));
    final after = (await store.read())!;
    expect(after.id, first.id);
    expect(after.workId, 'w1');
  });

  test('pause, resume and stop act on the stored session; stop leaves it unsaved', () async {
    await act(const WidgetAction(WidgetActionKind.start, 'w1'));
    clock.advance(const Duration(minutes: 5));
    await act(const WidgetAction(WidgetActionKind.pause));
    var s = (await store.read())!;
    expect(s.clock.state, ClockState.paused);
    expect(s.clock.remaining(clock.now()), const Duration(minutes: 15));
    expect(notifications.scheduledEnd, isNull);

    clock.advance(const Duration(minutes: 3)); // paused: no time passes
    await act(const WidgetAction(WidgetActionKind.resume));
    s = (await store.read())!;
    expect(s.clock.state, ClockState.running);
    expect(s.clock.remaining(clock.now()), const Duration(minutes: 15));

    clock.advance(const Duration(minutes: 2));
    await act(const WidgetAction(WidgetActionKind.stop));
    s = (await store.read())!;
    expect(s.clock.state, ClockState.ended, reason: 'ended, waiting for its summary in Chapter');
    expect(s.clock.elapsed(clock.now()), const Duration(minutes: 7));
  });

  test("buttons that don't fit the session's state do nothing", () async {
    expect(await act(const WidgetAction(WidgetActionKind.pause)), isNull);
    expect(await act(const WidgetAction(WidgetActionKind.stop)), isNull);
    expect(await store.read(), isNull, reason: 'no session made up');

    await act(const WidgetAction(WidgetActionKind.start, 'w1'));
    await act(const WidgetAction(WidgetActionKind.resume)); // already running
    expect((await store.read())!.clock.state, ClockState.running);
    await act(const WidgetAction(WidgetActionKind.stop));
    final ended = (await store.read())!;
    await act(const WidgetAction(WidgetActionKind.pause)); // after it ended
    expect((await store.read())!.toJson(), ended.toJson());
  });

  test('a session that ran out while nobody looked is ended at its planned end', () async {
    await act(const WidgetAction(WidgetActionKind.start, 'w1'));
    clock.advance(const Duration(hours: 2));
    await act(const WidgetAction(WidgetActionKind.pause));
    final s = (await store.read())!;
    expect(s.clock.state, ClockState.ended);
    expect(s.clock.elapsed(clock.now()), const Duration(minutes: 20));
  });

  test('AC-T5: the app and the widget start at the same moment: one session', () async {
    final app = service();
    final results = await Future.wait([
      app
          .start(workId: 'w2', planned: const Duration(minutes: 45))
          .then<Object?>((s) => s.id, onError: (Object e) => e),
      act(const WidgetAction(WidgetActionKind.start, 'w1')),
    ]);
    final stored = (await store.read())!;
    expect(await db.select(db.activeSessions).get(), hasLength(1));
    // Whichever won, the loser sees the winner's session, not its own.
    if (results[0] is StateError) {
      expect(stored.workId, 'w1');
    } else {
      expect(results[0], stored.id);
      expect(stored.workId, 'w2');
    }
  });
}

Future<void> settle() => Future<void>.delayed(Duration.zero);
