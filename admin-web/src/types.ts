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
