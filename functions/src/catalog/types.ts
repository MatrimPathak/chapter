/**
 * Catalog types shared by providers, the merge and the callables.
 * See docs/03 §2.1 and docs/04 §1.
 */
import type { RichDocument } from "../chapterCatalog/rich";

export type ProviderId = "hardcover" | "openLibrary" | "googleBooks";

export const PROVIDER_PRIORITY: readonly ProviderId[] = [
  "hardcover",
  "openLibrary",
  "googleBooks",
];

export type EditionFormat =
  | "paperback"
  | "hardcover"
  | "massMarket"
  | "ebook"
  | "kindle"
  | "epub"
  | "audiobook"
  | "audible"
  | "other";

export interface ProviderRef {
  provider: ProviderId;
  /** Provider-native id (Open Library "OL123W", Google volume id, Hardcover numeric id as string). */
  externalId: string;
}

export interface RawAuthorRef {
  name: string;
  ref?: ProviderRef;
}

export interface RawSeriesRef {
  name: string;
  ref?: ProviderRef;
  /** Numeric position when known (1, 2, 2.5). */
  position?: number;
  isPrimary?: boolean;
}

export interface RawEdition {
  ref: ProviderRef;
  workRef?: ProviderRef;
  title?: string;
  format?: EditionFormat;
  isbn10?: string;
  isbn13?: string;
  publisher?: string;
  publishedDate?: string;
  pageCount?: number;
  audioDurationSec?: number;
  language?: string;
  coverUrl?: string;
}

/** A provider's view of a work, before merging. Every field is optional except ref/title. */
export interface RawWork {
  ref: ProviderRef;
  title: string;
  subtitle?: string;
  authors: RawAuthorRef[];
  description?: string;
  firstPublishedDate?: string;
  language?: string;
  genres?: string[];
  series?: RawSeriesRef[];
  coverUrl?: string;
  /** Page count of the provider's default/representative edition. */
  pageCount?: number;
  editions?: RawEdition[];
  isbns?: string[];
}

/** Lightweight search hit. */
export interface RawWorkHit {
  ref: ProviderRef;
  title: string;
  subtitle?: string;
  authors: RawAuthorRef[];
  coverUrl?: string;
  firstPublishedYear?: number;
  seriesName?: string;
  seriesPosition?: number;
  pageCount?: number;
  isbns?: string[];
  /** Readers' average, 0-5, and how many rated it (Hardcover). */
  rating?: number;
  ratingsCount?: number;
  /** The book's blurb, shortened. Only where a list shows it (series). */
  description?: string;
}

export interface RawAuthor {
  ref: ProviderRef;
  name: string;
  bio?: string;
  photoUrl?: string;
  photoCredit?: string;
  birthDate?: string;
  deathDate?: string;
  works?: RawWorkHit[];
}

export interface RawSeries {
  ref: ProviderRef;
  name: string;
  description?: string;
  /** The provider says every book is out. */
  isCompleted?: boolean;
  /** The series' main author. */
  author?: string;
  entries: Array<{
    work: RawWorkHit;
    position?: number;
    positionLabel?: string;
    isPrimary: boolean;
  }>;
}

export type ProviderErrorKind =
  "unavailable" | "rateLimited" | "notFound" | "unsupported" | "invalid";

export type ProviderResult<T> =
  | { ok: true; data: T; fetchedAt: Date }
  | { ok: false; error: ProviderErrorKind; message?: string };

/** `subject`: a genre, mood or trope ("Fantasy", "Enemies to lovers"). */
export type SearchField =
  "all" | "title" | "author" | "isbn" | "series" | "publisher" | "subject";

export interface SearchQuery {
  text: string;
  field: SearchField;
}

export interface Page {
  page: number;
  pageSize: number;
}

// ─── Normalized catalog records (persisted and returned to clients) ───

/** A field set by a Chapter admin, which no provider refresh overwrites. */
export const CHAPTER_SOURCE = "chapter" as const;

export interface FieldProvenance {
  provider: ProviderId | typeof CHAPTER_SOURCE;
  fetchedAt: string;
}

export interface CatalogAuthorRef {
  id: string | null;
  name: string;
}

export interface CatalogSeriesRef {
  seriesId: string | null;
  name: string;
  position: number | null;
  positionLabel: string | null;
  isPrimary: boolean;
}

/** A book's details in one edition's language. */
export interface EditionText {
  title: string;
  subtitle: string | null;
  description: string | null;
  descriptionRich: RichDocument | null;
}

export interface CatalogEdition {
  id: string;
  workId: string;
  format: EditionFormat;
  isbn10: string | null;
  isbn13: string | null;
  /** Amazon's id, on Audible and Kindle editions of Chapter's catalogue. */
  asin?: string | null;
  publisher: string | null;
  publishedDate: string | null;
  pageCount: number | null;
  audioDurationSec: number | null;
  language: string | null;
  coverUrl: string | null;
  providerIds: Partial<Record<ProviderId, string>>;
  /** On Chapter's books with a translation; absent: the work's. Never saved. */
  text?: EditionText;
  /** Who translated it, from Chapter's own books only. Never saved. */
  translators?: string[];
}

