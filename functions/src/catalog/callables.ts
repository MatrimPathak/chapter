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
import { ChapterReaderCatalog } from "../chapterCatalog/reader";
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
 * How long an instance reuses its index of Chapter's books, which every
 * reader's shelf is matched against: a book an admin adds shows within this.
 */
const INDEX_TTL_MS = 2 * 60 * 1000;

let reader: ChapterReaderCatalog | undefined;
/** Every reader's catalogue: Chapter's own (TD-77). */
function readerCatalog(): ChapterReaderCatalog {
  if (!reader) {
    const db = getFirestore();
    reader = new ChapterReaderCatalog(
      catalog(),
      new FirestoreChapterStore(db),
      new FirestoreCatalogStore(db),
      INDEX_TTL_MS,
    );
  }
  return reader;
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
  /** Chapter's books only, without asking a provider (imports). */
  chapterOnly: z.boolean().optional(),
});
const IsbnInput = z.object({
  isbn: z.string().trim().min(10).max(20),
  /** Chapter's catalogue only, without asking a provider (imports). */
  chapterOnly: z.boolean().optional(),
});
/**
 * `chapter`: no longer used (every reader gets Chapter's details); accepted
 * from older apps. `existing`: the existing catalogue's own saved record, for
 * the admin forms that correct it; admins only.
 */
const flags = {
  chapter: z.boolean().optional(),
  existing: z.boolean().optional(),
};
const WorkInput = z.union([
  z.object({ workId: internalId, ...flags }),
  z.object({ ref: providerRef, ...flags }),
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
        // Chapter's or the existing catalogue's id, or a book once added by
        // hand (`manual-<ISBN or id>`), which comes with its title and authors.
        workId: z.union([
          internalId,
          z.string().regex(/^manual-[A-Za-z0-9-]{1,64}$/),
        ]),
        editionId: z.string().max(128).nullish(),
        title: z.string().max(500).nullish(),
        authors: z.array(z.string().max(200)).max(20).nullish(),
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

/** Maps domain errors to callable error codes; hides unexpected internals. */
async function handle<T>(
  request: CallableRequest,
  run: (uid: string, catalog: ChapterReaderCatalog) => Promise<T>,
  stat?: "isbnLookups" | "searches",
): Promise<T> {
  const uid = requireUid(request);
  // Counted for the admin stats page; never blocks or fails the request.
  if (stat) void bumpStat(getFirestore(), stat);
  try {
    const result = await run(uid, readerCatalog());
    // Every provider failed, but the reader still got an (empty) answer.
    if ((result as { degraded?: unknown } | null)?.degraded === true)
      void bumpStat(getFirestore(), "providerFailures");
    return result;
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    if (error instanceof CatalogError) {
      if (error.code === "unavailable")
        void bumpStat(getFirestore(), "providerFailures");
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
        input.chapterOnly === true,
      );
    },
    "searches",
  ),
);

export const catalogLookupIsbn = onCall(options, (request) =>
  handle(
    request,
    (uid, catalog) => {
      const input = parseInput(IsbnInput, request.data);
      return catalog.lookupIsbn(uid, input.isbn, input.chapterOnly === true);
    },
    "isbnLookups",
  ),
);

export const catalogGetWork = onCall(options, (request) =>
  handle(request, (uid, chapterCatalog) => {
    const input = parseInput(WorkInput, request.data);
    const target =
      "workId" in input ? { workId: input.workId } : { ref: input.ref };
    if (input.existing) {
      if (request.auth?.token.admin !== true)
        throw new HttpsError("permission-denied", "Admins only");
      return catalog().getWork(uid, target);
    }
    return chapterCatalog.getWork(uid, target);
  }),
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
 * Chapter's details for the books on the reader's shelves, and which of them
 * Chapter doesn't have (hidden in the app until it has).
 */
export const catalogShelf = onCall(options, (request) =>
  handle(request, async (_uid, catalog) => {
    const { books } = parseInput(ShelfInput, request.data);
    return catalog.shelf(books);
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
