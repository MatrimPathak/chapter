import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../goals/domain/goal.dart';
import '../../library/domain/library_models.dart';
import '../../library/domain/library_repository.dart';
import '../../library/presentation/library_providers.dart';
import '../../notes/domain/note.dart';
import '../../progress/domain/progress_event.dart';
import '../../reading/domain/reading_session.dart';
import '../domain/stats_engine.dart';

/// Removed books included: their reads still count (W32).
final statsEntriesProvider = StreamProvider<List<LibraryEntry>>(
  (ref) => shownList(ref, (r) => r.watchEntriesIncludingRemoved()),
);

/// [list] without the books Chapter's catalogue doesn't have: they count
/// nowhere until it has them (TD-77).
Stream<List<T>> _shown<T>(
  Ref ref,
  Stream<List<T>> Function(LibraryRepository) list,
  String Function(T) workIdOf,
) => shownEntries(
  ref,
  const [],
  list,
  (saved, shelf) => shelf.missing.isEmpty
      ? saved
      : [
          for (final x in saved)
            if (!shelf.hides(workIdOf(x))) x,
        ],
);

final allReadThroughsProvider = StreamProvider<List<ReadThrough>>(
  (ref) => _shown(ref, (r) => r.watchAllReadThroughs(), (t) => t.workId),
);

final allEditionsProvider = StreamProvider<List<UserEdition>>(
  (ref) => _shown(ref, (r) => r.watchAllEditions(), (e) => e.workId),
);

final allProgressProvider = StreamProvider<List<ProgressEvent>>(
  (ref) => _shown(ref, (r) => r.watchAllProgress(), (e) => e.workId),
);

final allSessionsProvider = StreamProvider<List<ReadingSession>>(
  (ref) => _shown(ref, (r) => r.watchSessions(limit: 1 << 30), (x) => x.workId),
);

final deletedSessionIdsProvider = StreamProvider<Set<String>>(
  (ref) => userScoped(ref, const {}, (r) => r.watchDeletedSessionIds()),
);

/// Goals, newest period first. Watches only the uid and reads the repository
/// (see `userScoped`).
final goalsProvider = StreamProvider<List<Goal>>((ref) {
  if (ref.watch(currentUserIdProvider) == null) return Stream.value(const []);
  return ref.read(goalRepositoryProvider).watchGoals();
});

final bookNotesProvider = StreamProvider.family<List<Note>, String>((ref, workId) {
  if (ref.watch(currentUserIdProvider) == null) return Stream.value(const []);
  return ref.read(notesRepositoryProvider).watchNotes(workId);
});

/// Every note, newest first.
final allNotesProvider = StreamProvider<List<Note>>((ref) {
  if (ref.watch(currentUserIdProvider) == null) return Stream.value(const []);
  return ref.read(notesRepositoryProvider).watchAllNotes();
});

/// Statistics over the whole local history, or `null` while it loads. Built in
/// the widget rather than a derived provider (TD-27), and reused until any of
/// the underlying lists actually changes.
StatsEngine? watchStats(WidgetRef ref) => _stats(
  entries: ref.watch(statsEntriesProvider).value,
  throughs: ref.watch(allReadThroughsProvider).value,
  sessions: ref.watch(allSessionsProvider).value,
  events: ref.watch(allProgressProvider).value,
  editions: ref.watch(allEditionsProvider).value,
  deleted: ref.watch(deletedSessionIdsProvider).value,
);

/// [watchStats] from a provider (the home screen widgets' snapshot).
StatsEngine? watchStatsIn(Ref ref) => _stats(
  entries: ref.watch(statsEntriesProvider).value,
  throughs: ref.watch(allReadThroughsProvider).value,
  sessions: ref.watch(allSessionsProvider).value,
  events: ref.watch(allProgressProvider).value,
  editions: ref.watch(allEditionsProvider).value,
  deleted: ref.watch(deletedSessionIdsProvider).value,
);

StatsEngine? _stats({
  required List<LibraryEntry>? entries,
  required List<ReadThrough>? throughs,
  required List<ReadingSession>? sessions,
  required List<ProgressEvent>? events,
  required List<UserEdition>? editions,
  required Set<String>? deleted,
}) {
  if (entries == null ||
      throughs == null ||
      sessions == null ||
      events == null ||
      editions == null ||
      deleted == null) {
    return null;
  }
  final last = _last;
  if (last != null &&
      identical(last.input.entries, entries) &&
      identical(last.input.readThroughs, throughs) &&
      identical(last.input.sessions, sessions) &&
      identical(last.input.events, events) &&
      identical(last.input.editions, editions) &&
      identical(last.input.deletedSessionIds, deleted)) {
    return last;
  }
  return _last = StatsEngine(
    StatsInput(
      entries: entries,
      readThroughs: throughs,
      sessions: sessions,
      events: events,
      editions: editions,
      deletedSessionIds: deleted,
    ),
  );
}

StatsEngine? _last;
