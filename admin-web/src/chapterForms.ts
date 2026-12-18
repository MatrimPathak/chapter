import { isValidPublishedDate } from "./bookForm";
import { formatSeriesNumber } from "./ids";
import { ApiError } from "./api";
import type {
  Ambiguity,
  ChapterAuthor,
  ChapterBook,
  ChapterEdition,
  ChapterSeries,
  Contributor,
  ContributorRole,
  RichDocument,
} from "./types";
import { isEmptyDoc } from "./rich";

/**
 * The forms for Chapter's own catalogue (books, editions, authors, series),
 * as plain data. Adding sends every filled field; editing sends only what
 * changed, with emptied fields set to null (lists to []), the same rule as
 * the Hardcover-catalog form in bookForm.ts.
 */

export type FieldKind =
  "text" | "longtext" | "list" | "int" | "date" | "url" | "select";

export interface FieldSpec {
  key: string;
  label: string;
  kind: FieldKind;
  required?: boolean;
  hint?: string;
  /** For `select`: value → label. */
  options?: [string, string][];
  /** Name in the callable's fields, when it differs from [key]. */
  sendAs?: string;
}

export type Values = Record<string, string>;

export type Result =
  | { ok: true; fields: Record<string, unknown> }
  | { ok: false; error: string; field: string };

export const FORM_MESSAGES = {
  required: (label: string) => `${label} is needed.`,
  int: (label: string) => `${label} must be a whole number above 0.`,
  date: "Write the date as YYYY, YYYY-MM or YYYY-MM-DD.",
  url: "Links must start with https://",
  seriesNumber: "The series number must be a number, like 3 or 2.5.",
  seriesName: "Choose a series for that number, or empty the number.",
  audio: "Write the length like 10 h 5 min or 10:05.",
  translatedTitle: "An edition in another language needs its own title.",
  drive: (line: number) =>
    `Line ${line} isn't an audio file link. Use the file's "Anyone with the link" share link.`,
  driveTooMany: "An edition can have at most 300 audio files.",
} as const;

// ─── Field lists ───

export const FORMAT_OPTIONS: [string, string][] = [
  ["paperback", "Paperback"],
  ["hardcover", "Hardcover"],
  ["massMarket", "Mass market paperback"],
  ["ebook", "Ebook"],
  ["kindle", "Kindle"],
  ["epub", "EPUB"],
  ["audiobook", "Audiobook"],
  ["audible", "Audible"],
  ["other", "Other"],
];

/** Formats with a length in time instead of pages. */
export function isAudioFormat(format: string): boolean {
  return format === "audiobook" || format === "audible";
}

/**
 * Whether the cover at [url], shown for an edition of [format], is square,
 * as audiobook cover art is (print and ebook covers are 2:3). The app decides
 * the same way (coverIsSquare in app/lib/features/catalog/domain/
 * catalog_models.dart): a cover that belongs to one of the book's [editions]
 * takes that edition's shape, the book's own cover is a print cover, and with
 * no picture the shape follows [format]. Not by ASIN: Kindle has one too.
 */
export function coverIsSquare(
  editions: readonly { format?: string | null; coverUrl?: string | null }[],
  bookCover: string | null | undefined,
  format: string | null | undefined,
  url: string | null | undefined,
): boolean {
  const square = (f: string | null | undefined) => !!f && isAudioFormat(f);
  if (!url) return square(format);
  const owners = editions.filter((e) => e.coverUrl === url);
  if (owners.length > 0) {
    return square(
      owners.some((e) => e.format === format) ? format : owners[0]!.format,
    );
  }
  return url !== bookCover && square(format);
}

/** Formats sold by Amazon, which identifies them by ASIN, not ISBN. */
export function usesAsin(format: string): boolean {
  return format === "audible" || format === "kindle";
}

/**
 * Languages an edition can be in, as the ISO 639-1 codes the catalogue
 * stores. English first, then by name. An edition saved with another code
 * keeps it (the form adds it to the list).
 */