export interface CatalogWork {
  id: string;
  title: string;
  subtitle: string | null;
  authors: CatalogAuthorRef[];
  description: string | null;
  firstPublishedDate: string | null;
  language: string | null;
  genres: string[];
  series: CatalogSeriesRef[];
  coverUrl: string | null;
  pageCount: number | null;
  defaultEditionId: string | null;
  editions: CatalogEdition[];
  providerIds: Partial<Record<ProviderId, string>>;
  provenance: Record<string, FieldProvenance>;
  refreshedAt: string;
  /** Set when an admin merged this duplicate into another work. */
  mergedInto?: string;
  /** Added by a Chapter admin rather than found through a provider. */
  addedByAdmin?: boolean;
  /**
   * Only in answers to an admin, never saved. `own`: from Chapter's own
   * catalogue. `missing`: they use that one, but it doesn't have this book.
   */
  chapter?: "own" | "missing";
  /**
   * Chapter's book whose details these are, on a page for an admin who uses
   * that catalogue; [id] may be the existing catalogue's. Never saved.
   */
  chapterId?: string;
  /** On a part of a book of Chapter's catalogue: which. Never saved. */
  partNumber?: number;
  /**
   * When Chapter's book is also published in parts: the single volume and the
   * parts, in order, this one included. Never saved.
   */
  single?: BookVersion;
  parts?: BookVersion[];
  /**
   * On a collection of Chapter's catalogue: the books it holds, in order
   * (Bound and Unbound holds Bound and Unbound). Never saved.
   */
  contained?: BookVersion[];
  /** The collections of Chapter's catalogue holding this book. Never saved. */
  collectedIn?: BookVersion[];
  /**
   * The title in the original language ([language]), on Chapter's books with
   * a translation. Never saved.
   */
  originalTitle?: string;
  /** The formatted description, from Chapter's own books only. Never saved. */
  descriptionRich?: RichDocument | null;
}

/** A book published as one volume, or a part of it. */
export interface BookVersion {
  /** The id it opens by; may be the existing catalogue's. */
  workId: string;
  /** Its id in Chapter's catalogue: a shelf may have it under either. */
  chapterId: string;
  title: string;
  coverUrl: string | null;
  /** Null on the single volume. */
  number: number | null;
  hasEditions: boolean;
}

export interface WorkSummary {
  /** Internal id when the work is already in the catalog. */
  id: string | null;
  ref: ProviderRef;
  title: string;
  subtitle: string | null;
  authors: string[];
  coverUrl: string | null;
  firstPublishedYear: number | null;
  seriesName: string | null;
  seriesPosition: number | null;
  pageCount: number | null;
  /** The exact edition an ISBN search matched. */
  matchedEditionId?: string | null;
  /** Readers' average, 0-5, and how many rated it, when known. */
  rating?: number | null;
  ratingsCount?: number | null;
  /** Shortened blurb, in series lists only. */
  description?: string | null;
  /** On a part of a book of Chapter's catalogue: which. */
  partNumber?: number | null;
}

export interface CatalogAuthor {
  id: string;
  name: string;
  bio: string | null;
  /** The formatted bio, from Chapter's own authors only. Never saved. */
  bioRich?: RichDocument | null;
  photoUrl: string | null;
  photoCredit: string | null;
  birthDate: string | null;
  deathDate: string | null;
  works: WorkSummary[];
  providerIds: Partial<Record<ProviderId, string>>;
  refreshedAt: string;
}

export interface CatalogSeries {
  id: string;
  name: string;
  description: string | null;
  entries: Array<{
    work: WorkSummary;
    position: number | null;
    positionLabel: string | null;
    isPrimary: boolean;
    /** Its id in Chapter's catalogue, when it's from there. */
    chapterId?: string;
    /** On a part: the [chapterId] of the book it's a part of. */
    partOf?: string | null;
    partNumber?: number | null;
    /**
     * The [chapterId]s of books that collect this one: a reader with one of
     * them has this book too (Find Me holds Shadow Me and Reveal Me).
     */
    collectedIn?: string[];
    /** Their titles, in the same order, for "In Find Me". */
    collectedInTitles?: string[];
    /** False when only its parts, or only the single volume, can be had. */
    hasEditions?: boolean;
    /** Its editions, from Chapter's own series only: the chips under it. */
    editions?: Array<{
      id: string;
      format: EditionFormat;
      title: string;
      isbn13: string | null;
      isbn10: string | null;
      asin: string | null;
      coverUrl: string | null;
      publishedDate: string | null;
      language: string | null;
    }>;
  }>;
  primaryCount: number;
  /** Every book is out, as far as the provider knows; null when unknown. */
  isCompleted?: boolean | null;
  /** The series' main author, when the provider names one. */
  author?: string | null;
  /** Which version of the series query built `entries`; absent before v2. */
  entriesVersion?: number;
  providerIds: Partial<Record<ProviderId, string>>;
  refreshedAt: string;
  /** The formatted description, from Chapter's own series only. Never saved. */
  descriptionRich?: RichDocument | null;
  /** See [SimilarResponse.chapter]. Never saved. */
  chapter?: true;
}

export interface SearchResponse {
  results: WorkSummary[];
  page: number;
  hasMore: boolean;
  /** Provider that answered; null when served from an empty fallback. */
  provider: ProviderId | null;
  /** True when every provider failed. */
  degraded: boolean;
}

/** Books like one book, and what that book is about. */
export interface SimilarResponse {
  results: WorkSummary[];
  /** The book's tropes and genres, most used first. */
  themes: string[];
  /** Hardcover couldn't be asked: nothing to show, not "nothing similar". */
  degraded: boolean;
  /**
   * For an admin using Chapter's catalogue, which they edit: the app asks
   * again after minutes, not days.
   */
  chapter?: true;
}

export function refKey(ref: ProviderRef): string {
  return `${ref.provider}:${ref.externalId}`;
}
