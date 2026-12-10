import { getFirestore } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { defineSecret } from "firebase-functions/params";
import { REGION } from "../shared/region";
import {
  HttpsError,
  onCall,
  type CallableRequest,
} from "firebase-functions/v2/https";
import { z } from "zod";

import { bumpStat } from "../admin/firestoreStore";
import { FirestoreChapterStore } from "../chapterCatalog/firestoreStore";
import {
  AdminReaderCatalog,
  type ReaderCatalog,
} from "../chapterCatalog/reader";
import { getCatalogSource } from "../chapterCatalog/source";
import { requireUid } from "../shared/auth";
import { FirestoreCatalogStore } from "./firestoreStore";
import { nodeFetchJson } from "./http";
import { MetadataOrchestrator } from "./orchestrator";
import { GoogleBooksProvider } from "./providers/googleBooks";
import { HardcoverProvider } from "./providers/hardcover";
import { OpenLibraryProvider } from "./providers/openLibrary";
import { SharedBudget } from "./rateLimiter";
import { CatalogError, CatalogService } from "./service";

const HARDCOVER_TOKEN = defineSecret("HARDCOVER_TOKEN");
const GOOGLE_BOOKS_KEY = defineSecret("GOOGLE_BOOKS_KEY");

/** Turned off at the owner's request (2026-11-09). Hardcover is unaffected. */
export const FALLBACK_PROVIDERS = {
  openLibrary: false,
  googleBooks: false,
} as const;

const MAX_INSTANCES = 10;

/**
 * Hardcover allows 60 requests a minute per token. Every catalog function and
 * instance spends from one shared budget, a little under that for headroom.
 */
export const HARDCOVER_PER_MINUTE = 55;
const isEmulator = process.env.FUNCTIONS_EMULATOR === "true";

const options = {
  region: REGION,
  secrets: [HARDCOVER_TOKEN, GOOGLE_BOOKS_KEY],
  // App Check protects provider quotas (D7). The emulator has no attestation.
  enforceAppCheck: !isEmulator,
  maxInstances: MAX_INSTANCES,
  memory: "256MiB" as const,
  timeoutSeconds: 30,
};

let service: CatalogService | undefined;
function catalog(): CatalogService {
  if (!service) {
    const secret = (s: typeof HARDCOVER_TOKEN) => () => {
      try {
        return s.value().trim();
      } catch {
        return "";
      }
    };
    const store = new FirestoreCatalogStore(getFirestore());
    const orchestrator = new MetadataOrchestrator([
      new HardcoverProvider(
        nodeFetchJson,
        secret(HARDCOVER_TOKEN),
        new SharedBudget((wanted) =>
          store.takeShared(
            "hardcover",
            HARDCOVER_PER_MINUTE,
            wanted,
            new Date(),
          ),
        ),
      ),
      ...(FALLBACK_PROVIDERS.openLibrary
        ? [new OpenLibraryProvider(nodeFetchJson)]
        : []),
      ...(FALLBACK_PROVIDERS.googleBooks
        ? [new GoogleBooksProvider(nodeFetchJson, secret(GOOGLE_BOOKS_KEY))]
        : []),
    ]);
    service = new CatalogService(orchestrator, store);
  }
  return service;
}

/**
 * The catalogue that answers [request]: for an admin, the one they chose in
 * Admin; for every other reader, always the existing one.
 */
async function catalogFor(
  request: CallableRequest,
  uid: string,
): Promise<ReaderCatalog> {
  if (request.auth?.token.admin !== true) return catalog();
  const db = getFirestore();
  return new AdminReaderCatalog(
    catalog(),
    new FirestoreChapterStore(db),
    await getCatalogSource(db, uid),
    new FirestoreCatalogStore(db),
  );
}

// ─── Input schemas ───

const providerRef = z.object({
  provider: z.enum(["hardcover", "openLibrary", "googleBooks"]),
  externalId: z
    .string()
    .min(1)
    .max(64)
    .regex(/^[A-Za-z0-9_-]+$/),
});
const internalId = z.string().uuid();

const SearchInput = z.object({
  text: z.string().trim().min(2).max(200),
  field: z
    .enum(["all", "title", "author", "isbn", "series", "publisher", "subject"])
    .default("all"),
  page: z.number().int().min(1).max(20).default(1),
  pageSize: z.number().int().min(5).max(40).default(20),
});
const IsbnInput = z.object({ isbn: z.string().trim().min(10).max(20) });
/** `chapter`: for showing, so an admin may get Chapter's details instead. */
const chapter = z.boolean().optional();
const WorkInput = z.union([
  z.object({ workId: internalId, chapter }),
  z.object({ ref: providerRef, chapter }),
]);
const AuthorInput = z.union([
  z.object({ authorId: internalId }),
  z.object({ ref: providerRef }),
]);
const SeriesInput = z.union([
  z.object({ seriesId: internalId }),
  z.object({ ref: providerRef }),
]);
const CoversInput = z.object({ workId: internalId });
const SimilarInput = z.object({
  workId: internalId,
  limit: z.number().int().min(1).max(30).default(12),
});
const ShelfInput = z.object({
  books: z
    .array(
      z.object({
        workId: internalId,
        editionId: z.string().max(128).nullish(),
      }),
    )
    .max(300),
});
const TrendingInput = z.object({
  limit: z.number().int().min(1).max(30).default(12),
});