export const LANGUAGE_OPTIONS: [string, string][] = [
  ["", "Not set"],
  ["en", "English"],
  ...(
    [
      ["ar", "Arabic"],
      ["bn", "Bengali"],
      ["ca", "Catalan"],
      ["zh", "Chinese"],
      ["cs", "Czech"],
      ["da", "Danish"],
      ["nl", "Dutch"],
      ["fi", "Finnish"],
      ["fr", "French"],
      ["de", "German"],
      ["el", "Greek"],
      ["gu", "Gujarati"],
      ["he", "Hebrew"],
      ["hi", "Hindi"],
      ["hu", "Hungarian"],
      ["id", "Indonesian"],
      ["it", "Italian"],
      ["ja", "Japanese"],
      ["kn", "Kannada"],
      ["ko", "Korean"],
      ["ms", "Malay"],
      ["ml", "Malayalam"],
      ["mr", "Marathi"],
      ["no", "Norwegian"],
      ["fa", "Persian"],
      ["pl", "Polish"],
      ["pt", "Portuguese"],
      ["pa", "Punjabi"],
      ["ro", "Romanian"],
      ["ru", "Russian"],
      ["es", "Spanish"],
      ["sw", "Swahili"],
      ["sv", "Swedish"],
      ["ta", "Tamil"],
      ["te", "Telugu"],
      ["th", "Thai"],
      ["tr", "Turkish"],
      ["uk", "Ukrainian"],
      ["ur", "Urdu"],
      ["vi", "Vietnamese"],
    ] as [string, string][]
  ).sort((a, b) => a[1].localeCompare(b[1])),
];

/** "English" for "en"; other codes as they are. */
export function languageLabel(code: string): string {
  return LANGUAGE_OPTIONS.find(([v]) => v === code)?.[1] ?? code;
}

export const BOOK_FIELDS: FieldSpec[] = [
  { key: "title", label: "Title", kind: "text", required: true },
  { key: "subtitle", label: "Subtitle", kind: "text" },
  {
    key: "language",
    label: "Original language",
    kind: "select",
    options: LANGUAGE_OPTIONS,
    hint: "The book's title, subtitle and description are in this language. Not set: Edition 1's.",
  },
  {
    key: "firstPublishedDate",
    label: "First published",
    kind: "date",
    hint: "The original's: YYYY, YYYY-MM or YYYY-MM-DD",
  },
  {
    key: "coverUrl",
    label: "Cover image link",
    kind: "url",
    hint: "https://… Editions without their own cover use this one.",
  },
];

export const EDITION_FIELDS: FieldSpec[] = [
  { key: "title", label: "Edition title", kind: "text" },
  { key: "subtitle", label: "Edition subtitle", kind: "text" },
  { key: "format", label: "Format", kind: "select", options: FORMAT_OPTIONS },
  {
    key: "asin",
    label: "ASIN",
    kind: "text",
    hint: "The 10-character code in the book's Amazon or Audible link",
  },
  { key: "isbn", label: "ISBN", kind: "text", hint: "ISBN-10 or ISBN-13" },
  { key: "publisher", label: "Publisher", kind: "text" },
  {
    key: "publishedDate",
    label: "Published",
    kind: "date",
    hint: "YYYY, YYYY-MM or YYYY-MM-DD",
  },
  { key: "pageCount", label: "Pages", kind: "int" },
  {
    key: "language",
    label: "Language",
    kind: "select",
    options: LANGUAGE_OPTIONS,
  },
  {
    key: "coverUrl",
    label: "Cover image link",
    kind: "url",
    hint: "https://…",
  },
];

/** Audio editions have this instead of pages; sent as `audioDurationSec`. */
export const LENGTH_FIELD: FieldSpec = {
  key: "audioLength",
  label: "Length",
  kind: "text",
  hint: "Like 10 h 5 min or 10:05",
};

/**
 * Audio editions: Google Drive share links to the audio, one per line, in
 * playing order; sent as `driveFileIds`. Prologue streams them.
 */
