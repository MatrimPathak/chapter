import { formatSeriesNumber } from "./ids";
import { languageCode } from "./languages";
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
    // As a 2-letter code, so it matches the list ("eng" is "en").
    language: languageCode(work?.language),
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

const DATE = /^(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?$/;

/**
 * YYYY, YYYY-MM or YYYY-MM-DD, and a real calendar date: month 1 to 12, and a
 * day that exists in that month (29 February only in leap years).
 */
export function isValidPublishedDate(text: string): boolean {
  const m = DATE.exec(text);
  if (!m) return false;
  if (m[2] === undefined) return true;
  const year = Number(m[1]);
  const month = Number(m[2]);
  if (month < 1 || month > 12) return false;
  if (m[3] === undefined) return true;
  const day = Number(m[3]);
  // Day 0 of the next month is the last day of this one.
  const daysInMonth = new Date(Date.UTC(year, month, 0)).getUTCDate();
  return day >= 1 && day <= daysInMonth;
}

function list(v: string): string[] {
  return v
    .split(",")
    .map((p) => p.trim())
    .filter((p) => p.length > 0);
}

type Parsed = { pageCount: number | null; seriesPosition: number | null };

/** The first invalid field, or the parsed numbers when everything is valid. */
function validate(
  v: (f: TextField) => string,
): { ok: false; error: string; field: TextField } | ({ ok: true } & Parsed) {
  if (v("title").length === 0)
    return { ok: false, error: MESSAGES.titleNeeded, field: "title" };
  const pages = v("pageCount");
  const pageCount = pages.length === 0 ? null : Number(pages);
  if (pageCount !== null && (!/^\d+$/.test(pages) || pageCount < 1))
    return { ok: false, error: MESSAGES.invalidPages, field: "pageCount" };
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
  if (date.length > 0 && !isValidPublishedDate(date))
    return {
      ok: false,
      error: MESSAGES.invalidDate,
      field: "firstPublishedDate",
    };
  const cover = v("coverUrl");
  if (cover.length > 0 && !cover.startsWith("https://"))
    return { ok: false, error: MESSAGES.invalidCover, field: "coverUrl" };
  return { ok: true, pageCount, seriesPosition };
}

const CLEARABLE = [
  "subtitle",
  "description",
  "firstPublishedDate",
  "language",
  "coverUrl",
  "pageCount",
] as const;

/** Text fields copied as they are when used and not empty. */
const PLAIN = [
  "title",
  "subtitle",
  "description",
  "firstPublishedDate",
  "language",
  "coverUrl",
] as const;

/** Reads the form: trimmed values, what changed, and what to send. */
interface Reader {
  v(f: TextField): string;
  changed(f: TextField): boolean;
  use(f: TextField): boolean;
}

/** The fields to set: every filled one when adding, changed ones when editing. */
function setFields(
  r: Reader,
  format: string,
  parsed: Parsed,
): Record<string, unknown> {
  const fields: Record<string, unknown> = {};
  for (const f of PLAIN) {
    if (r.use(f) && r.v(f).length > 0) fields[f] = r.v(f);
  }
  if (r.use("authors")) fields.authors = list(r.v("authors"));
  if (r.use("genres")) fields.genres = list(r.v("genres"));
  if (seriesChanged(r) && r.v("seriesName").length > 0) {
    fields.series = {
      name: r.v("seriesName"),
      position: parsed.seriesPosition,
    };
  }
  if (r.use("pageCount") && parsed.pageCount !== null) {
    fields.pageCount = parsed.pageCount;
  }
  if (r.v("isbn").length > 0) {
    fields.isbn = r.v("isbn");
    fields.format = format;
  }
  if (r.v("publisher").length > 0) fields.publisher = r.v("publisher");
  return fields;
}

/** For an edit: the fields that were emptied, set to null to clear them. */
function clearedFields(r: Reader): Record<string, null> {
  const cleared: Record<string, null> = {};
  for (const f of CLEARABLE) {
    if (r.changed(f) && r.v(f).length === 0) cleared[f] = null;
  }
  if (seriesChanged(r) && r.v("seriesName").length === 0) cleared.series = null;
  return cleared;
}

function seriesChanged(r: Reader): boolean {
  return r.use("seriesName") || r.use("seriesPosition");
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
  const r: Reader = {
    v,
    changed,
    use: (f) => (isNew ? v(f).length > 0 : changed(f)),
  };
  const checked = validate(v);
  if (!checked.ok) return checked;
  const fields = setFields(r, values.format, checked);
  return {
    ok: true,
    fields: isNew ? fields : { ...fields, ...clearedFields(r) },
  };
}

/** True when an edit would send nothing. */
export function isEmptyEdit(fields: Record<string, unknown>): boolean {
  return Object.keys(fields).length === 0;
}
