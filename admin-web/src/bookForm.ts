import { formatSeriesNumber } from "./ids";
import type { CatalogWork } from "./types";

/**
 * The Add / Edit book form, as plain data, and the `fields` object it sends to
 * `adminUpsertWork`. Same rules as the app's admin form
 * (app/lib/features/admin/presentation/admin_screens.dart): a new book sends
 * every filled field; an edit sends only what changed and clears what was
 * emptied.
 */

export const TEXT_FIELDS = [
  "title",
  "subtitle",
  "authors",
  "seriesName",
  "seriesPosition",
  "pageCount",
  "firstPublishedDate",
  "language",
  "genres",
  "coverUrl",
  "description",
  "isbn",
  "publisher",
] as const;
export type TextField = (typeof TEXT_FIELDS)[number];

export type FormValues = Record<TextField, string> & { format: string };

/** The fields a book starts with: blank for a new book, its details to edit. */
export function initialValues(work: CatalogWork | null): FormValues {
  const series =
    work?.series.find((s) => s.isPrimary) ?? work?.series[0] ?? null;
  return {
    title: work?.title ?? "",
    subtitle: work?.subtitle ?? "",
    authors: work?.authors.map((a) => a.name).join(", ") ?? "",
    seriesName: series?.name ?? "",
    seriesPosition: formatSeriesNumber(series?.position),
    pageCount: work?.pageCount?.toString() ?? "",
    firstPublishedDate: work?.firstPublishedDate ?? "",
    language: work?.language ?? "",
    genres: work?.genres.join(", ") ?? "",
    coverUrl: work?.coverUrl ?? "",
    description: work?.description ?? "",
    // An edit can add an edition; it never shows the existing ones here.
    isbn: "",
    publisher: "",
    format: "paperback",
  };
}

export const MESSAGES = {
  titleNeeded: "A title is needed.",
  invalidPages: "Pages must be a whole number above 0.",
  invalidSeriesNumber: "The series number must be a number, like 3 or 2.5.",
  invalidDate: "Write the date as YYYY, YYYY-MM or YYYY-MM-DD.",
  invalidCover: "The cover link must start with https://",
} as const;

export type FieldsResult =
  | { ok: true; fields: Record<string, unknown> }
  | { ok: false; error: string; field: TextField };

const DATE = /^\d{4}(-\d{2}(-\d{2})?)?$/;

function list(v: string): string[] {
  return v
    .split(",")
    .map((p) => p.trim())
    .filter((p) => p.length > 0);
}

/**
 * Checks [values] and builds the callable's `fields`. [initial] is what the
 * form opened with; `isNew` when adding a book.
 */
export function buildFields(
  values: FormValues,
  initial: FormValues,
  isNew: boolean,
): FieldsResult {
  const v = (f: TextField) => values[f].trim();
  const changed = (f: TextField) => v(f) !== initial[f].trim();
  const use = (f: TextField) => (isNew ? v(f).length > 0 : changed(f));
  const clear = new Set<string>();
  if (!isNew) {
    for (const f of [
      "subtitle",
      "description",
      "firstPublishedDate",
      "language",
      "coverUrl",
    ] as const) {
      if (changed(f) && v(f).length === 0) clear.add(f);
    }
  }

  if (v("title").length === 0)
    return { ok: false, error: MESSAGES.titleNeeded, field: "title" };

  const pages = v("pageCount");
  const pageCount = pages.length === 0 ? null : Number(pages);
  if (
    pageCount !== null &&
    (!/^\d+$/.test(pages) || !Number.isInteger(pageCount) || pageCount < 1)
  )
    return { ok: false, error: MESSAGES.invalidPages, field: "pageCount" };
  if (!isNew && changed("pageCount") && pages.length === 0)
    clear.add("pageCount");

  const position = v("seriesPosition");
  const seriesPosition = position.length === 0 ? null : Number(position);
  if (
    seriesPosition !== null &&
    (!Number.isFinite(seriesPosition) || seriesPosition < 0)
  )
    return {
      ok: false,
      error: MESSAGES.invalidSeriesNumber,
      field: "seriesPosition",
    };

  const date = v("firstPublishedDate");
  if (date.length > 0 && !DATE.test(date))
    return {
      ok: false,
      error: MESSAGES.invalidDate,
      field: "firstPublishedDate",
    };

  const cover = v("coverUrl");
  if (cover.length > 0 && !cover.startsWith("https://"))
    return { ok: false, error: MESSAGES.invalidCover, field: "coverUrl" };

  const seriesChanged = use("seriesName") || use("seriesPosition");
  if (!isNew && seriesChanged && v("seriesName").length === 0)
    clear.add("series");

  const fields: Record<string, unknown> = {};
  const put = (f: TextField) => {
    if (use(f) && v(f).length > 0) fields[f] = v(f);
  };
  if (use("title")) fields.title = v("title");
  put("subtitle");
  if (use("authors")) fields.authors = list(v("authors"));
  put("description");
  put("firstPublishedDate");
  put("language");
  if (use("genres")) fields.genres = list(v("genres"));
  if (seriesChanged && v("seriesName").length > 0)
    fields.series = { name: v("seriesName"), position: seriesPosition };
  put("coverUrl");
  if (use("pageCount") && pageCount !== null) fields.pageCount = pageCount;
  if (v("isbn").length > 0) {
    fields.isbn = v("isbn");
    fields.format = values.format;
  }
  if (v("publisher").length > 0) fields.publisher = v("publisher");
  for (const f of clear) fields[f] = null;
  return { ok: true, fields };
}

/** True when an edit would send nothing. */
export function isEmptyEdit(fields: Record<string, unknown>): boolean {
  return Object.keys(fields).length === 0;
}