export const DRIVE_FIELD: FieldSpec = {
  key: "driveLinks",
  label: "Audio files",
  kind: "longtext",
  hint: 'One "Anyone with the link" share link per line, in playing order. Prologue streams these. Each file can be on one book only, and a saved link is shown in a standard form.',
};

/** People besides the author, per edition; each list becomes `contributors`. */
export const CONTRIBUTOR_FIELDS: (FieldSpec & { role: ContributorRole })[] = [
  {
    key: "narrators",
    label: "Narrators",
    kind: "list",
    role: "narrator",
    hint: "Separate with commas.",
  },
  {
    key: "illustrators",
    label: "Illustrators",
    kind: "list",
    role: "illustrator",
  },
  {
    key: "translators",
    label: "Translators",
    kind: "list",
    role: "translator",
  },
];

export const AUTHOR_FIELDS: FieldSpec[] = [
  { key: "name", label: "Name", kind: "text", required: true },
  {
    key: "disambiguation",
    label: "Tells them apart",
    kind: "text",
    hint: "Only needed when two authors share a name, e.g. the historian.",
  },
  { key: "photoUrl", label: "Photo link", kind: "url", hint: "https://…" },
  {
    key: "photoCredit",
    label: "Photo credit",
    kind: "text",
    hint: "Who took or owns the photo",
  },
  {
    key: "birthDate",
    label: "Born",
    kind: "date",
    hint: "YYYY, YYYY-MM or YYYY-MM-DD",
  },
  {
    key: "deathDate",
    label: "Died",
    kind: "date",
    hint: "YYYY, YYYY-MM or YYYY-MM-DD",
  },
];

export const SERIES_FIELDS: FieldSpec[] = [
  { key: "name", label: "Name", kind: "text", required: true },
  {
    key: "isCompleted",
    label: "Every book is out",
    kind: "select",
    options: [
      ["", "Don't know"],
      ["yes", "Yes, it's complete"],
      ["no", "No, more to come"],
    ],
  },
  {
    key: "plannedCount",
    label: "Main books planned",
    kind: "int",
    hint: "In all, counting those not out yet",
  },
];

// ─── Opening values ───

const s = (v: string | number | null | undefined) =>
  v === null || v === undefined ? "" : String(v);

export function bookValues(book: ChapterBook | null): Values {
  return {
    title: s(book?.title),
    subtitle: s(book?.subtitle),
    language: s(book?.language),
    firstPublishedDate: s(book?.firstPublishedDate),
    coverUrl: s(book?.coverUrl),
    defaultEditionId: s(book?.defaultEditionId),
  };
}

export function editionValues(e: ChapterEdition | null): Values {
  return {
    title: s(e?.title),
    subtitle: s(e?.subtitle),
    format: e?.format ?? "paperback",
    asin: s(e?.asin),
    isbn: s(e?.isbn13 ?? e?.isbn10),
    publisher: s(e?.publisher),
    publishedDate: s(e?.publishedDate),
    pageCount: s(e?.pageCount),
    language: s(e?.language),
    coverUrl: s(e?.coverUrl),
    audioLength: formatDuration(e?.audioDurationSec),
    driveLinks: (e?.driveFileIds ?? []).map(driveLink).join("\n"),
    ...Object.fromEntries(
      CONTRIBUTOR_FIELDS.map((f) => [
        f.key,
        (e?.contributors ?? [])
          .filter((c) => c.role === f.role)
          .map((c) => c.name)
          .join(", "),
      ]),
    ),
  };
}

export function authorValues(a: ChapterAuthor | null): Values {
  return {
    name: s(a?.name),
    disambiguation: s(a?.disambiguation),
    photoUrl: s(a?.photoUrl),
    photoCredit: s(a?.photoCredit),
    birthDate: s(a?.birthDate),
    deathDate: s(a?.deathDate),
  };
}

/** "Every book is out" as the form's select writes it. */
export function completedValue(v: boolean | null | undefined): string {
  if (v === true) return "yes";
  if (v === false) return "no";
  return "";
}

