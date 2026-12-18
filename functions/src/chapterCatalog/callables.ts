import { onCall, type CallableRequest } from "firebase-functions/v2/https";
import { z } from "zod";

import { handle, options, requireAdmin } from "../admin/callables";
import { parseInput } from "../catalog/callables";
import { DRIVE_FILE_ID, MAX_DRIVE_FILES } from "./drive";
import { chapterCatalog } from "./instance";
import { RichDoc } from "./rich";
import { CONTRIBUTOR_ROLES } from "./store";

// ─── Input schemas ───

const internalId = z.string().uuid();
const text = (max: number) => z.string().max(max);
const optionalText = (max: number) => text(max).nullable().optional();
const date = z
  .string()
  .regex(/^\d{4}(-\d{2}(-\d{2})?)?$/)
  .nullable()
  .optional();
const httpsUrl = z
  .string()
  .url()
  .max(2048)
  .refine((u) => u.startsWith("https://"), "https only")
  .nullable()
  .optional();

const Format = z.enum([
  "paperback",
  "hardcover",
  "massMarket",
  "ebook",
  "kindle",
  "epub",
  "audiobook",
  "audible",
  "other",
]);

const Contributor = z.object({
  name: z.string().trim().min(1).max(200),
  role: z.enum(CONTRIBUTOR_ROLES),
});

/** An existing record's id, or "new" for a new one even if the name is taken. */
const linkId = z.union([internalId, z.literal("new")]);

const AuthorLink = z.union([
  z.string().trim().min(1).max(200),
  z.object({ name: z.string().trim().min(1).max(200), id: linkId }),
]);

const EditionFields = z.object({
  format: Format.optional(),
  isbn: z.string().trim().max(20).nullable().optional(),
  asin: z.string().trim().max(20).nullable().optional(),
  publisher: optionalText(300),
  publishedDate: date,
  pageCount: z.number().int().min(1).max(100_000).nullable().optional(),
  /** Up to 1,000 hours. */
  audioDurationSec: z
    .number()
    .int()
    .min(60)
    .max(3_600_000)
    .nullable()
    .optional(),
  language: optionalText(10),
  coverUrl: httpsUrl,
  /** Google Drive file ids, in playing order; [] removes them. */
  driveFileIds: z
    .array(z.string().regex(DRIVE_FILE_ID, "Not a Google Drive file id."))
    .max(MAX_DRIVE_FILES)
    .optional(),
  contributors: z.array(Contributor).max(30).optional(),
  title: optionalText(500),
  subtitle: optionalText(500),
  description: optionalText(20_000),
  descriptionRich: RichDoc.nullable().optional(),
});

const SeriesLink = z.object({
  name: z.string().trim().min(1).max(300),
  position: z.number().min(0).max(10_000).nullable(),
  label: optionalText(20),
  isPrimary: z.boolean().optional(),
  seriesId: linkId.optional(),
});

const BookFields = z.object({
  title: z.string().trim().min(1).max(500).optional(),
  subtitle: optionalText(500),
  authors: z.array(AuthorLink).max(20).optional(),
  description: optionalText(20_000),
  descriptionRich: RichDoc.nullable().optional(),
  firstPublishedDate: date,
  language: optionalText(10),
  genres: z.array(z.string().trim().min(1).max(100)).max(12).optional(),
  tropes: z.array(z.string().trim().min(1).max(100)).max(30).optional(),
  moods: z.array(z.string().trim().min(1).max(100)).max(30).optional(),
  series: z.array(SeriesLink).max(5).optional(),
  coverUrl: httpsUrl,
  pageCount: z.number().int().min(1).max(100_000).nullable().optional(),
  defaultEditionId: internalId.nullable().optional(),
  partOf: z
    .object({
      bookId: internalId,
      number: z.number().int().min(1).max(100).optional(),
    })
    .nullable()
    .optional(),
  contains: z.array(internalId).max(20).nullable().optional(),
  editions: z.array(EditionFields).max(50).optional(),
  edition: EditionFields.optional(),
});

const AuthorFields = z.object({
  name: z.string().trim().min(1).max(200).optional(),
  disambiguation: optionalText(100),
  bio: optionalText(20_000),
  bioRich: RichDoc.nullable().optional(),
  photoUrl: httpsUrl,
  photoCredit: optionalText(300),
  birthDate: date,
  deathDate: date,
});

