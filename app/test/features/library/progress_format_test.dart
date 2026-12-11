import 'package:chapter/features/library/domain/library_models.dart';
import 'package:chapter/features/library/presentation/progress_format.dart';
import 'package:chapter/features/progress/domain/progress_event.dart';
import 'package:chapter/features/progress/domain/reading_position.dart';
import 'package:chapter/l10n/generated/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

ProgressEvent _event(
  String id,
  String? editionId,
  double fraction, {
  ReadingPosition position = const ReadingPosition.percent(percent: 0),
  int minute = 0,
}) => ProgressEvent(
  id: id,
  workId: 'w1',
  readThroughId: 'r1',
  editionId: editionId,
  position: position,
  fraction: fraction,
  isApproximate: false,
  source: ProgressSource.manual,
  recordedAt: DateTime.utc(2026, 12, 10, 12, minute),
);

void main() {
  group('hours and minutes', () {
    test('format', () {
      expect(formatHoursMinutes(5 * 3600 + 15 * 60), '5h 15m');
      expect(formatHoursMinutes(5 * 3600 + 15 * 60, compact: true), '5h15m');
      expect(formatHoursMinutes(45 * 60), '45m');
      expect(formatHoursMinutes(3 * 3600), '3h');
      expect(formatHoursMinutes(0), '0m');
    });

    test('parse the ways people write it', () {
      const t = 5 * 3600 + 15 * 60;
      for (final s in ['5h 15m', '5h15m', '5h 15min', '5 hours 15 minutes', '5:15', '315']) {
        expect(parseHoursMinutes(s), t, reason: s);
      }
      expect(parseHoursMinutes('5h'), 5 * 3600);
      expect(parseHoursMinutes('15m'), 15 * 60);
      expect(parseHoursMinutes('5:15:30'), t + 30);
      for (final s in ['', 'abc', '5:75', 'h', '-5']) {
        expect(parseHoursMinutes(s), isNull, reason: s);
      }
    });
  });

  group('per-edition progress', () {
    test('each edition keeps its newest event; the furthest wins', () {
      final events = [
        _event('a', 'paper', 0.6, minute: 1),
        _event('b', 'kindle', 0.4, minute: 2),
        _event('c', 'paper', 0.5, minute: 3),
      ];
      final latest = ProgressEvent.latestPerEdition(events);
      expect([for (final e in latest) e.id], ['c', 'b']);
      expect(ProgressEvent.furthest(events)!.id, 'c', reason: 'paperback corrected to 50%');
      expect(ProgressEvent.furthest(const []), isNull);
    });

    test('a tie goes to the newest', () {
      final events = [_event('a', 'paper', 0.5, minute: 1), _event('b', 'kindle', 0.5, minute: 2)];
      expect(ProgressEvent.furthest(events)!.id, 'b');
    });

    test('rows show pages or listening time against each length', () {
      const editions = [
        UserEdition(editionId: 'paper', workId: 'w1', format: 'paperback', pageCount: 400),
        UserEdition(editionId: 'aud', workId: 'w1', format: 'audible', audioDurationSec: 37800),
      ];
      final rows = editionProgressData(AppLocalizationsEn(), [
        _event('a', 'aud', 0.5, position: const ReadingPosition.audio(seconds: 18900)),
        _event('b', 'paper', 0.5, position: const ReadingPosition.page(page: 200)),
      ], editions);
      expect(
        [for (final r in rows) (r.label, r.detail, r.percentLabel)],
        [('Audible', '5h15m/10h30m', '50%'), ('Paperback', '200/400', '50%')],
      );
    });

    test('two copies in one format are told apart by publisher', () {
      const editions = [
        UserEdition(editionId: 'p1', workId: 'w1', format: 'paperback', publisher: 'Orion'),
        UserEdition(editionId: 'p2', workId: 'w1', format: 'paperback', publisher: 'Penguin'),
      ];
      final rows = editionProgressData(AppLocalizationsEn(), [
        _event('a', 'p1', 0.2),
        _event('b', 'p2', 0.3),
      ], editions);
      expect([for (final r in rows) r.label], ['Paperback, Orion', 'Paperback, Penguin']);
    });

    test('copies with the same format and publisher are told apart by ISBN ending', () {
      const editions = [
        UserEdition(
          editionId: 'p1',
          workId: 'w1',
          format: 'paperback',
          publisher: 'Bloomsbury',
          isbn13: '9781408834567',
        ),
        UserEdition(
          editionId: 'p2',
          workId: 'w1',
          format: 'paperback',
          publisher: 'Bloomsbury',
          isbn13: '9781526608901',
        ),
        UserEdition(editionId: 'k', workId: 'w1', format: 'kindle', isbn13: '9781408800000'),
      ];
      final rows = editionProgressData(AppLocalizationsEn(), [
        _event('a', 'p1', 0.2),
        _event('b', 'p2', 0.3),
        _event('c', 'k', 0.1),
      ], editions);
      expect(
        [for (final r in rows) r.label],
        ['Paperback, Bloomsbury ·4567', 'Paperback, Bloomsbury ·8901', 'Kindle'],
      );
    });
  });
}
