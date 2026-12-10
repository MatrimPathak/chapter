import 'package:meta/meta.dart';

import '../../catalog/domain/catalog_models.dart' show isAudioFormat, usesAsin;
import '../../library/domain/series_number.dart';
import 'chapter_catalogue.dart';

/// The app's forms for Chapter's own catalogue, as plain data, with the
/// same rules as the admin website (admin-web/src/chapterForms.ts): adding
/// sends every filled field; editing sends only what changed, with emptied
/// fields as `null` (lists as `[]`).

/// Why a form can't be saved.
enum FormError {
  required,
  translatedTitle,
  wholeNumber,
  date,
  link,
  seriesNumber,
  seriesNotChosen,
  audioLength,
  partNumber,
}

@immutable
sealed class FormOutcome {
  const FormOutcome();
}

/// The callable's `fields`.
final class FormFields extends FormOutcome {
  const FormFields(this.fields);
  final Map<String, Object?> fields;
}

/// [field] names the draft field to point at (for an edition on the add
/// page, prefixed `edition<N>.`).
final class FormProblem extends FormOutcome {
  const FormProblem(this.error, this.field);
  final FormError error;
  final String field;
}

final _date = RegExp(r'^(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?$');

/// YYYY, YYYY-MM or YYYY-MM-DD, and a real calendar date, like the website's
/// `isValidPublishedDate` (29 February only in leap years).
bool isValidPublishedDate(String text) {
  final m = _date.firstMatch(text);
  if (m == null) return false;
  if (m[2] == null) return true;
  final month = int.parse(m[2]!);
  if (month < 1 || month > 12) return false;
  if (m[3] == null) return true;
  final day = int.parse(m[3]!);
  // Day 0 of the next month is the last day of this one.
  return day >= 1 && day <= DateTime.utc(int.parse(m[1]!), month + 1, 0).day;
}

String _t(String v) => v.trim();

/// "a, b , c" → [a, b, c].
List<String> splitList(String text) => [
  for (final p in text.split(','))
    if (p.trim().isNotEmpty) p.trim(),
];

/// [values] with the pills in [typed] (separated by ";") added, skipping
/// ones already there (case ignored).
List<String> withPending(List<String> values, String typed) {
  final next = [...values];
  for (final p in typed.split(';')) {
    final v = p.trim();
    if (v.isNotEmpty && !next.any((x) => x.toLowerCase() == v.toLowerCase())) next.add(v);
  }
  return next;
}

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// One text-like field's spec.
enum _Kind { text, int, date, url }

/// Adds [key] to [out] when it should be sent; returns the problem, if any.
FormProblem? _put(
  Map<String, Object?> out,
  String key,
  String now,
  String? before, {
  _Kind kind = _Kind.text,
  bool required = false,
}) {
  final v = _t(now);
  if (required && v.isEmpty) return FormProblem(FormError.required, key);
  Object? value;
  switch (kind) {
    case _Kind.int:
      if (v.isNotEmpty && (int.tryParse(v) == null || int.parse(v) < 1)) {
        return FormProblem(FormError.wholeNumber, key);
      }
      value = v.isEmpty ? null : int.parse(v);
    case _Kind.date:
      if (v.isNotEmpty && !isValidPublishedDate(v)) return FormProblem(FormError.date, key);
      value = v.isEmpty ? null : v;
    case _Kind.url:
      if (v.isNotEmpty && !v.startsWith('https://')) return FormProblem(FormError.link, key);
      value = v.isEmpty ? null : v;
    case _Kind.text:
      value = v.isEmpty ? null : v;
  }
  if (before == null) {
    if (value != null) out[key] = value;
  } else if (v != _t(before)) {
    out[key] = value;
  }
  return null;
}

/// Adds the list [key] when, adding ([before] null), it isn't empty, or
/// when it changed.
void _putList<T>(Map<String, Object?> out, String key, List<T> now, List<T>? before, Object? json) {
  if (before == null ? now.isNotEmpty : !_sameList(now, before)) out[key] = json;
}

// ─── Books ───

/// Main book, novella or extra, or decided by the number (whole = main).
enum SeriesRole { auto, main, extra }

