import 'package:chapter/features/admin/domain/chapter_catalogue.dart';
import 'package:chapter/features/admin/domain/chapter_forms.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> fieldsOf(FormOutcome o) => switch (o) {
  FormFields(:final fields) => fields,
  FormProblem(:final error, :final field) => fail('Problem $error on $field'),
};

const elle = PickedRecord(id: 'a1', name: 'Elle Kennedy');
const offCampus = PickedRecord(id: 's1', name: 'Off-Campus');

void main() {
  group('a new book', () {
    test('sends every filled field, authors and series by id, like the website', () {
      final draft = BookDraft(
        title: ' The Deal ',
        firstPublishedDate: '2015',
        description: 'A deal.\n\nWith the bad boy.',
        authors: const [elle],
        genres: withPending(const ['Romance'], 'New adult; Sports'),
        tropes: const ['Fake dating'],
        series: const [
          SeriesRowDraft(series: offCampus, position: '1'),
          SeriesRowDraft(
            series: PickedRecord(id: 's2', name: 'Extras'),
            role: SeriesRole.extra,
          ),
          SeriesRowDraft(), // empty row: left out
        ],
      );
      expect(fieldsOf(buildBookFields(draft)), {
        'title': 'The Deal',
        'firstPublishedDate': '2015',
        'description': 'A deal.\n\nWith the bad boy.',
        'authors': [
          {'name': 'Elle Kennedy', 'id': 'a1'},
        ],
        'genres': ['Romance', 'New adult', 'Sports'],
        'tropes': ['Fake dating'],
        'series': [
          {'name': 'Off-Campus', 'seriesId': 's1', 'position': 1.0},
          {'name': 'Extras', 'seriesId': 's2', 'position': null, 'isPrimary': false},
        ],
      });
    });

    test('needs a title, a real date and https links', () {
      expect(buildBookFields(const BookDraft()), isA<FormProblem>());
      final date = buildBookFields(const BookDraft(title: 'T', firstPublishedDate: '15/3/2015'));
      expect((date as FormProblem).error, FormError.date);
      final cover = buildBookFields(const BookDraft(title: 'T', coverUrl: 'http://x'));
      expect((cover as FormProblem).field, 'coverUrl');
    });

    test('dates must exist in the calendar, for books, editions and authors', () {
      for (final ok in ['2020', '2020-12', '2020-02-29', '2000-02-29', '2021-12-31']) {
        expect(isValidPublishedDate(ok), isTrue, reason: ok);
      }
      for (final bad in [
        '2020-00',
        '2020-13',
        '2020-02-30',
        '2021-02-29',
        '1900-02-29',
        '2020-04-31',
        '2020-01-00',
      ]) {
        expect(isValidPublishedDate(bad), isFalse, reason: bad);
      }
      for (final outcome in [
        buildBookFields(const BookDraft(title: 'T', firstPublishedDate: '2020-13')),
        buildEditionFields(const EditionDraft(publishedDate: '2020-02-30')),
        buildAuthorFields(const AuthorDraft(name: 'A', birthDate: '2021-02-29')),
      ]) {
        expect((outcome as FormProblem).error, FormError.date);
      }
    });

    test('a series number needs a series, and must be a number', () {
      final noSeries = buildBookFields(
        const BookDraft(
          title: 'T',
          series: [SeriesRowDraft(position: '2')],
        ),
      );
      expect(noSeries, isA<FormProblem>());
      expect((noSeries as FormProblem).error, FormError.seriesNotChosen);
      expect(noSeries.field, 'series.0');
      final bad = buildBookFields(
        const BookDraft(
          title: 'T',
          series: [SeriesRowDraft(series: offCampus, position: 'two')],
        ),
      );
      expect((bad as FormProblem).error, FormError.seriesNumber);
    });
  });

  group('a new book\'s editions', () {
    const book = BookDraft(
      title: 'The Deal',
      subtitle: 'Off-Campus 1',
      coverUrl: 'https://c/deal.jpg',
      firstPublishedDate: '2015',
      description: 'A deal.',
    );

    test('Edition 1 is always sent; what equals the book is left to the book', () {
      final out = fieldsOf(buildDraftEditions(const [EditionDraft()], book));
      expect(out['editions'], [
        {'publishedDate': '2015', 'format': 'paperback'},
      ]);
    });

    test('blank later editions are skipped; others take Edition 1\'s details', () {
      final out = fieldsOf(
        buildDraftEditions(const [
          EditionDraft(isbn: '9780306406157', publisher: 'Piatkus', pageCount: '374'),
          EditionDraft(),
          EditionDraft(
            format: 'audiobook',
            title: 'The Deal (Unabridged)',
            audioLength: '8 h 5 min',
            narrators: 'Sophie Eastlake, Jason Clarke',
          ),
        ], book),
      );
      expect(out['editions'], [
        {
          'isbn': '9780306406157',
          'publisher': 'Piatkus',
          'publishedDate': '2015',
          'pageCount': 374,
          'format': 'paperback',
        },
        {
          'title': 'The Deal (Unabridged)',
          'format': 'audiobook',
          'publisher': 'Piatkus',
          'publishedDate': '2015',
          'audioDurationSec': 8 * 3600 + 5 * 60,
          'contributors': [
            {'name': 'Sophie Eastlake', 'role': 'narrator'},
            {'name': 'Jason Clarke', 'role': 'narrator'},
          ],
        },
      ]);
    });

    test('Audible and Kindle send an ASIN; changing format clears what it lacks', () {
      for (final (format, sent) in [('audible', true), ('kindle', true), ('paperback', false)]) {
        final out = fieldsOf(
          buildEditionFields(EditionDraft(format: format, asin: 'B002V1A0WE', isbn: '1')),
        );
        expect(out['asin'], sent ? 'B002V1A0WE' : null, reason: format);
        expect(out['isbn'], sent ? null : '1', reason: format);
      }
      const before = EditionDraft(format: 'kindle', asin: 'B002V1A0WE', pageCount: '300');
      expect(fieldsOf(buildEditionFields(before.copyWith(format: 'audiobook'), before: before)), {
        'format': 'audiobook',
        'asin': null,
        'pageCount': null,
      });
    });

    test('a length is read however it is written; unclear ones are refused', () {
      for (final (text, secs) in [
        ('', null),
        ('10 h 5 min', 36300),
        ('10h5m', 36300),
        ('10 hrs and 5 mins', 36300),
        ('10:05', 36300),
        ('10:05:30', 36330),
        ('45 min', 2700),
        ('10', -1),
        ('1.5 h', -1),
        ('10:75', -1),
        ('0 min', -1),
      ]) {
        expect(parseAudioLength(text), secs, reason: text);
      }
    });

    test('narrators and length only count for audio formats', () {
      final out = fieldsOf(
        buildDraftEditions(const [
          EditionDraft(format: 'hardcover', audioLength: '3 h', narrators: 'Someone'),
        ], book),
      );
      final e = (out['editions']! as List).single as Map;
      expect(e.containsKey('audioDurationSec'), isFalse);
      expect(e.containsKey('contributors'), isFalse);
    });

    test('translators count only for an edition in another language than Edition 1', () {
      List<Object?> peopleOf(List<EditionDraft> drafts) => [
        for (final e in fieldsOf(buildDraftEditions(drafts, book))['editions']! as List)
          (e as Map)['contributors'],
      ];
      expect(
        peopleOf(const [
          EditionDraft(language: 'en', translators: 'Not me'),
          EditionDraft(isbn: '1', translators: 'Same language'), // takes Edition 1's 'en'
          EditionDraft(isbn: '2', language: 'fr', title: 'Le Deal', translators: 'Marie'),
        ]),
        [
          null,
          null,
          [
            {'name': 'Marie', 'role': 'translator'},
          ],
        ],
      );
      expect(isTranslation('fr', 'en'), isTrue);
      expect(isTranslation('EN', 'en'), isFalse);
      expect(isTranslation('fr', null), isFalse);
    });

    test('a hidden translators field leaves a saved edition\'s translators alone', () {
      const before = EditionDraft(language: 'fr', translators: 'Marie');
      final now = before.copyWith(language: 'en', translators: '');
      expect(fieldsOf(buildEditionFields(now, before: before, translated: false)), {
        'language': 'en',
      });
    });

    test('later editions take Edition 1\'s illustrators, but not an audiobook', () {
      List<Object?> people(Object? e) => (e! as Map)['contributors'] as List? ?? const [];
      final out =
          fieldsOf(
                buildDraftEditions(const [
                  EditionDraft(illustrators: 'Jim Kay'),
                  EditionDraft(format: 'hardcover', isbn: '9780306406157'),
                  EditionDraft(format: 'audiobook', audioLength: '8 h'),
                  EditionDraft(format: 'ebook', illustrators: 'Someone Else'),
                  EditionDraft(language: 'fr', title: 'Le Deal'),
                ], book),
              )['editions']!
              as List;
      const jim = {'name': 'Jim Kay', 'role': 'illustrator'};
      expect(people(out[0]), [jim]);
      expect(people(out[1]), [jim]);
      expect(people(out[2]), isEmpty);
      // Typed ones win.
      expect(people(out[3]), [
        {'name': 'Someone Else', 'role': 'illustrator'},
      ]);
      // The illustrations are the same in a translation.
      expect(people(out[4]), [jim]);
    });

    test('a new edition starts from the main edition\'s format, for its cover\'s shape', () {
      final saved = ChapterBook.fromJson({
        'id': 'b1',
        'title': 'The Deal',
        'editions': [
          {'id': 'e1', 'format': 'audible', 'coverUrl': 'https://c/audible.jpg'},
        ],
        'defaultEditionId': 'e1',
      });
      final base = mainEditionBase(saved);
      expect((base.format, base.coverUrl), ('audible', 'https://c/audible.jpg'));
      // It isn't passed on: a new edition is a paperback unless picked.
      expect(
        fieldsOf(buildSavedEditionFields(saved, const EditionDraft(isbn: '1')))['format'],
        'paperback',
      );
    });

    test('a new edition of a saved book takes the main edition\'s illustrators', () {
      final saved = ChapterBook.fromJson({
        'id': 'b1',
        'title': 'The Deal',
        'language': 'en',
        'editions': [
          {
            'id': 'e1',
            'format': 'hardcover',
            'language': 'en',
            'contributors': [
              {'name': 'Jim Kay', 'role': 'illustrator'},
            ],
          },
        ],
        'defaultEditionId': 'e1',
      });
      final out = fieldsOf(buildSavedEditionFields(saved, const EditionDraft(isbn: '1')));
      expect(out['contributors'], [
        {'name': 'Jim Kay', 'role': 'illustrator'},
      ]);
      // Editing an existing edition doesn't add them.
      const before = EditionDraft(isbn: '1');
      expect(
        fieldsOf(
          buildSavedEditionFields(saved, before, before: before),
        ).containsKey('contributors'),
        isFalse,
      );
    });

    test('a new edition of a saved book uses the main edition\'s details', () {
      final saved = ChapterBook.fromJson({
        'id': 'b1',
        'title': 'The Deal',
        'language': 'en',
        'coverUrl': 'https://c/deal.jpg',
        'editions': [
          {
            'id': 'e1',
            'format': 'paperback',
            'publisher': 'Piatkus',
            'pageCount': 374,
            'language': 'en',
          },
        ],
        'defaultEditionId': 'e1',
      });
      expect(
        fieldsOf(
          buildSavedEditionFields(
            saved,
            const EditionDraft(format: 'ebook', isbn: '1', translators: 'Same language'),
          ),
        ),
        {
          'isbn': '1',
          'publisher': 'Piatkus',
          'pageCount': 374,
          'language': 'en',
          'format': 'ebook',
        },
      );
      final french = fieldsOf(
        buildSavedEditionFields(
          saved,
          const EditionDraft(language: 'fr', title: 'Le Deal', translators: 'Marie'),
        ),
      );
      // Nothing of the English edition's.
      expect(french, {
        'title': 'Le Deal',
        'language': 'fr',
        'format': 'paperback',
        'contributors': [
          {'name': 'Marie', 'role': 'translator'},
        ],
      });
    });

    test('an edition in another language than the book has its own details', () {
      const swedish = BookDraft(
        title: 'Flickan',
        subtitle: 'Roman',
        language: 'sv',
        firstPublishedDate: '2005',
        description: 'En flicka.',
      );
      List<Object?> editionsOf(List<EditionDraft> drafts) =>
          fieldsOf(buildDraftEditions(drafts, swedish))['editions']! as List;
      expect(fieldsOf(buildBookFields(swedish))['language'], 'sv');
      // Edition 1 is the original; the English one takes nothing from it.
      expect(
        editionsOf(const [
          EditionDraft(publisher: 'Norstedts'),
          EditionDraft(language: 'en', title: 'The Girl'),
        ]),
        [
          {
            'format': 'paperback',
            'publisher': 'Norstedts',
            'publishedDate': '2005',
            'language': 'sv',
          },
          {'format': 'paperback', 'title': 'The Girl', 'language': 'en'},
        ],
      );
      // Only the English one: a second English one follows it, and a Swedish
      // one takes the book's.
      expect(
        editionsOf(const [
          EditionDraft(language: 'en', title: 'The Girl', publisher: 'Quercus'),
          EditionDraft(format: 'ebook'),
          EditionDraft(format: 'ebook', language: 'sv'),
        ]),
        [
          {'format': 'paperback', 'title': 'The Girl', 'publisher': 'Quercus', 'language': 'en'},
          {'format': 'ebook', 'title': 'The Girl', 'publisher': 'Quercus', 'language': 'en'},
          {'format': 'ebook', 'publishedDate': '2005', 'language': 'sv'},
        ],
      );
      final untitled = buildDraftEditions(const [EditionDraft(language: 'en')], swedish);
      expect((untitled as FormProblem).error, FormError.translatedTitle);
      expect(untitled.field, 'edition0.title');
    });

    test('a problem names the edition and field', () {
      final out = buildDraftEditions(const [EditionDraft(), EditionDraft(pageCount: 'many')], book);
      expect(out, isA<FormProblem>());
      expect((out as FormProblem).field, 'edition1.pageCount');
      expect(out.error, FormError.wholeNumber);
    });
  });

  group('editing', () {
    final saved = ChapterBook.fromJson({
      'id': 'b1',
      'title': 'The Deal',
      'subtitle': 'Old',
      'authors': [
        {'id': 'a1', 'name': 'Elle Kennedy'},
      ],
      'genres': ['Romance'],
      'series': [
        {'seriesId': 's1', 'name': 'Off-Campus', 'position': 1, 'isPrimary': true},
      ],
      'editions': [
        {'id': 'e1', 'format': 'paperback'},
        {'id': 'e2', 'format': 'ebook'},
      ],
      'defaultEditionId': 'e1',
    });

    test('nothing changed sends nothing', () {
      final before = BookDraft.of(saved);
      expect(fieldsOf(buildBookFields(before, before: before)), isEmpty);
    });

    test('sends only what changed; emptied fields are cleared', () {
      final before = BookDraft.of(saved);
      final now = BookDraft(
        title: 'The Deal',
        authors: const [
          elle,
          PickedRecord(id: 'a2', name: 'Co Author'),
        ],
        genres: const ['Romance'],
        series: [before.series.single.copyWith(position: '1.5')],
        defaultEditionId: 'e2',
      );
      expect(fieldsOf(buildBookFields(now, before: before)), {
        'subtitle': null,
        'authors': [
          {'name': 'Elle Kennedy', 'id': 'a1'},
          {'name': 'Co Author', 'id': 'a2'},
        ],
        'series': [
          {'name': 'Off-Campus', 'seriesId': 's1', 'position': 1.5, 'isPrimary': true},
        ],
        'defaultEditionId': 'e2',
      });
    });

    test('an edition sends its changes; emptied length and people are cleared', () {
      final before = EditionDraft.of(
        ChapterEdition.fromJson({
          'id': 'e1',
          'format': 'audiobook',
          'isbn13': '9780306406157',
          'audioDurationSec': 3600,
          'contributors': [
            {'name': 'N', 'role': 'narrator'},
          ],
        }),
      );
      expect(before.audioLength, '1 h');
      expect(before.narrators, 'N');
      final now = before.copyWith(audioLength: '', narrators: '', isbn: '');
      expect(fieldsOf(buildEditionFields(now, before: before)), {
        'isbn': null,
        'audioDurationSec': null,
        'contributors': <Object?>[],
      });
    });
  });

  test('authors: a name is needed; editing sends changes', () {
    expect(buildAuthorFields(const AuthorDraft()), isA<FormProblem>());
    expect(
      fieldsOf(
        buildAuthorFields(
          const AuthorDraft(name: 'Elle Kennedy', photoUrl: 'https://p/e.jpg', birthDate: '1980'),
        ),
      ),
      {'name': 'Elle Kennedy', 'photoUrl': 'https://p/e.jpg', 'birthDate': '1980'},
    );
    const before = AuthorDraft(name: 'Elle Kennedy', bio: 'Writes romance.');
    expect(fieldsOf(buildAuthorFields(const AuthorDraft(name: 'Elle Kennedy'), before: before)), {
      'bio': null,
    });
    final bad = buildAuthorFields(const AuthorDraft(name: 'E', photoUrl: 'ftp://x'));
    expect((bad as FormProblem).error, FormError.link);
  });

  test('series: complete yes/no/unknown and planned count', () {
    expect(
      fieldsOf(
        buildSeriesFields(
          const SeriesDraft(name: 'Off-Campus', isCompleted: true, plannedCount: '5'),
        ),
      ),
      {'name': 'Off-Campus', 'plannedCount': 5, 'isCompleted': true},
    );
    expect(fieldsOf(buildSeriesFields(const SeriesDraft(name: 'X'))), {'name': 'X'});
    const before = SeriesDraft(name: 'X', isCompleted: false);
    expect(fieldsOf(buildSeriesFields(const SeriesDraft(name: 'X'), before: before)), {
      'isCompleted': null,
    });
    final bad = buildSeriesFields(const SeriesDraft(name: 'X', plannedCount: '0'));
    expect((bad as FormProblem).error, FormError.wholeNumber);
  });

  test('durations read like the website', () {
    expect(formatDuration(8 * 3600 + 5 * 60), '8 h 5 min');
    expect(formatDuration(45 * 60), '45 min');
    expect(formatDuration(null), '');
  });
}