/** The select's "yes", "no" or "" (don't know) as stored. */
export function completedFrom(v: unknown): boolean | null {
  if (v === "yes") return true;
  if (v === "no") return false;
  return null;
}

export function seriesValues(x: ChapterSeries | null): Values {
  return {
    name: s(x?.name),
    isCompleted: completedValue(x?.isCompleted),
    plannedCount: s(x?.plannedCount),
  };
}

// ─── Building the callable's fields ───

function list(v: string): string[] {
  return v
    .split(",")
    .map((p) => p.trim())
    .filter((p) => p.length > 0);
}

/** The value a field sends, or an error message. */
function parse(
  spec: FieldSpec,
  text: string,
): { value: unknown } | { error: string } {
  const v = text.trim();
  if (spec.required && !v) return { error: FORM_MESSAGES.required(spec.label) };
  switch (spec.kind) {
    case "list":
      return { value: list(v) };
    case "int":
      if (!v) return { value: null };
      if (!/^\d+$/.test(v) || Number(v) < 1)
        return { error: FORM_MESSAGES.int(spec.label) };
      return { value: Number(v) };
    case "date":
      if (v && !isValidPublishedDate(v)) return { error: FORM_MESSAGES.date };
      return { value: v || null };
    case "url":
      if (v && !v.startsWith("https://")) return { error: FORM_MESSAGES.url };
      return { value: v || null };
    default:
      return { value: v || null };
  }
}

const isEmpty = (v: unknown) =>
  v === null || (Array.isArray(v) && v.length === 0);

/**
 * The fields to send for [specs]: every filled one when adding ([isNew]),
 * otherwise those that changed from [initial] (emptied ones as null or []).
 */
export function buildFields(
  specs: FieldSpec[],
  values: Values,
  initial: Values,
  isNew: boolean,
): Result {
  const fields: Record<string, unknown> = {};
  for (const spec of specs) {
    const parsed = parse(spec, values[spec.key] ?? "");
    if ("error" in parsed)
      return { ok: false, error: parsed.error, field: spec.key };
    const changed =
      (values[spec.key] ?? "").trim() !== (initial[spec.key] ?? "").trim();
    if (isNew ? isEmpty(parsed.value) : !changed) continue;
    fields[spec.sendAs ?? spec.key] = parsed.value;
  }
  return { ok: true, fields };
}

/** One series a book is in, as the form holds it. */
export interface SeriesRow {
  /** The series picked; absent until one is. */
  seriesId?: string;
  name: string;
  position: string;
  /** "auto": whole numbers are main books; "main"; "extra" (novella, companion). */
  role: "auto" | "main" | "extra";
}

export function seriesRows(book: ChapterBook | null): SeriesRow[] {
  return (book?.series ?? []).map((x) => ({
    ...(x.seriesId ? { seriesId: x.seriesId } : {}),
    name: x.name,
    position: formatSeriesNumber(x.position),
    role: x.isPrimary ? "main" : "extra",
  }));
}

/**
 * One row as the book's series link; null for an empty row, or the message
 * for a row that can't be saved.
 */
function seriesLink(row: SeriesRow): Record<string, unknown> | null | string {
  const pos = row.position.trim();
  if (!row.seriesId) return pos ? FORM_MESSAGES.seriesName : null;
  const position = pos ? Number(pos) : null;
  if (position !== null && (!Number.isFinite(position) || position < 0))
    return FORM_MESSAGES.seriesNumber;
  const link: Record<string, unknown> = {
    name: row.name.trim(),
    seriesId: row.seriesId,
    position,
  };
  if (row.role !== "auto") link.isPrimary = row.role === "main";
  return link;
}

/** The `series` field, or null when it didn't change (or, adding, is empty). */
export function buildSeries(
  rows: SeriesRow[],
  initial: SeriesRow[],
  isNew: boolean,
):
  | { ok: true; series: Record<string, unknown>[] | null }
  | { ok: false; error: string; index: number } {
  const out: Record<string, unknown>[] = [];
  for (const [index, row] of rows.entries()) {
    const link = seriesLink(row);
    if (typeof link === "string") return { ok: false, error: link, index };
    if (link) out.push(link);
  }
  const key = (r: SeriesRow[]) =>
    JSON.stringify(
      r
        .filter((x) => x.seriesId)
        .map((x) => [x.seriesId, x.position.trim(), x.role]),
    );
  if (isNew) return { ok: true, series: out.length ? out : null };
  return { ok: true, series: key(rows) === key(initial) ? null : out };
}