@immutable
class SeriesRowDraft {
  const SeriesRowDraft({this.series, this.position = '', this.role = SeriesRole.auto});

  factory SeriesRowDraft.of(ChapterSeriesLink link) => SeriesRowDraft(
    series: link.seriesId == null ? null : PickedRecord(id: link.seriesId!, name: link.name),
    position: formatSeriesNumber(link.position) ?? '',
    role: link.isPrimary ? SeriesRole.main : SeriesRole.extra,
  );

  final PickedRecord? series;
  final String position;
  final SeriesRole role;

  SeriesRowDraft copyWith({PickedRecord? series, String? position, SeriesRole? role}) =>
      SeriesRowDraft(
        series: series ?? this.series,
        position: position ?? this.position,
        role: role ?? this.role,
      );

  String get _key => '${series?.id}|${_t(position)}|${role.name}';
}

@immutable
class BookDraft {
  const BookDraft({
    this.title = '',
    this.subtitle = '',
    this.language = '',
    this.firstPublishedDate = '',
    this.coverUrl = '',
    this.description = '',
    this.authors = const [],
    this.genres = const [],
    this.tropes = const [],
    this.moods = const [],
    this.series = const [],
    this.defaultEditionId,
  });

  factory BookDraft.of(ChapterBook b) => BookDraft(
    title: b.title,
    subtitle: b.subtitle ?? '',
    language: b.language ?? '',
    firstPublishedDate: b.firstPublishedDate ?? '',
    coverUrl: b.coverUrl ?? '',
    description: b.description ?? '',
    authors: b.authors,
    genres: b.genres,
    tropes: b.tropes,
    moods: b.moods,
    series: [for (final s in b.series) SeriesRowDraft.of(s)],
    defaultEditionId: b.defaultEditionId,
  );

  final String title;
  final String subtitle;

  /// The original language, which the title and description are in.
  final String language;
  final String firstPublishedDate;
  final String coverUrl;

  /// Plain text; a blank line starts a new paragraph.
  final String description;
  final List<PickedRecord> authors;
  final List<String> genres;
  final List<String> tropes;
  final List<String> moods;
  final List<SeriesRowDraft> series;
  final String? defaultEditionId;
}

/// The series rows to send, or the problem with row `series.<i>`.
FormOutcome _seriesLinks(List<SeriesRowDraft> rows) {
  final out = <Map<String, Object?>>[];
  for (final (i, row) in rows.indexed) {
    final pos = _t(row.position);
    final picked = row.series;
    if (picked == null) {
      if (pos.isNotEmpty) return FormProblem(FormError.seriesNotChosen, 'series.$i');
      continue;
    }
    final position = pos.isEmpty ? null : double.tryParse(pos);
    if (pos.isNotEmpty && (position == null || !position.isFinite || position < 0)) {
      return FormProblem(FormError.seriesNumber, 'series.$i');
    }
    out.add({
      'name': picked.name,
      'seriesId': picked.id,
      'position': position,
      if (row.role != SeriesRole.auto) 'isPrimary': row.role == SeriesRole.main,
    });
  }
  return FormFields({'series': out});
}

/// A part's number, 1 to 100, or `null`.
int? partNumberFrom(String text) {
  final n = int.tryParse(text.trim());
  return n == null || n < 1 || n > 100 ? null : n;
}

/// [fields] for part [number] of the book [wholeId] ([before]: the number it
/// has now): without what comes from the single volume.
FormOutcome asPart(
  Map<String, Object?> fields, {
  required String wholeId,
  required String number,
  int? before,
}) {
  final n = partNumberFrom(number);
  if (n == null) return const FormProblem(FormError.partNumber, 'partNumber');
  return FormFields({
    for (final MapEntry(:key, :value) in fields.entries)
      if (!const {'authors', 'series', 'genres', 'language'}.contains(key)) key: value,
    if (n != before) 'partOf': {'bookId': wholeId, 'number': n},
  });
}

