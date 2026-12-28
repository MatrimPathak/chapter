/**
 * The shapes the admin and catalog callables send back. Mirrors
 * functions/src/catalog/types.ts and functions/src/admin/service.ts; only the
 * fields this site reads are listed.
 */

export type ReportKind =
  "wrongDetails" | "wrongSeries" | "wrongCover" | "duplicate" | "other";
export type ReportStatus = "open" | "resolved" | "dismissed";

export interface CatalogReport {
  id: string;
  workId: string;
  workTitle: string;
  kind: ReportKind;
  message: string;
  uid: string;
  status: ReportStatus;
  createdAt: string;
  resolvedAt: string | null;
  resolvedBy: string | null;
}

export interface AdminStats {
  users: number;
  catalogWorks: number;
  addedByAdmin: number;
  /** Chapter's own catalogue (apart from the Hardcover catalog). */
  chapterBooks?: number;
  chapterAuthors?: number;
  chapterSeries?: number;
  openReports: number;
  /** The last 7 days, today included. */
  isbnLookups: number;
  searches: number;
  providerFailures: number;
}

export type ProviderId = "hardcover" | "openLibrary" | "googleBooks";

export interface ProviderRef {
  provider: ProviderId;
  externalId: string;
}

export const FORMATS = [
  "paperback",
  "hardcover",
  "ebook",
  "audiobook",
  "other",
] as const;
export type EditionFormat =
  (typeof FORMATS)[number] | "massMarket" | "kindle" | "epub" | "audible";

export interface CatalogEdition {
  id: string;
  format: EditionFormat;
  isbn13: string | null;
  isbn10: string | null;
  publisher: string | null;
  pageCount: number | null;
}

export interface CatalogSeriesRef {
  seriesId: string | null;
  name: string;
  position: number | null;
  isPrimary: boolean;
}

export interface CatalogWork {
  id: string;
  title: string;
  subtitle: string | null;
  authors: { id: string | null; name: string }[];
  description: string | null;
  firstPublishedDate: string | null;
  language: string | null;
  genres: string[];
  series: CatalogSeriesRef[];
  coverUrl: string | null;
  pageCount: number | null;
  editions: CatalogEdition[];
  mergedInto?: string;
  addedByAdmin?: boolean;
}

// ─── Chapter's own catalogue (functions/src/chapterCatalog) ───

interface Stamped {
  createdAt: string;
  createdBy: string;
  updatedAt: string;
  updatedBy: string;
}

/** Rich text as the server keeps it (functions/src/chapterCatalog/rich.ts). */
export type RichInline =
  | {
      text: string;
      bold?: true;
      italic?: true;
      underline?: true;
      strike?: true;
      link?: string;
    }
  | { br: true };
export type RichAlign = "left" | "center" | "right" | "justify";
export type RichBlock =
  | {
      type: "paragraph" | "heading2" | "heading3" | "quote";
      align?: RichAlign;
      content: RichInline[];
    }
  | { type: "bulletList" | "orderedList"; items: { content: RichInline[] }[] }
  | { type: "rule" };
export type RichDocument = RichBlock[];

export type ContributorRole = "narrator" | "illustrator" | "translator";

export interface Contributor {
  name: string;
  role: ContributorRole;
}

export interface ChapterEdition extends CatalogEdition {
  /** Amazon's id, on Audible and Kindle editions. */
  asin?: string | null;
  /** Google Drive file ids of an audio edition's audio, in playing order. */
  driveFileIds?: string[];
  /** Narrators, illustrators and translators; absent on older editions. */
  contributors?: Contributor[];
  /** This edition's own; null = the book's. */
  title?: string | null;
  subtitle?: string | null;
  description?: string | null;
  descriptionRich?: RichDocument | null;
  publishedDate: string | null;
  audioDurationSec: number | null;
  language: string | null;
  coverUrl: string | null;
}

export interface ChapterSeriesLink extends CatalogSeriesRef {
  positionLabel: string | null;
}

export interface ChapterBook
  extends Omit<CatalogWork, "editions" | "series">, Stamped {
  editions: ChapterEdition[];
  series: ChapterSeriesLink[];
  defaultEditionId: string | null;
  descriptionRich?: RichDocument | null;
  tropes?: string[];
  moods?: string[];
  /** On a part: the single volume, and what it shows without its own. */
  partOf?: {
    bookId: string;
    number: number;
    title: string;
    coverUrl: string | null;
    description: string | null;
    descriptionRich?: RichDocument | null;
  } | null;
  /** This book's parts, in order; only when the book was opened. */
  parts?: ChapterBookSummary[];
  /** The ids of the books this one collects (Find Me: Shadow Me, Reveal Me). */
  contains?: string[];
  /** Those books, in order; only when the book was opened. */
  contained?: ChapterBookSummary[];
}

export interface ChapterAuthor extends Stamped {
  id: string;
  name: string;
  /** Tells two authors of the same name apart. */
  disambiguation?: string | null;
  bio: string | null;
  bioRich?: RichDocument | null;
  photoUrl: string | null;
  photoCredit: string | null;
  birthDate: string | null;
  deathDate: string | null;
}

export interface ChapterSeries extends Stamped {
  id: string;
  name: string;
  description: string | null;
  descriptionRich?: RichDocument | null;
  isCompleted: boolean | null;
  plannedCount: number | null;
}

/** A book in an author's or series' list. */
export interface ChapterBookSummary {
  id: string;
  title: string;
  subtitle: string | null;
  authors: string[];
  coverUrl: string | null;
  firstPublishedYear: number | null;
  seriesName: string | null;
  seriesPosition: number | null;
  pageCount: number | null;
  /** On a part: the single volume's id, and which part. */
  partOf?: string | null;
  partNumber?: number | null;
  editionCount?: number;
}

export interface ChapterAuthorPage {
  author: ChapterAuthor;
  books: ChapterBookSummary[];
}

/** An edition in a list: what its chip and hover card show. */
export interface EditionSummary {
  id: string;
  format: string;
  title: string;
  isbn13: string | null;
  isbn10: string | null;
  asin: string | null;
  coverUrl: string | null;
  publishedDate: string | null;
  language: string | null;
}

export interface ChapterSeriesPage {
  series: ChapterSeries;
  entries: {
    book: ChapterBookSummary;
    position: number | null;
    positionLabel: string | null;
    isPrimary: boolean;
    /** The titles of the books that collect this one (Find Me). */
    collectedInTitles?: string[];
    /** Its editions, in the book's order. */
    editions?: EditionSummary[];
  }[];
  primaryCount: number;
  author: string | null;
}

export type ChapterKind = "books" | "authors" | "series";

/** One of several authors or series sharing a typed name. */
export interface NameChoice {
  id: string;
  name: string;
  detail: string | null;
  bookCount: number;
}

/** The server couldn't tell which author or series a typed name meant. */
export interface Ambiguity {
  field: "authors" | "series";
  name: string;
  choices: NameChoice[];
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
}

export interface SearchResponse {
  results: WorkSummary[];
  page: number;
  hasMore: boolean;
  degraded: boolean;
}

export type SearchField =
  "all" | "title" | "author" | "isbn" | "series" | "publisher" | "subject";