export function parseInput<T extends z.ZodType>(
  schema: T,
  data: unknown,
): z.infer<T> {
  const result = schema.safeParse(data ?? {});
  if (!result.success) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid request",
      result.error.issues.slice(0, 3),
    );
  }
  return result.data;
}

/**
 * Counts a provider failure for the admin stats page, and logs which call it
 * was; the "catalog provider failed" warnings just before it say why.
 */
function countProviderFailure(reason: string): void {
  logger.warn("catalog provider failure counted", {
    callable: process.env.FUNCTION_TARGET ?? process.env.K_SERVICE ?? null,
    reason,
  });
  void bumpStat(getFirestore(), "providerFailures");
}

/** Maps domain errors to callable error codes; hides unexpected internals. */
async function handle<T>(
  request: CallableRequest,
  run: (uid: string, catalog: ReaderCatalog) => Promise<T>,
  stat?: "isbnLookups" | "searches",
): Promise<T> {
  const uid = requireUid(request);
  // Counted for the admin stats page; never blocks or fails the request.
  if (stat) void bumpStat(getFirestore(), stat);
  try {
    const result = await run(uid, await catalogFor(request, uid));
    // Every provider failed, but the reader still got an (empty) answer.
    if ((result as { degraded?: unknown } | null)?.degraded === true)
      countProviderFailure("no source answered");
    return result;
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    if (error instanceof CatalogError) {
      if (error.code === "unavailable") countProviderFailure(error.message);
      throw new HttpsError(error.code, error.message);
    }
    logger.error("catalog callable failed", {
      error: error instanceof Error ? error.stack : String(error),
    });
    throw new HttpsError("internal", "Something went wrong");
  }
}

export const catalogSearch = onCall(options, (request) =>
  handle(
    request,
    (uid, catalog) => {
      const input = parseInput(SearchInput, request.data);
      return catalog.search(
        uid,
        { text: input.text, field: input.field },
        { page: input.page, pageSize: input.pageSize },
      );
    },
    "searches",
  ),
);

export const catalogLookupIsbn = onCall(options, (request) =>
  handle(
    request,
    (uid, catalog) =>
      catalog.lookupIsbn(uid, parseInput(IsbnInput, request.data).isbn),
    "isbnLookups",
  ),
);

export const catalogGetWork = onCall(options, (request) =>
  handle(request, (uid, catalog) =>
    catalog.getWork(uid, parseInput(WorkInput, request.data)),
  ),
);

export const catalogGetAuthor = onCall(options, (request) =>
  handle(request, (uid, catalog) =>
    catalog.getAuthor(uid, parseInput(AuthorInput, request.data)),
  ),
);

export const catalogGetSeries = onCall(options, (request) =>
  handle(request, (uid, catalog) =>
    catalog.getSeries(uid, parseInput(SeriesInput, request.data)),
  ),
);

export const catalogGetCovers = onCall(options, (request) =>
  handle(request, (uid, catalog) =>
    catalog.getCovers(uid, parseInput(CoversInput, request.data).workId),
  ),
);

export const catalogTrending = onCall(options, (request) =>
  handle(request, (uid, catalog) =>
    catalog.trending(uid, parseInput(TrendingInput, request.data).limit),
  ),
);

export const catalogSimilar = onCall(options, (request) =>
  handle(request, (uid, catalog) => {
    const input = parseInput(SimilarInput, request.data);
    return catalog.similar(uid, input.workId, input.limit);
  }),
);

/**
 * Chapter's details for the books on an admin's shelves, when they use that
 * catalogue; nothing for anyone else.
 */
export const catalogShelf = onCall(options, (request) =>
  handle(request, async (_uid, catalog) => {
    const { books } = parseInput(ShelfInput, request.data);
    return catalog instanceof AdminReaderCatalog
      ? catalog.shelf(books)
      : { books: [] };
  }),
);

/** Exposed for tests. */
export const schemas = {
  SearchInput,
  IsbnInput,
  WorkInput,
  AuthorInput,
  SeriesInput,
  TrendingInput,
  CoversInput,
  SimilarInput,
  ShelfInput,
};