/// The `fields` of `chapterUpsertBook`: adding ([before] null) with
/// [editions] (already built by [buildDraftEditions]), or editing.
FormOutcome buildBookFields(
  BookDraft now, {
  BookDraft? before,
  List<Map<String, Object?>> editions = const [],
}) {
  final out = <String, Object?>{};
  final problem =
      _put(out, 'title', now.title, before?.title, required: true) ??
      _put(out, 'subtitle', now.subtitle, before?.subtitle) ??
      _put(out, 'language', now.language, before?.language) ??
      _put(
        out,
        'firstPublishedDate',
        now.firstPublishedDate,
        before?.firstPublishedDate,
        kind: _Kind.date,
      ) ??
      _put(out, 'coverUrl', now.coverUrl, before?.coverUrl, kind: _Kind.url) ??
      _put(out, 'description', now.description, before?.description);
  if (problem != null) return problem;

  _putList(
    out,
    'authors',
    [for (final a in now.authors) a.id],
    before?.authors.map((a) => a.id).toList(),
    [
      for (final a in now.authors) {'name': a.name, 'id': a.id},
    ],
  );
  _putList(out, 'genres', now.genres, before?.genres, now.genres);
  _putList(out, 'tropes', now.tropes, before?.tropes, now.tropes);
  _putList(out, 'moods', now.moods, before?.moods, now.moods);

  final series = _seriesLinks(now.series);
  if (series is FormProblem) return series;
  final links = (series as FormFields).fields['series']! as List<Object?>;
  final rowKeys = [
    for (final r in now.series)
      if (r.series != null) r._key,
  ];
  final beforeKeys = before == null
      ? null
      : [
          for (final r in before.series)
            if (r.series != null) r._key,
        ];
  _putList(out, 'series', rowKeys, beforeKeys, links);

  if (editions.isNotEmpty) out['editions'] = editions;
  if (before != null &&
      now.defaultEditionId != null &&
      now.defaultEditionId != before.defaultEditionId) {
    out['defaultEditionId'] = now.defaultEditionId;
  }
  return FormFields(out);
}

// ─── Editions ───

@immutable
class EditionDraft {
  const EditionDraft({
    this.title = '',
    this.subtitle = '',
    this.format = 'paperback',
    this.asin = '',
    this.isbn = '',
    this.publisher = '',
    this.publishedDate = '',
    this.pageCount = '',
    this.language = '',
    this.coverUrl = '',
    this.audioLength = '',
    this.narrators = '',
    this.illustrators = '',
    this.translators = '',
    this.description = '',
  });

  factory EditionDraft.of(ChapterEdition e) {
    return EditionDraft(
      title: e.title ?? '',
      subtitle: e.subtitle ?? '',
      format: e.format,
      asin: e.asin ?? '',
      isbn: e.isbn ?? '',
      publisher: e.publisher ?? '',
      publishedDate: e.publishedDate ?? '',
      pageCount: e.pageCount?.toString() ?? '',
      language: e.language ?? '',
      coverUrl: e.coverUrl ?? '',
      audioLength: formatDuration(e.audioDurationSec),
      narrators: e.people(ContributorRole.narrator).join(', '),
      illustrators: e.people(ContributorRole.illustrator).join(', '),
      translators: e.people(ContributorRole.translator).join(', '),
      description: e.description ?? '',
    );
  }

  final String title;
  final String subtitle;
  final String format;
  final String asin;
  final String isbn;
  final String publisher;
  final String publishedDate;
  final String pageCount;
  final String language;
  final String coverUrl;
  final String audioLength;
  final String narrators;
  final String illustrators;
  final String translators;
  final String description;

  bool get isAudio => isAudioFormat(format);

  /// Nothing typed (the format left as paperback).
  bool get isBlank =>
      format == 'paperback' &&
      [
        title,
        subtitle,
        asin,
        isbn,
        publisher,
        publishedDate,
        pageCount,
        language,
        coverUrl,
        audioLength,
        narrators,
        illustrators,
        translators,
        description,
      ].every((v) => v.trim().isEmpty);

