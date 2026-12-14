import 'dart:typed_data';

import 'package:chapter/features/home_widget/application/widget_snapshot_publisher.dart';
import 'package:chapter/features/home_widget/domain/widget_snapshot.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_widget_store.dart';

WidgetSnapshot snap(List<String> covers, {int timer = 30}) => WidgetSnapshot(
  defaultTimerMin: timer,
  reading: [for (final c in covers) WidgetBook(workId: c, title: c, coverKey: coverKeyFor(c))],
);

Map<String, String> urls(List<String> covers) => {for (final c in covers) coverKeyFor(c): c};

void main() {
  late FakeWidgetStore store;
  late FakeCoverLoader loader;
  late WidgetSnapshotPublisher publisher;

  setUp(() {
    store = FakeWidgetStore();
    loader = FakeCoverLoader();
    publisher = WidgetSnapshotPublisher(store: store, covers: loader);
  });

  test('a burst of changes is written once, after it settles', () {
    fakeAsync((async) {
      // Made inside the fake zone, so its queue runs on fake time.
      publisher = WidgetSnapshotPublisher(store: store, covers: loader);
      publisher
        ..schedule(snap(['a'], timer: 10), urls(['a']))
        ..schedule(snap(['a'], timer: 20), urls(['a']));
      async.elapse(const Duration(milliseconds: 400));
      publisher.schedule(snap(['a']), urls(['a']));
      async.elapse(const Duration(milliseconds: 400));
      expect(store.writes, 0, reason: 'still changing');
      async.elapse(const Duration(milliseconds: 200));
      async.flushMicrotasks();
      expect(store.writes, 1);
      expect(store.snapshot!['defaultTimerMin'], 30);
      expect(store.refreshes, 1);
    });
  });

  test('nothing changed: nothing written', () async {
    publisher.schedule(snap(['a']), urls(['a']));
    await publisher.flush();
    publisher.schedule(snap(['a']), urls(['a']));
    await publisher.flush();
    expect(store.writes, 1);
  });

  test('covers are saved before the snapshot and deleted when unused', () async {
    publisher.schedule(snap(['a', 'b']), urls(['a', 'b']));
    await publisher.flush();
    expect(store.log, [
      'save ${coverKeyFor('a')}',
      'save ${coverKeyFor('b')}',
      'art ${coverKeyFor('a')}',
      'art ${coverKeyFor('b')}',
      'snapshot',
    ]);

    store.log.clear();
    publisher.schedule(snap(['b', 'c']), urls(['b', 'c']));
    await publisher.flush();
    expect(store.log, [
      'save ${coverKeyFor('c')}',
      'art ${coverKeyFor('c')}',
      'remove ${coverKeyFor('a')}',
      'unart ${coverKeyFor('a')}',
      'snapshot',
    ]);
    expect(store.covers.keys.toSet(), {coverKeyFor('b'), coverKeyFor('c')});
    expect(loader.requested, ['a', 'b', 'c'], reason: 'a saved cover is never fetched again');
  });

  test("books in progress and each shelf's first cover get art; other covers do not", () async {
    final snapshot = WidgetSnapshot(
      defaultTimerMin: 30,
      reading: [WidgetBook(workId: 'a', title: 'a', coverKey: coverKeyFor('a'))],
      shelves: [
        WidgetShelf(
          id: 's',
          name: 'S',
          total: 1,
          books: [
            WidgetShelfBook(workId: 'b', title: 'b', coverKey: coverKeyFor('b')),
            WidgetShelfBook(workId: 'c', title: 'c', coverKey: coverKeyFor('c')),
          ],
        ),
      ],
    );
    publisher.schedule(snapshot, urls(['a', 'b', 'c']));
    await publisher.flush();
    expect(store.covers.keys.toSet(), {coverKeyFor('a'), coverKeyFor('b'), coverKeyFor('c')});
    expect(store.art.keys.toSet(), {coverKeyFor('a'), coverKeyFor('b')});
    expect(store.art[coverKeyFor('a')]!.colors, {'from': 'a'});
    expect(loader.requested, ['a', 'b', 'c'], reason: 'art reuses the cover just fetched');
  });

  test('art for a cover saved earlier fetches the cover once more', () async {
    store.covers[coverKeyFor('a')] = Uint8List(0);
    publisher.schedule(snap(['a']), urls(['a']));
    await publisher.flush();
    expect(loader.requested, ['a']);
    expect(store.art.keys, [coverKeyFor('a')]);
  });

  test("art that can't be made isn't retried until something changes", () async {
    loader.artFailing.add('a');
    publisher.schedule(snap(['a']), urls(['a']));
    await publisher.flush();
    expect(store.writes, 1, reason: 'the widget falls back to the base colours');
    expect(store.covers, contains(coverKeyFor('a')));
    publisher.schedule(snap(['a']), urls(['a']));
    await publisher.flush();
    expect(loader.artRequested, ['a']);
  });

  test("a cover that can't be fetched isn't retried until something changes", () async {
    loader.failing.add('a');
    publisher.schedule(snap(['a']), urls(['a']));
    await publisher.flush();
    expect(store.writes, 1, reason: 'the snapshot still goes out; the widget draws a monogram');
    publisher.schedule(snap(['a']), urls(['a']));
    await publisher.flush();
    expect(loader.requested, ['a']);

    loader.failing.clear();
    publisher.schedule(snap(['a'], timer: 45), urls(['a']));
    await publisher.flush();
    expect(loader.requested, ['a', 'a']);
    expect(store.covers, contains(coverKeyFor('a')));
  });

  test('clear deletes everything, drops what was pending, and only once', () {
    fakeAsync((async) {
      publisher = WidgetSnapshotPublisher(store: store, covers: loader);
      publisher.schedule(snap(['a']), urls(['a']));
      async.elapse(const Duration(seconds: 1));
      publisher.schedule(snap(['b']), urls(['b']));
      publisher
        ..clear()
        ..clear();
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      expect(store.snapshotJson, isNull);
      expect(store.covers, isEmpty);
      expect(store.clears, 1);
      expect(store.writes, 1, reason: 'the pending snapshot was dropped');

      // Signed in again: the same snapshot is written again.
      publisher.schedule(snap(['a']), urls(['a']));
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      expect(store.writes, 2);
    });
  });

  test('a failing store never reaches the app', () async {
    final broken = WidgetSnapshotPublisher(store: _BrokenStore(), covers: loader);
    broken.schedule(snap(['a']), urls(['a']));
    await expectLater(broken.flush(), completes);
    await expectLater(broken.clear(), completes);
  });
}

class _BrokenStore extends FakeWidgetStore {
  @override
  Future<void> writeSnapshot(String json) => Future.error(StateError('disk full'));

  @override
  Future<void> clear() => Future.error(StateError('disk full'));
}
