import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalog_models.freezed.dart';
part 'catalog_models.g.dart';

/// Client-side views of the catalog returned by the Cloud Functions
/// (functions/src/catalog/types.ts). Field names match the server JSON.

enum CatalogProvider { hardcover, openLibrary, googleBooks }

/// [subject]: a genre, mood or trope ("Fantasy", "Enemies to lovers").
enum SearchField { all, title, author, isbn, series, publisher, subject }

@freezed
abstract class ProviderRef with _$ProviderRef {
  const factory ProviderRef({required CatalogProvider provider, required String externalId}) =
      _ProviderRef;

  factory ProviderRef.fromJson(Map<String, dynamic> json) => _$ProviderRefFromJson(json);
}

@freezed
abstract class WorkSummary with _$WorkSummary {
  const factory WorkSummary({
    String? id,
    required ProviderRef ref,
    required String title,
    String? subtitle,
    @Default([]) List<String> authors,
    String? coverUrl,
    int? firstPublishedYear,
    String? seriesName,
    double? seriesPosition,
    int? pageCount,

    /// The exact edition an ISBN search matched.
    String? matchedEditionId,

    /// Readers' average (0-5) and how many rated it, when known.
    double? rating,
    int? ratingsCount,

    /// A shortened blurb; only series lists carry it.
    String? description,

    /// On a part of a book: which.
    int? partNumber,
  }) = _WorkSummary;

  factory WorkSummary.fromJson(Map<String, dynamic> json) => _$WorkSummaryFromJson(json);
}

@freezed
abstract class SearchPage with _$SearchPage {
  const factory SearchPage({
    @Default([]) List<WorkSummary> results,
    @Default(1) int page,
    @Default(false) bool hasMore,
    CatalogProvider? provider,
    @Default(false) bool degraded,

    /// Set by the repository when served from the on-device cache.
    @Default(false) bool fromCache,
  }) = _SearchPage;

  factory SearchPage.fromJson(Map<String, dynamic> json) => _$SearchPageFromJson(json);
}

/// Books readers liked alongside one book, most similar first, and what that
/// book is about: its tropes and genres, most used first.
@immutable
class SimilarBooks {
  const SimilarBooks({this.results = const [], this.themes = const []});

  factory SimilarBooks.fromJson(Map<String, dynamic> json) => SimilarBooks(
    results: [
      for (final r in (json['results'] as List<dynamic>? ?? const []))
        WorkSummary.fromJson(Map<String, dynamic>.from(r as Map)),
    ],
    themes: [for (final t in (json['themes'] as List<dynamic>? ?? const [])) '$t'],
  );

  final List<WorkSummary> results;
  final List<String> themes;

  Map<String, dynamic> toJson() => {
    'results': [for (final r in results) r.toJson()],
    'themes': themes,
  };
}

@freezed
abstract class CatalogAuthorRef with _$CatalogAuthorRef {
  const factory CatalogAuthorRef({String? id, required String name}) = _CatalogAuthorRef;

  factory CatalogAuthorRef.fromJson(Map<String, dynamic> json) => _$CatalogAuthorRefFromJson(json);
}

@freezed
abstract class CatalogSeriesRef with _$CatalogSeriesRef {
  const factory CatalogSeriesRef({
    String? seriesId,
    required String name,
    double? position,
    String? positionLabel,
    @Default(false) bool isPrimary,
  }) = _CatalogSeriesRef;

  factory CatalogSeriesRef.fromJson(Map<String, dynamic> json) => _$CatalogSeriesRefFromJson(json);
}

bool isEnglishLanguage(String? language) =>
    const {'eng', 'en', 'english'}.contains(language?.trim().toLowerCase());

/// Formats with a length in time instead of pages.
bool isAudioFormat(String format) => format == 'audiobook' || format == 'audible';