  EditionDraft copyWith({
    String? title,
    String? subtitle,
    String? format,
    String? asin,
    String? isbn,
    String? publisher,
    String? publishedDate,
    String? pageCount,
    String? language,
    String? coverUrl,
    String? audioLength,
    String? narrators,
    String? illustrators,
    String? translators,
    String? description,
  }) => EditionDraft(
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    format: format ?? this.format,
    asin: asin ?? this.asin,
    isbn: isbn ?? this.isbn,
    publisher: publisher ?? this.publisher,
    publishedDate: publishedDate ?? this.publishedDate,
    pageCount: pageCount ?? this.pageCount,
    language: language ?? this.language,
    coverUrl: coverUrl ?? this.coverUrl,
    audioLength: audioLength ?? this.audioLength,
    narrators: narrators ?? this.narrators,
    illustrators: illustrators ?? this.illustrators,
    translators: translators ?? this.translators,
    description: description ?? this.description,
  );

  /// The audiobook length in seconds; `null` when empty; -1 when invalid.
  int? get _audioSeconds => isAudio ? parseAudioLength(audioLength) : null;

  List<Contributor> get _people => [
    if (isAudio)
      for (final n in splitList(narrators)) Contributor(n, ContributorRole.narrator),
    for (final n in splitList(illustrators)) Contributor(n, ContributorRole.illustrator),
    for (final n in splitList(translators)) Contributor(n, ContributorRole.translator),
  ];
}

/// Whether an edition in [language] is a translation of a book first
/// published in [original]: both known and different. Only then does the
/// form ask for translators, and for its own title.
bool isTranslation(String? language, String? original) {
  final a = language?.trim().toLowerCase() ?? '';
  final b = original?.trim().toLowerCase() ?? '';
  return a.isNotEmpty && b.isNotEmpty && a != b;
}

/// The `fields` of `chapterSaveEdition` (or one of a new book's
/// `editions`): adding ([before] null) or editing. When not [translated]
/// the translators field is hidden, so it's left as it was.
FormOutcome buildEditionFields(EditionDraft now, {EditionDraft? before, bool translated = true}) {
  if (!translated) now = now.copyWith(translators: before?.translators ?? '');
  // Pages, ISBN and ASIN are hidden for the formats that don't have them.
  if (now.isAudio) now = now.copyWith(pageCount: '');
  now = usesAsin(now.format) ? now.copyWith(isbn: '') : now.copyWith(asin: '');
  final out = <String, Object?>{};
  final problem =
      _put(out, 'title', now.title, before?.title) ??
      _put(out, 'subtitle', now.subtitle, before?.subtitle) ??
      _put(out, 'format', now.format, before?.format) ??
      _put(out, 'asin', now.asin, before?.asin) ??
      _put(out, 'isbn', now.isbn, before?.isbn) ??
      _put(out, 'publisher', now.publisher, before?.publisher) ??
      _put(out, 'publishedDate', now.publishedDate, before?.publishedDate, kind: _Kind.date) ??
      _put(out, 'pageCount', now.pageCount, before?.pageCount, kind: _Kind.int) ??
      _put(out, 'language', now.language, before?.language) ??
      _put(out, 'coverUrl', now.coverUrl, before?.coverUrl, kind: _Kind.url) ??
      _put(out, 'description', now.description, before?.description);
  if (problem != null) return problem;
  final audio = now._audioSeconds;
  if (audio == -1) return const FormProblem(FormError.audioLength, 'audioLength');
  final was = before?._audioSeconds;
  if (before == null ? audio != null : audio != was) out['audioDurationSec'] = audio;
  final people = now._people;
  final peopleBefore = before?._people;
  String key(List<Contributor> l) => l.map((c) => '${c.role.name}:${c.name}').join('|');
  if (peopleBefore == null ? people.isNotEmpty : key(people) != key(peopleBefore)) {
    out['contributors'] = [for (final c in people) c.toJson()];
  }
  // A new edition always says its format.
  if (before == null) out['format'] = now.format;
  return FormFields(out);
}

/// Edition 1 shows the book's for these when left empty.
const editionBookKeys = {'title', 'subtitle', 'coverUrl', 'publishedDate', 'language'};

/// Other new editions show Edition 1's for these when left empty. The
/// illustrations come along too (not to an audiobook), as a new edition
/// usually has the same ones.
const editionFirstKeys = {
  'title',
  'subtitle',
  'coverUrl',
  'publishedDate',
  'publisher',
  'pageCount',
  'language',
  'illustrators',
};