const SeriesFields = z.object({
  name: z.string().trim().min(1).max(300).optional(),
  description: optionalText(20_000),
  descriptionRich: RichDoc.nullable().optional(),
  isCompleted: z.boolean().nullable().optional(),
  plannedCount: z.number().int().min(1).max(1000).nullable().optional(),
});

const Kind = z.enum(["books", "authors", "series"]);

const UpsertBookInput = z.object({
  workId: internalId.optional(),
  fields: BookFields,
});
const SaveEditionInput = z.object({
  workId: internalId,
  editionId: internalId.optional(),
  fields: EditionFields,
});
const RemoveEditionInput = z.object({
  workId: internalId,
  editionId: internalId,
});
const UpsertAuthorInput = z.object({
  id: internalId.optional(),
  fields: AuthorFields,
});
const UpsertSeriesInput = z.object({
  id: internalId.optional(),
  fields: SeriesFields,
});
const GetInput = z.object({ kind: Kind, id: internalId });
const DeleteInput = GetInput;
const FindInput = z.object({
  kind: Kind.default("books"),
  text: z.string().max(200).default(""),
});

// ─── Callables (admins only) ───

/** Adds a book (no workId) or edits one. Returns the saved book. */
export const chapterUpsertBook = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    const uid = requireAdmin(request);
    const input = parseInput(UpsertBookInput, request.data);
    return {
      work: await chapterCatalog().upsertBook(uid, input.workId, input.fields),
    };
  }),
);

/** Adds an edition (no editionId) or edits one. Returns the saved book. */
export const chapterSaveEdition = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    const uid = requireAdmin(request);
    const input = parseInput(SaveEditionInput, request.data);
    return {
      work: await chapterCatalog().saveEdition(
        uid,
        input.workId,
        input.editionId,
        input.fields,
      ),
    };
  }),
);

export const chapterRemoveEdition = onCall(
  options,
  (request: CallableRequest) =>
    handle(async () => {
      const uid = requireAdmin(request);
      const input = parseInput(RemoveEditionInput, request.data);
      return {
        work: await chapterCatalog().removeEdition(
          uid,
          input.workId,
          input.editionId,
        ),
      };
    }),
);

export const chapterUpsertAuthor = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    const uid = requireAdmin(request);
    const input = parseInput(UpsertAuthorInput, request.data);
    return {
      author: await chapterCatalog().upsertAuthor(uid, input.id, input.fields),
    };
  }),
);

export const chapterUpsertSeries = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    const uid = requireAdmin(request);
    const input = parseInput(UpsertSeriesInput, request.data);
    return {
      series: await chapterCatalog().upsertSeries(uid, input.id, input.fields),
    };
  }),
);

/**
 * A book with its parts and the books it collects (`{work, parts, contained}`), an author with their books (`{author, books}`) or a
 * series with its books in order (`{series, entries, primaryCount, author}`).
 */
export const chapterGet = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    requireAdmin(request);
    const { kind, id } = parseInput(GetInput, request.data);
    const c = chapterCatalog();
    if (kind === "books") {
      const [work, parts, contained] = await Promise.all([
        c.getBook(id),
        c.listParts(id),
        c.listContained(id),
      ]);
      return { work, parts, contained };
    }
    if (kind === "authors") return c.getAuthor(id);
    return c.getSeries(id);
  }),
);

/**
 * Deletes a book (freeing its ISBNs), or an author or series no book names.
 * Permanent.
 */
export const chapterDelete = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    requireAdmin(request);
    const { kind, id } = parseInput(DeleteInput, request.data);
    await chapterCatalog().remove(kind, id);
    return { deleted: id };
  }),
);

/** Books, authors or series matching the text; the newest when it's empty. */
export const chapterFind = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    requireAdmin(request);
    const { kind, text } = parseInput(FindInput, request.data);
    return { results: await chapterCatalog().find(kind, text) };
  }),
);

/** Exposed for tests. */
export const chapterSchemas = {
  UpsertBookInput,
  SaveEditionInput,
  RemoveEditionInput,
  UpsertAuthorInput,
  UpsertSeriesInput,
  GetInput,
  DeleteInput,
  FindInput,
};
