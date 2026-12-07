import { getFirestore } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import {
  HttpsError,
  onCall,
  type CallableRequest,
} from "firebase-functions/v2/https";
import { z } from "zod";

import { parseInput } from "../catalog/callables";
import { requireUid } from "../shared/auth";
import { REGION } from "../shared/region";
import { chapterCatalog } from "../chapterCatalog/instance";
import {
  CATALOG_SOURCES,
  getCatalogSource,
  setCatalogSource,
} from "../chapterCatalog/source";
import { FirestoreAdminStore } from "./firestoreStore";
import { AdminError, AdminService } from "./service";

const isEmulator = process.env.FUNCTIONS_EMULATOR === "true";

export const options = {
  region: REGION,
  enforceAppCheck: !isEmulator,
  maxInstances: 3,
  memory: "256MiB" as const,
  timeoutSeconds: 30,
};

let service: AdminService | undefined;
function admin(): AdminService {
  service ??= new AdminService(new FirestoreAdminStore(getFirestore()));
  return service;
}

/** Minimal shape of a callable request with the caller's token claims. */
export interface ClaimsContext {
  auth?: { uid: string; token?: Record<string, unknown> } | null;
}

/**
 * The caller's uid when their token carries the `admin` custom claim
 * (set with `functions/scripts/set-admin.mjs`); otherwise `permission-denied`.
 */
export function requireAdmin(request: ClaimsContext): string {
  const uid = requireUid(request);
  if (request.auth?.token?.admin !== true)
    throw new HttpsError("permission-denied", "Admins only.");
  return uid;
}

// ─── Input schemas ───

const internalId = z.string().uuid();
const text = (max: number) => z.string().max(max);
const optionalText = (max: number) => text(max).nullable().optional();

export const WorkFields = z.object({
  title: z.string().trim().min(1).max(500).optional(),
  subtitle: optionalText(500),
  authors: z.array(z.string().trim().min(1).max(200)).max(20).optional(),
  description: optionalText(20_000),
  firstPublishedDate: z
    .string()
    .regex(/^\d{4}(-\d{2}(-\d{2})?)?$/)
    .nullable()
    .optional(),
  language: optionalText(10),
  genres: z.array(z.string().trim().min(1).max(100)).max(12).optional(),
  series: z
    .object({
      name: z.string().trim().min(1).max(300),
      position: z.number().min(0).max(10_000).nullable(),
    })
    .nullable()
    .optional(),
  coverUrl: z
    .string()
    .url()
    .max(2048)
    .refine((u) => u.startsWith("https://"), "https only")
    .nullable()
    .optional(),
  pageCount: z.number().int().min(1).max(100_000).nullable().optional(),
  isbn: z.string().trim().min(10).max(20).optional(),
  publisher: optionalText(300),
  format: z
    .enum([
      "paperback",
      "hardcover",
      "massMarket",
      "ebook",
      "kindle",
      "epub",
      "audiobook",
      "audible",
      "other",
    ])
    .optional(),
});

const UpsertInput = z.object({
  workId: internalId.optional(),
  fields: WorkFields,
});
const MergeInput = z.object({ keepId: internalId, duplicateId: internalId });
const ReportKind = z.enum([
  "wrongDetails",
  "wrongSeries",
  "wrongCover",
  "duplicate",
  "other",
]);
const ReportInput = z.object({
  workId: internalId,
  kind: ReportKind,
  message: z.string().trim().max(1000).default(""),
});
const ListReportsInput = z.object({
  status: z.enum(["open", "resolved", "dismissed"]).default("open"),
});
const ResolveInput = z.object({
  id: z.string().min(1).max(128),
  status: z.enum(["resolved", "dismissed"]),
});

/** Without `source`, only reads the setting. */
const CatalogSourceInput = z.object({
  source: z.enum(CATALOG_SOURCES).optional(),
});

/** Maps admin errors to callable codes; hides unexpected internals. */
export async function handle<T>(run: () => Promise<T>): Promise<T> {
  try {
    return await run();
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    if (error instanceof AdminError)
      throw new HttpsError(error.code, error.message, error.details);
    logger.error("admin callable failed", {
      error: error instanceof Error ? error.stack : String(error),
    });
    throw new HttpsError("internal", "Something went wrong");
  }
}

/** Adds a book (no workId) or corrects one. Returns the saved work. */
export const adminUpsertWork = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    const uid = requireAdmin(request);
    const input = parseInput(UpsertInput, request.data);
    const work = input.workId
      ? await admin().updateWork(uid, input.workId, input.fields)
      : await admin().createWork(uid, input.fields);
    return { work };
  }),
);

export const adminMergeWorks = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    requireAdmin(request);
    const input = parseInput(MergeInput, request.data);
    return { work: await admin().mergeWorks(input.keepId, input.duplicateId) };
  }),
);

export const adminListReports = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    requireAdmin(request);
    const { status } = parseInput(ListReportsInput, request.data);
    return { reports: await admin().listReports(status) };
  }),
);

export const adminResolveReport = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    const uid = requireAdmin(request);
    const input = parseInput(ResolveInput, request.data);
    await admin().resolveReport(uid, input.id, input.status);
    return { ok: true };
  }),
);

export const adminStats = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    requireAdmin(request);
    const [stats, chapterBooks, chapterAuthors, chapterSeries] =
      await Promise.all([
        admin().stats(),
        chapterCatalog().count("books"),
        chapterCatalog().count("authors"),
        chapterCatalog().count("series"),
      ]);
    return { ...stats, chapterBooks, chapterAuthors, chapterSeries };
  }),
);

/** Reads or sets which catalogue the calling admin's own app uses. */
export const adminCatalogSource = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    const uid = requireAdmin(request);
    const { source } = parseInput(CatalogSourceInput, request.data);
    if (source) await setCatalogSource(getFirestore(), uid, source);
    return { source: source ?? (await getCatalogSource(getFirestore(), uid)) };
  }),
);

/** Any signed-in reader: "something about this book is wrong". */
export const reportCatalogIssue = onCall(options, (request: CallableRequest) =>
  handle(async () => {
    const uid = requireUid(request);
    return admin().report(uid, parseInput(ReportInput, request.data));
  }),
);

/** Exposed for tests. */
export const adminSchemas = {
  UpsertInput,
  MergeInput,
  ReportInput,
  ListReportsInput,
  ResolveInput,
  CatalogSourceInput,
};