String _get(EditionDraft d, String key) => switch (key) {
  'title' => d.title,
  'subtitle' => d.subtitle,
  'coverUrl' => d.coverUrl,
  'publishedDate' => d.publishedDate,
  'publisher' => d.publisher,
  'pageCount' => d.pageCount,
  'language' => d.language,
  'illustrators' => d.illustrators,
  _ => '',
};

EditionDraft _with(EditionDraft d, String key, String v) => switch (key) {
  'title' => d.copyWith(title: v),
  'subtitle' => d.copyWith(subtitle: v),
  'coverUrl' => d.copyWith(coverUrl: v),
  'publishedDate' => d.copyWith(publishedDate: v),
  'publisher' => d.copyWith(publisher: v),
  'pageCount' => d.copyWith(pageCount: v),
  'language' => d.copyWith(language: v),
  'illustrators' => d.copyWith(illustrators: v),
  _ => d,
};

/// The book's details an edition falls back to.
EditionDraft bookAsEdition(BookDraft b) => EditionDraft(
  title: b.title,
  subtitle: b.subtitle,
  coverUrl: b.coverUrl,
  publishedDate: b.firstPublishedDate,
  language: b.language,
  description: b.description,
);

/// Whose details [d] shows greyed out, and for which fields: [base]'s for
/// [keys], unless [d] is in another language than [base]. Then one in the
/// [original] language takes the book's, and a translation only the cover.
({EditionDraft base, Set<String> keys, bool translated}) editionSource(
  EditionDraft d, {
  required EditionDraft base,
  required Set<String> keys,
  required EditionDraft book,
  required String? original,
}) {
  final language = d.language.isEmpty && keys.contains('language') ? base.language : d.language;
  final translated = isTranslation(language, original);
  if (!isTranslation(language, base.language)) {
    return (base: base, keys: keys, translated: translated);
  }
  // The illustrations are the same in any language, so they still come along.
  final illustrators = keys.contains('illustrators');
  return translated
      ? (
          base: EditionDraft(coverUrl: book.coverUrl, illustrators: base.illustrators),
          keys: {'coverUrl', if (illustrators) 'illustrators'},
          translated: true,
        )
      : (
          base: book.copyWith(illustrators: base.illustrators),
          keys: keys.intersection({...editionBookKeys, 'illustrators'}),
          translated: false,
        );
}

/// [d]'s fields to send once its empty ones take what they show (see
/// [editionSource]). A translation needs its own title.
FormOutcome _editionFrom(
  EditionDraft d, {
  required EditionDraft base,
  required Set<String> keys,
  required EditionDraft book,
  required String? original,
  EditionDraft? before,
}) {
  final from = editionSource(d, base: base, keys: keys, book: book, original: original);
  final full = withFallbacks(d, from.base, from.keys);
  if (from.translated && full.title.trim().isEmpty) {
    return const FormProblem(FormError.translatedTitle, 'title');
  }
  return buildEditionFields(
    withoutBooks(full, book, translated: from.translated),
    before: before,
    translated: from.translated,
  );
}

/// [d] with its empty [keys] (and description) taken from [base]: what
/// the form shows greyed out and uses unless something else is typed.
EditionDraft withFallbacks(EditionDraft d, EditionDraft base, Set<String> keys) {
  for (final k in keys) {
    // Pages typed before the base became an audiobook don't count.
    if (k == 'pageCount' && base.isAudio) continue;
    // An audiobook has no illustrations.
    if (k == 'illustrators' && d.isAudio) continue;
    if (_get(d, k).trim().isEmpty) d = _with(d, k, _get(base, k));
  }
  if (d.description.trim().isEmpty) d = d.copyWith(description: base.description);
  return d;
}