/// Whether an edition's cover is square: audiobook cover art is 1:1, print
/// and ebook covers are portrait. Decided by format, not ASIN, as Kindle
/// editions have an ASIN too.
bool hasSquareCover(String? format) => format != null && isAudioFormat(format);

/// Whether the cover at [url], shown for an edition of [format] of [work], is
/// square. A cover that belongs to one of the work's editions takes that
/// edition's shape, so an audiobook shown with the print cover (it has none of
/// its own) stays portrait, and a print edition shown with an audiobook's
/// cover is square. With no picture, the monogram follows [format].
bool coverIsSquare(CatalogWork work, {required String? format, required String? url}) {
  if (url == null || url.isEmpty) return hasSquareCover(format);
  final owners = work.editions.where((e) => e.coverUrl == url).toList();
  if (owners.isNotEmpty) {
    return hasSquareCover(owners.any((e) => e.format == format) ? format : owners.first.format);
  }
  // The work's own cover, which no edition claims, is a print cover.
  return url != work.coverUrl && hasSquareCover(format);
}

/// Formats sold by Amazon, which identifies them by ASIN, not ISBN.
bool usesAsin(String format) => format == 'audible' || format == 'kindle';

/// A book's details in one edition's language.
@freezed
abstract class EditionText with _$EditionText {
  const factory EditionText({
    required String title,
    String? subtitle,
    String? description,
    List<Map<String, dynamic>>? descriptionRich,
  }) = _EditionText;

  factory EditionText.fromJson(Map<String, dynamic> json) => _$EditionTextFromJson(json);
}

@freezed
abstract class CatalogEdition with _$CatalogEdition {
  const factory CatalogEdition({
    required String id,
    required String workId,
    @Default('other') String format,
    String? isbn10,
    String? isbn13,
    String? asin,
    String? publisher,
    String? publishedDate,
    int? pageCount,
    int? audioDurationSec,
    String? language,
    String? coverUrl,

    /// Its own details, on Chapter's books with a translation; `null` = the book's.
    EditionText? text,
    @Default([]) List<String> translators,
  }) = _CatalogEdition;

  factory CatalogEdition.fromJson(Map<String, dynamic> json) => _$CatalogEditionFromJson(json);
}

/// [own]: the book is from Chapter's own catalogue. [missing]: Chapter's
/// catalogue doesn't have it; a provider found it in Search or Discover, so
/// it can be seen but not added (TD-77).
enum ChapterMatch { own, missing }

/// What Chapter's catalogue says about the books on the reader's shelves
/// (TD-77): its details for those it has, by work id, and the ids of those
/// it hasn't, which are hidden everywhere until it has them. Their data is
/// What the shelf knows of a book once added by hand (`manual-…`), sent so
/// Chapter's catalogue can match it by title and author (TD-77).
typedef ShelfHand = ({String title, List<String> authors});

/// kept. An answer from before the server said which are missing hides none.
@immutable
class ShelfCatalog {
  const ShelfCatalog({this.details = const {}, this.missing = const {}});

  /// Nothing known yet (offline with no saved answer): nothing is hidden.
  static const unknown = ShelfCatalog();

  final Map<String, ShelfDetails> details;
  final Set<String> missing;

  /// Whether the shelf book [workId] is hidden.
  bool hides(String workId) => missing.contains(workId);

  @override
  bool operator ==(Object other) =>
      other is ShelfCatalog &&
      mapEquals(details, other.details) &&
      setEquals(missing, other.missing);

  @override
  int get hashCode =>
      Object.hash(Object.hashAllUnordered(details.entries.map((e) => e.key)), missing.length);
}

/// Chapter's details for book [workId] of the reader's shelves.
@freezed
abstract class ShelfDetails with _$ShelfDetails {
  const factory ShelfDetails({
    required String workId,

    /// Its id in Chapter's catalogue, which Chapter's series list it by.
    String? chapterId,
    required String title,
    String? subtitle,
    @Default([]) List<String> authors,
    String? coverUrl,

    /// The series [seriesName] is in Chapter's catalogue.
    String? seriesId,
    String? seriesName,
    double? seriesPosition,
    @Default([]) List<String> genres,
    int? firstPublishedYear,

    /// On a part of a book: which, of how many.
    int? partNumber,
    int? partCount,

    /// The part read before it (numbers may have gaps); `null` on the first.
    int? partBefore,
  }) = _ShelfDetails;