/** The `authors` field: each picked author by id. */
export function buildAuthors(
  picked: { id: string; name: string }[],
): { name: string; id: string }[] {
  return picked.map((p) => ({ name: p.name, id: p.id }));
}

/** Whether two lists hold the same things in the same order. */
export function sameList<T>(a: readonly T[], b: readonly T[]): boolean {
  return JSON.stringify(a) === JSON.stringify(b);
}

/**
 * A rich-text field to send: [doc] (null when it has no text) when adding
 * and it has text, or when editing and it differs from [before]; otherwise
 * undefined (leave it).
 */
export function richField(
  doc: RichDocument,
  before: RichDocument,
  isNew: boolean,
): RichDocument | null | undefined {
  const value = isEmptyDoc(doc) ? null : doc;
  if (isNew) return value ?? undefined;
  const was = isEmptyDoc(before) ? null : before;
  return JSON.stringify(value) === JSON.stringify(was) ? undefined : value;
}

/**
 * The audiobook length in seconds from how people write it: "10 h 5 min",
 * "10 hrs and 5 mins" (as Audible does), "45 min" or "10:05"; null when empty.
 * A bare number is refused: it could be hours or minutes.
 */
export function audioSeconds(
  text: string,
): { ok: true; value: number | null } | { ok: false } {
  // Units shortened to "h" and "m", so "10 hrs and 5 mins" reads "10h 5m".
  const t = text
    .trim()
    .toLowerCase()
    .replace(/[\s,]+/g, " ")
    .replace(" and ", " ")
    .replace(/(\d) ?(?:hours?|hrs?|h)(?![a-z])/, "$1h")
    .replace(/(\d) ?(?:minutes?|mins?|m)$/, "$1m");
  if (!t) return { ok: true, value: null };
  const m =
    /^(\d+):([0-5]\d)(?::([0-5]\d))?$/.exec(t) ??
    /^(?:(\d+)h)? ?(?:(\d+)m)?$/.exec(t);
  if (!m) return { ok: false };
  const n = (x: string | undefined) => Number(x ?? 0);
  const total = n(m[1]) * 3600 + n(m[2]) * 60 + n(m[3]);
  return total >= 60 ? { ok: true, value: total } : { ok: false };
}

/**
 * An edition's fields: the spec'd ones plus its audiobook length. For a new
 * edition every filled field; for an edit only what changed.
 */
export function buildEdition(
  values: Values,
  initial: Values,
  isNew: boolean,
): Result {
  const base = buildFields(EDITION_FIELDS, values, initial, isNew);
  if (!base.ok) return base;
  const audio = audioSeconds(values.audioLength ?? "");
  if (!audio.ok)
    return { ok: false, error: FORM_MESSAGES.audio, field: LENGTH_FIELD.key };
  const before = audioSeconds(initial.audioLength ?? "");
  const was = before.ok ? before.value : null;
  if (isNew ? audio.value !== null : audio.value !== was)
    base.fields.audioDurationSec = audio.value;
  const drive = driveFileIds(values.driveLinks ?? "");
  if (!drive.ok)
    return { ok: false, error: drive.error, field: DRIVE_FIELD.key };
  const driveBefore = driveFileIds(initial.driveLinks ?? "");
  const driveWas = driveBefore.ok ? driveBefore.value : [];
  if (isNew ? drive.value.length > 0 : !sameList(drive.value, driveWas))
    base.fields.driveFileIds = drive.value;
  const people = (v: Values): Contributor[] =>
    CONTRIBUTOR_FIELDS.flatMap((f) =>
      list(v[f.key] ?? "").map((name) => ({ name, role: f.role })),
    );
  const now = people(values);
  if (
    isNew
      ? now.length > 0
      : JSON.stringify(now) !== JSON.stringify(people(initial))
  )
    base.fields.contributors = now;
  // A new edition always says its format.
  if (isNew) base.fields.format = values.format || "paperback";
  return base;
}