/// [d] with what equals the book's (title, subtitle, cover, description)
/// left empty, so the app shows the book's. A translation keeps all but the
/// cover, even a title that's the same in both languages.
EditionDraft withoutBooks(EditionDraft d, EditionDraft book, {bool translated = false}) {
  for (final k in [
    if (!translated) ...['title', 'subtitle'],
    'coverUrl',
  ]) {
    if (_t(_get(d, k)) == _t(_get(book, k))) d = _with(d, k, '');
  }
  if (!translated && _t(d.description) == _t(book.description)) d = d.copyWith(description: '');
  return d;
}

/// What new edition [index] is once its empty fields take what they show:
/// the book's for Edition 1, Edition 1's for the others.
EditionDraft effectiveDraft(List<EditionDraft> drafts, int index, BookDraft book) {
  final own = bookAsEdition(book);
  final from = editionSource(
    drafts[index],
    base: index == 0 ? own : effectiveDraft(drafts, 0, book),
    keys: index == 0 ? editionBookKeys : editionFirstKeys,
    book: own,
    original: index == 0 ? book.language : originalLanguageOf(drafts, book),
  );
  return withFallbacks(drafts[index], from.base, from.keys);
}

/// The new book's original language: the one picked, else Edition 1's.
String originalLanguageOf(List<EditionDraft> drafts, BookDraft book) =>
    book.language.isEmpty ? drafts.first.language : book.language;

/// A saved book as the base its editions fall back to.
EditionDraft savedBookAsEdition(ChapterBook b) => EditionDraft(
  title: b.title,
  subtitle: b.subtitle ?? '',
  coverUrl: b.coverUrl ?? '',
  publishedDate: b.firstPublishedDate ?? '',
  language: b.originalLanguage ?? '',
  description: b.description ?? '',
);

/// What a new edition of a saved book starts from: the edition shown
/// first, with the book's details where it has none (as on the website).
EditionDraft mainEditionBase(ChapterBook b) {
  final lead = b.shownEdition;
  final book = savedBookAsEdition(b);
  if (lead == null) return book;
  final draft = EditionDraft(
    // Not a field it passes on: it says what shape its cover is.
    format: lead.format,
    title: lead.title ?? '',
    subtitle: lead.subtitle ?? '',
    coverUrl: lead.coverUrl ?? '',
    publishedDate: lead.publishedDate ?? '',
    publisher: lead.publisher ?? '',
    pageCount: lead.pageCount?.toString() ?? '',
    language: lead.language ?? '',
    illustrators: lead.people(ContributorRole.illustrator).join(', '),
    description: lead.description ?? '',
  );
  final from = editionSource(
    draft,
    base: book,
    keys: editionBookKeys,
    book: book,
    original: b.originalLanguage,
  );
  return withFallbacks(draft, from.base, from.keys);
}

/// An edition of a saved book: a new one ([before] null) uses the main
/// edition's details where left empty; an existing one only the book's.
FormOutcome buildSavedEditionFields(ChapterBook book, EditionDraft now, {EditionDraft? before}) {
  final base = before == null ? mainEditionBase(book) : savedBookAsEdition(book);
  final keys = before == null ? editionFirstKeys : const {'title', 'subtitle', 'coverUrl'};
  return _editionFrom(
    now,
    base: base,
    keys: keys,
    book: savedBookAsEdition(book),
    original: book.originalLanguage,
    before: before,
  );
}

/// A new book's `editions`: Edition 1 always, the others unless blank.
/// What equals the book's (title, subtitle, cover, description) is left
/// out, so the app shows the book's; editions in another language than the
/// original have their own (see [editionSource]). Problems name
/// `edition<N>.<field>`.
FormOutcome buildDraftEditions(List<EditionDraft> drafts, BookDraft book) {
  final own = bookAsEdition(book);
  final out = <Map<String, Object?>>[];
  for (var i = 0; i < drafts.length; i++) {
    if (i > 0 && drafts[i].isBlank) continue;
    final built = _editionFrom(
      drafts[i],
      base: i == 0 ? own : effectiveDraft(drafts, 0, book),
      keys: i == 0 ? editionBookKeys : editionFirstKeys,
      book: own,
      original: i == 0 ? book.language : originalLanguageOf(drafts, book),
    );
    if (built is FormProblem) return FormProblem(built.error, 'edition$i.${built.field}');
    out.add((built as FormFields).fields);
  }
  return FormFields({'editions': out});
}

