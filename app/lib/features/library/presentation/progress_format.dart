import '../../../core/design_system/components/book_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../progress/domain/progress_event.dart';
import '../../progress/domain/progress_mapper.dart';
import '../../progress/domain/reading_position.dart';
import '../domain/library_models.dart';

String statusLabel(AppLocalizations l10n, ReadingStatus s) => switch (s) {
  ReadingStatus.none => l10n.statusNone,
  ReadingStatus.wantToRead => l10n.statusWantToRead,
  ReadingStatus.reading => l10n.statusReading,
  ReadingStatus.read => l10n.statusRead,
  ReadingStatus.dnf => l10n.statusDnf,
};

/// `3:12:05` / `45:10`.
String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

/// `5h 15m`, `45m` or `3h`; [compact] drops the space: `5h15m`.
String formatHoursMinutes(int seconds, {bool compact = false}) {
  final minutes = (seconds / 60).round();
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '${m}m';
  if (m == 0) return '${h}h';
  return compact ? '${h}h${m}m' : '${h}h ${m}m';
}

/// Parses a time in hours and minutes, in seconds: `5h 15m`, `5h15min`,
/// `5h`, `15m`, `5:15` (h:mm), `5:15:30` or plain minutes. `null` when
/// invalid.
int? parseHoursMinutes(String input) {
  final raw = input.trim().toLowerCase();
  if (raw.isEmpty) return null;
  if (raw.contains(':')) {
    final parts = raw.split(':').map((p) => int.tryParse(p.trim())).toList();
    if (parts.length > 3 || parts.any((n) => n == null || n < 0)) return null;
    final v = parts.cast<int>();
    if (v.length > 1 && v[1] > 59) return null;
    return v[0] * 3600 + (v.length > 1 ? v[1] * 60 : 0) + (v.length > 2 ? v[2] : 0);
  }
  final match = RegExp(
    r'^(?:(\d+)\s*h(?:ours?|rs?)?)?\s*(?:(\d+)\s*m(?:in(?:utes?|s)?)?)?$',
  ).firstMatch(raw);
  if (match != null && (match.group(1) != null || match.group(2) != null)) {
    final h = int.parse(match.group(1) ?? '0');
    final m = int.parse(match.group(2) ?? '0');
    return h * 3600 + m * 60;
  }
  final minutes = int.tryParse(raw);
  return minutes == null || minutes < 0 ? null : minutes * 60;
}

/// A format's display name, e.g. "Paperback".
String editionFormatName(String format) => switch (format) {
  'paperback' => 'Paperback',
  'hardcover' => 'Hardcover',
  'massMarket' => 'Mass market paperback',
  'ebook' => 'Ebook',
  'kindle' => 'Kindle',
  'epub' => 'EPUB',
  'audiobook' => 'Audiobook',
  'audible' => 'Audible',
  _ => 'Edition',
};

/// The rows of Continue reading's edition list: one per edition in
/// [progress] (newest first), each in its own pages or listening time.
List<EditionProgressData> editionProgressData(
  AppLocalizations l10n,
  List<ProgressEvent> progress,
  List<UserEdition> editions,
) {
  UserEdition? editionOf(ProgressEvent p) =>
      editions.where((e) => e.editionId == p.editionId).firstOrNull;
  final names = [for (final p in progress) editionFormatName(editionOf(p)?.format ?? 'other')];
  final withPublisher = [
    for (final (i, p) in progress.indexed) _withPublisher(names, i, editionOf(p)),
  ];
  return [
    for (final (i, p) in progress.indexed)
      EditionProgressData(
        label: _withIsbnEnding(withPublisher, i, editionOf(p)),
        detail: _positionOfTotal(p, editionOf(p)?.metrics),
        fraction: p.fraction,
        percentLabel: l10n.progressPercentLabel((p.fraction * 100).round()),
      ),
  ];
}

/// Two copies in one format are told apart by publisher.
String _withPublisher(List<String> names, int i, UserEdition? edition) {
  final name = names[i];
  final publisher = edition?.publisher;
  final twice = names.where((n) => n == name).length > 1;
  return twice && publisher != null && publisher.isNotEmpty ? '$name, $publisher' : name;
}

/// Copies still alike (same format and publisher) are told apart by the last
/// four digits of their ISBN: "Paperback, Bloomsbury ·4567".
String _withIsbnEnding(List<String> labels, int i, UserEdition? edition) {
  final label = labels[i];
  final isbn = edition?.isbn13;
  final twice = labels.where((l) => l == label).length > 1;
  if (!twice || isbn == null || isbn.length < 4) return label;
  return '$label ·${isbn.substring(isbn.length - 4)}';
}

/// "200/400" or "5h15m/10h30m", or `null` when the edition's length or the
/// position isn't known in its units.
String? _positionOfTotal(ProgressEvent p, EditionMetrics? m) {
  if (m == null) return null;
  final pages = m.pageCount;
  final duration = m.audioDurationSec;
  if (m.isAudio && duration != null && duration > 0) {
    final listened = switch (p.position) {
      AudioPosition(:final seconds) => seconds,
      FinishedPosition() => duration,
      _ => (p.fraction * duration).round(),
    };
    return '${formatHoursMinutes(listened, compact: true)}/'
        '${formatHoursMinutes(duration, compact: true)}';
  }
  if (pages != null && pages > 0) {
    final page = switch (p.position) {
      PagePosition(:final page) => page,
      FinishedPosition() => pages,
      _ => (p.fraction * pages).round(),
    };
    return '$page/$pages';
  }
  return null;
}

/// Parses `h:mm:ss`, `mm:ss` or plain minutes. `null` when invalid.
int? parseDuration(String input) {
  final parts = input.trim().split(':');
  if (parts.isEmpty || parts.length > 3) return null;
  final nums = parts.map(int.tryParse).toList();
  if (nums.any((n) => n == null || n < 0)) return null;
  final v = nums.cast<int>();
  return switch (v.length) {
    1 => v[0] * 60,
    2 => v[0] * 60 + v[1],
    _ => v[0] * 3600 + v[1] * 60 + v[2],
  };
}

/// Position of [progress] expressed in [edition] (the one being read now),
/// converting across editions when it was logged elsewhere.
MappedPosition? currentPosition(
  ProgressEvent? progress,
  UserEdition? edition,
  List<UserEdition> all,
  LibraryEntry entry,
) {
  if (progress == null) return null;
  final target =
      edition?.metrics ?? EditionMetrics(format: 'other', pageCount: entry.book.pageCount);
  if (progress.editionId == edition?.editionId && !progress.isApproximate) {
    return MappedPosition(progress.position, isApproximate: false);
  }
  final source = all.where((e) => e.editionId == progress.editionId).firstOrNull?.metrics;
  return ProgressMapper.fromFraction(
    progress.fraction,
    target,
    source: source,
    sourcePosition: progress.position,
  );
}

/// "p. 187 of 400 · 47%", "3:12:00 of 11:20:00 · 28%" or "47%".
String progressLabel(
  AppLocalizations l10n,
  double fraction,
  MappedPosition? position,
  EditionMetrics metrics,
) {
  final percent = l10n.progressPercentLabel((fraction * 100).round());
  final pos = position?.position;
  final total = metrics.pageCount;
  final duration = metrics.audioDurationSec;
  final detail = switch (pos) {
    PagePosition(:final page) when total != null => l10n.progressPageOf(page, total),
    AudioPosition(:final seconds) when duration != null =>
      '${formatDuration(seconds)} / ${formatDuration(duration)}',
    _ => null,
  };
  return detail == null ? percent : '$detail · $percent';
}