  factory ShelfDetails.fromJson(Map<String, dynamic> json) => _$ShelfDetailsFromJson(json);
}

/// A book published as one volume, or a part of it.
@freezed
abstract class BookVersion with _$BookVersion {
  const factory BookVersion({
    required String workId,

    /// Its id in Chapter's catalogue: a shelf may have it under either.
    required String chapterId,
    required String title,
    String? coverUrl,

    /// `null` on the single volume.
    int? number,
    @Default(true) bool hasEditions,
  }) = _BookVersion;

  const BookVersion._();

  factory BookVersion.fromJson(Map<String, dynamic> json) => _$BookVersionFromJson(json);

  bool isOn(Set<String> shelf) => shelf.contains(workId) || shelf.contains(chapterId);
}

@freezed
abstract class CatalogWork with _$CatalogWork {
  const factory CatalogWork({
    required String id,
    required String title,
    String? subtitle,
    @Default([]) List<CatalogAuthorRef> authors,
    String? description,
    String? firstPublishedDate,
    String? language,
    @Default([]) List<String> genres,
    @Default([]) List<CatalogSeriesRef> series,
    String? coverUrl,
    int? pageCount,
    String? defaultEditionId,
    @Default([]) List<CatalogEdition> editions,
    @Default({}) Map<String, String> providerIds,
    required String refreshedAt,

    /// The title in the original [language], on Chapter's books with a translation.
    String? originalTitle,

    /// The description with its formatting; only Chapter's books have it.
    List<Map<String, dynamic>>? descriptionRich,

    /// How Chapter's own catalogue relates to this book; only admins get it.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) ChapterMatch? chapter,

    /// Chapter's book whose details these are, for an admin who uses that
    /// catalogue: they win over what the library saved. [id] may be the
    /// existing catalogue's, for a book already on a shelf.
    String? chapterId,

    /// On a part of a book: which.
    int? partNumber,

    /// When the book is also published in parts: the single volume and the
    /// parts, in order, this one included.
    BookVersion? single,
    @Default([]) List<BookVersion> parts,

    /// On a book that collects others: the books it holds, in order (Bound
    /// and Unbound holds Bound and Unbound).
    @Default([]) List<BookVersion> contained,

    /// The books that collect this one.
    @Default([]) List<BookVersion> collectedIn,
  }) = _CatalogWork;

  const CatalogWork._();

  factory CatalogWork.fromJson(Map<String, dynamic> json) => _$CatalogWorkFromJson(json);

  /// This book with [edition]'s own title, subtitle and description, when it
  /// has them.
  CatalogWork inEdition(CatalogEdition? edition) {
    final text = edition?.text;
    if (text == null) return this;
    return copyWith(
      title: text.title,
      subtitle: text.subtitle,
      description: text.description,
      descriptionRich: text.descriptionRich,
    );
  }

  /// Whether [edition] is a translation from the original language.
  bool isTranslated(CatalogEdition? edition) {
    final own = edition?.language?.trim().toLowerCase() ?? '';
    final original = language?.trim().toLowerCase() ?? '';
    return originalTitle != null && own.isNotEmpty && original.isNotEmpty && own != original;
  }

  /// The other way the book is published: the single volume for a part, the
  /// parts for the single volume. Empty when there isn't one.
  List<BookVersion> get otherVersions => partNumber == null ? parts : [?single];