// ─── Authors and series ───

@immutable
class AuthorDraft {
  const AuthorDraft({
    this.name = '',
    this.disambiguation = '',
    this.photoUrl = '',
    this.photoCredit = '',
    this.birthDate = '',
    this.deathDate = '',
    this.bio = '',
  });

  factory AuthorDraft.of(ChapterAuthor a) => AuthorDraft(
    name: a.name,
    disambiguation: a.disambiguation ?? '',
    photoUrl: a.photoUrl ?? '',
    photoCredit: a.photoCredit ?? '',
    birthDate: a.birthDate ?? '',
    deathDate: a.deathDate ?? '',
    bio: a.bio ?? '',
  );

  final String name;
  final String disambiguation;
  final String photoUrl;
  final String photoCredit;
  final String birthDate;
  final String deathDate;
  final String bio;
}

FormOutcome buildAuthorFields(AuthorDraft now, {AuthorDraft? before}) {
  final out = <String, Object?>{};
  final problem =
      _put(out, 'name', now.name, before?.name, required: true) ??
      _put(out, 'disambiguation', now.disambiguation, before?.disambiguation) ??
      _put(out, 'photoUrl', now.photoUrl, before?.photoUrl, kind: _Kind.url) ??
      _put(out, 'photoCredit', now.photoCredit, before?.photoCredit) ??
      _put(out, 'birthDate', now.birthDate, before?.birthDate, kind: _Kind.date) ??
      _put(out, 'deathDate', now.deathDate, before?.deathDate, kind: _Kind.date) ??
      _put(out, 'bio', now.bio, before?.bio);
  return problem ?? FormFields(out);
}

@immutable
class SeriesDraft {
  const SeriesDraft({
    this.name = '',
    this.isCompleted,
    this.plannedCount = '',
    this.description = '',
  });

  factory SeriesDraft.of(ChapterSeries s) => SeriesDraft(
    name: s.name,
    isCompleted: s.isCompleted,
    plannedCount: s.plannedCount?.toString() ?? '',
    description: s.description ?? '',
  );

  final String name;

  /// `null`: don't know.
  final bool? isCompleted;
  final String plannedCount;
  final String description;
}

FormOutcome buildSeriesFields(SeriesDraft now, {SeriesDraft? before}) {
  final out = <String, Object?>{};
  final problem =
      _put(out, 'name', now.name, before?.name, required: true) ??
      _put(out, 'plannedCount', now.plannedCount, before?.plannedCount, kind: _Kind.int) ??
      _put(out, 'description', now.description, before?.description);
  if (problem != null) return problem;
  if (before == null ? now.isCompleted != null : now.isCompleted != before.isCompleted) {
    out['isCompleted'] = now.isCompleted;
  }
  return FormFields(out);
}

final _clockLength = RegExp(r'^(\d+):([0-5]\d)(?::([0-5]\d))?$');
final _wordLength = RegExp(r'^(?:(\d+) ?(?:h|hrs?|hours?))? ?(?:(\d+) ?(?:m|mins?|minutes?))?$');

/// Seconds from a length as people write it: "10 h 5 min", "10 hrs and 5
/// mins" (as Audible does), "45 min" or "10:05". `null` when empty; -1 when
/// unclear, such as a bare number. The admin website reads it the same way.
int? parseAudioLength(String text) {
  final t = text.trim().toLowerCase().replaceAll(RegExp(r'[\s,]+'), ' ').replaceFirst(' and ', ' ');
  if (t.isEmpty) return null;
  final clock = _clockLength.firstMatch(t);
  final m = clock ?? _wordLength.firstMatch(t);
  if (m == null) return -1;
  int n(String? digits) => digits == null ? 0 : int.tryParse(digits) ?? 0;
  final total = n(m[1]) * 3600 + n(m[2]) * 60 + (clock == null ? 0 : n(m[3]));
  return total >= 60 ? total : -1;
}

/// "10 h 5 min", "45 min", or "" for an audiobook length in seconds.
String formatDuration(int? secs) {
  if (secs == null || secs <= 0) return '';
  final minutes = (secs / 60).round();
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}
