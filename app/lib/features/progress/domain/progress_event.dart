import 'package:meta/meta.dart';

import 'progress_mapper.dart';
import 'reading_position.dart';

enum ProgressSource { manual, session, import }

/// One immutable entry in the progress log (D4).
@immutable
class ProgressEvent {
  const ProgressEvent({
    required this.id,
    required this.workId,
    required this.readThroughId,
    required this.position,
    required this.fraction,
    required this.isApproximate,
    required this.source,
    required this.recordedAt,
    this.editionId,
    this.sessionId,
  });

  final String id;
  final String workId;
  final String readThroughId;
  final String? editionId;
  final ReadingPosition position;
  final double fraction;
  final bool isApproximate;
  final ProgressSource source;
  final String? sessionId;
  final DateTime recordedAt;

  /// This event with its fraction worked out again from its edition's current
  /// [metrics], so a page or a listening time stays right after the length is
  /// corrected (235 of 428 pages was 55%; of 404 it's 58%).
  ProgressEvent atLength(EditionMetrics? metrics) {
    if (metrics == null || (position is! PagePosition && position is! AudioPosition)) return this;
    final mapped = ProgressMapper.toFraction(position, metrics);
    if (mapped == null || mapped.fraction == fraction) return this;
    return ProgressEvent(
      id: id,
      workId: workId,
      readThroughId: readThroughId,
      editionId: editionId,
      position: position,
      fraction: mapped.fraction,
      isApproximate: isApproximate,
      source: source,
      sessionId: sessionId,
      recordedAt: recordedAt,
    );
  }

  /// Total order used to pick the "current" event: newest recording time,
  /// ties broken by id (UUIDv7 is time-ordered), so every device agrees.
  static int compare(ProgressEvent a, ProgressEvent b) {
    final byTime = a.recordedAt.compareTo(b.recordedAt);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  }

  /// The current progress of a log: the newest event, or `null`.
  static ProgressEvent? latest(Iterable<ProgressEvent> events) {
    ProgressEvent? best;
    for (final e in events) {
      if (best == null || compare(e, best) > 0) best = e;
    }
    return best;
  }

  /// Each edition's current event in one read-through's log, newest first.
  /// Editions are independent: a newer event in one edition never replaces
  /// another edition's position (TD-75).
  static List<ProgressEvent> latestPerEdition(Iterable<ProgressEvent> events) {
    final byEdition = <String?, ProgressEvent>{};
    for (final e in events) {
      final current = byEdition[e.editionId];
      if (current == null || compare(e, current) > 0) byEdition[e.editionId] = e;
    }
    return byEdition.values.toList()..sort((a, b) => compare(b, a));
  }

  /// A read-through's progress: the furthest of its editions' current
  /// positions, ties going to the newest. `null` for an empty log.
  static ProgressEvent? furthest(Iterable<ProgressEvent> events) {
    ProgressEvent? best;
    for (final e in latestPerEdition(events)) {
      if (best == null ||
          e.fraction > best.fraction ||
          (e.fraction == best.fraction && compare(e, best) > 0)) {
        best = e;
      }
    }
    return best;
  }
}