  /// The edition to show when no particular one was asked for: English when
  /// there is one, because the app is in English.
  CatalogEdition? get defaultEdition {
    final chosen = editions.where((e) => e.id == defaultEditionId).firstOrNull;
    if (chosen != null && isEnglishLanguage(chosen.language)) return chosen;
    final english = editions.where((e) => isEnglishLanguage(e.language));
    return english.where((e) => e.pageCount != null).firstOrNull ??
        english.firstOrNull ??
        chosen ??
        editions.firstOrNull;
  }

  String get authorLine => authors.map((a) => a.name).join(', ');
}

@freezed
abstract class WorkLookup with _$WorkLookup {
  const factory WorkLookup({required CatalogWork work, String? editionId}) = _WorkLookup;

  factory WorkLookup.fromJson(Map<String, dynamic> json) => _$WorkLookupFromJson(json);
}

@freezed
abstract class CatalogAuthor with _$CatalogAuthor {
  const factory CatalogAuthor({
    required String id,
    required String name,
    String? bio,

    /// The bio with its formatting; only Chapter's authors have it.
    List<Map<String, dynamic>>? bioRich,
    String? photoUrl,
    String? photoCredit,
    String? birthDate,
    String? deathDate,
    @Default([]) List<WorkSummary> works,
  }) = _CatalogAuthor;

  factory CatalogAuthor.fromJson(Map<String, dynamic> json) => _$CatalogAuthorFromJson(json);
}

/// An edition of a series' book: what its chip and details show.
@freezed
abstract class SeriesEdition with _$SeriesEdition {
  const factory SeriesEdition({
    required String id,
    required String format,

    /// Its own title, else the book's.
    required String title,
    String? isbn13,
    String? isbn10,
    String? asin,
    String? coverUrl,
    String? publishedDate,
    String? language,
  }) = _SeriesEdition;

  factory SeriesEdition.fromJson(Map<String, dynamic> json) => _$SeriesEditionFromJson(json);
}

@freezed
abstract class SeriesEntry with _$SeriesEntry {
  const factory SeriesEntry({
    required WorkSummary work,
    double? position,
    String? positionLabel,
    @Default(false) bool isPrimary,

    /// Its id in Chapter's catalogue, when it's from there.
    String? chapterId,

    /// On a part: the [chapterId] of the book it's a part of, and which part.
    String? partOf,
    int? partNumber,

    /// The [chapterId]s of books that collect this one: a reader with one of
    /// them has this book too (Find Me holds Shadow Me and Reveal Me).
    @Default([]) List<String> collectedIn,

    /// Their titles, in the same order: "In Find Me" on the series page.
    @Default([]) List<String> collectedInTitles,

    /// False when this version of the book can't be had.
    @Default(true) bool hasEditions,

    /// Its editions, from Chapter's own series: the chips under it.
    @Default([]) List<SeriesEdition> editions,
  }) = _SeriesEntry;

  factory SeriesEntry.fromJson(Map<String, dynamic> json) => _$SeriesEntryFromJson(json);
}

@freezed
abstract class CatalogSeries with _$CatalogSeries {
  const factory CatalogSeries({
    required String id,
    required String name,
    String? description,
    @Default([]) List<SeriesEntry> entries,
    @Default(0) int primaryCount,

    /// Every book is out, as far as the catalog knows; `null` when unknown.
    bool? isCompleted,

    /// The series' main author, when the catalog names one.
    String? author,

    /// The description with its formatting; only Chapter's series have it.
    List<Map<String, dynamic>>? descriptionRich,
  }) = _CatalogSeries;

  factory CatalogSeries.fromJson(Map<String, dynamic> json) => _$CatalogSeriesFromJson(json);
}

/// What to open on the book detail screen: a catalog id, or a provider
/// reference from search results that the server resolves on first view.
sealed class WorkTarget {
  const WorkTarget();
}

final class WorkById extends WorkTarget {
  const WorkById(this.workId);
  final String workId;
}

final class WorkByRef extends WorkTarget {
  const WorkByRef(this.ref);
  final ProviderRef ref;
}