/**
 * Whether an edition in [language] is a translation of a book first
 * published in [original]: both known and different. Only then do the forms
 * (here and in the app) ask for translators, and for its own title.
 */
export function isTranslation(language: string, original: string): boolean {
  const a = language.trim().toLowerCase();
  const b = original.trim().toLowerCase();
  return a !== "" && b !== "" && a !== b;
}

/** Lower-case and single-spaced, to match a typed name to a pick. */
export function nameKey(name: string): string {
  return name.trim().toLowerCase().replace(/\s+/g, " ");
}

/** The choices in [error], when the server asks which author or series was meant. */
export function ambiguityOf(error: unknown): Ambiguity | null {
  if (!(error instanceof ApiError)) return null;
  const a = (error.details as { ambiguous?: Ambiguity } | null | undefined)
    ?.ambiguous;
  return a && Array.isArray(a.choices) && a.choices.length > 0 ? a : null;
}

/** The series form's fields, with "yes"/"no"/"" as true/false/null. */
export function buildSeriesFields(
  values: Values,
  initial: Values,
  isNew: boolean,
): Result {
  const r = buildFields(SERIES_FIELDS, values, initial, isNew);
  if (!r.ok) return r;
  if ("isCompleted" in r.fields) {
    r.fields.isCompleted = completedFrom(r.fields.isCompleted);
  }
  return r;
}

/** A Drive file id: letters, digits, `-` and `_` (as the server checks). */
const DRIVE_ID = /^[A-Za-z0-9_-]{25,100}$/;

/**
 * The file id in a Google Drive link: a share link
 * (drive.google.com/file/d/<id>/view), an `open?id=` or `uc?id=` link, a
 * drive.usercontent.google.com download link, or the bare id. Null when it
 * is none of those (a folder link included).
 */
export function driveFileId(text: string): string | null {
  const t = text.trim();
  if (DRIVE_ID.test(t)) return t;
  let url: URL;
  try {
    url = new URL(t);
  } catch {
    return null;
  }
  const host = url.hostname.toLowerCase();
  if (host !== "drive.google.com" && host !== "drive.usercontent.google.com")
    return null;
  const id =
    /\/file\/(?:u\/\d+\/)?d\/([^/]+)/.exec(url.pathname)?.[1] ??
    url.searchParams.get("id");
  return id && DRIVE_ID.test(id) ? id : null;
}

/** The share link Drive gives for file [id]. */
export function driveLink(id: string): string {
  return `https://drive.google.com/file/d/${id}/view`;
}

/**
 * The Drive file ids in [text], one link per line (blank lines skipped,
 * repeats once), or the first line that isn't a Drive file link.
 */
export function driveFileIds(
  text: string,
): { ok: true; value: string[] } | { ok: false; error: string } {
  const ids: string[] = [];
  const lines = text.split(/\r?\n/);
  for (const [i, line] of lines.entries()) {
    if (!line.trim()) continue;
    const id = driveFileId(line);
    if (!id) return { ok: false, error: FORM_MESSAGES.drive(i + 1) };
    if (!ids.includes(id)) ids.push(id);
  }
  if (ids.length > 300) return { ok: false, error: FORM_MESSAGES.driveTooMany };
  return { ok: true, value: ids };
}

/** "10 h 5 min", "45 min", or "" for an audiobook length in seconds. */
export function formatDuration(secs: number | null | undefined): string {
  if (!secs) return "";
  const minutes = Math.round(secs / 60);
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  if (h === 0) return `${m} min`;
  return m === 0 ? `${h} h` : `${h} h ${m} min`;
}

export function formatLabel(format: string): string {
  return FORMAT_OPTIONS.find(([v]) => v === format)?.[1] ?? format;
}
