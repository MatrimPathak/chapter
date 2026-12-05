import type {
  AdminStats,
  CatalogReport,
  CatalogWork,
  ProviderRef,
  ReportStatus,
  SearchField,
  SearchResponse,
} from "./types";

/** Calls the callable [name] with [data] and returns its result. */
export type Caller = (name: string, data: unknown) => Promise<unknown>;

/** A callable failed; [code] is the Cloud Functions code, e.g. `permission-denied`. */
export class ApiError extends Error {
  constructor(
    readonly code: string,
    message: string,
  ) {
    super(message);
    this.name = "ApiError";
  }
}

/** Words an admin can act on, for a failed call. */
export function describeError(error: unknown): string {
  if (!(error instanceof ApiError)) return "Something went wrong. Try again.";
  switch (error.code) {
    case "permission-denied":
      return "This account isn't a Chapter admin.";
    case "unauthenticated":
      return "Sign in again to continue.";
    case "already-exists":
      return "Another book already has this ISBN. Merge the two instead.";
    case "not-found":
      return "That book isn't in Chapter's catalog.";
    case "resource-exhausted":
      return "Too many requests for now. Wait a minute and try again.";
    case "unavailable":
    case "deadline-exceeded":
      return "Couldn't reach Chapter. Check your connection and try again.";
    case "invalid-argument":
    case "failed-precondition":
      return error.message || "Chapter refused that. Check the fields.";
    default:
      return "Something went wrong. Try again.";
  }
}

/**
 * Chapter's catalog tools, through the same callables as the app's Admin page
 * (functions/src/admin/callables.ts, functions/src/catalog/callables.ts). The
 * server checks the `admin` claim on every admin call.
 */
export class AdminApi {
  constructor(private readonly call: Caller) {}

  stats(): Promise<AdminStats> {
    return this.call("adminStats", {}) as Promise<AdminStats>;
  }

  async reports(status: ReportStatus): Promise<CatalogReport[]> {
    const res = (await this.call("adminListReports", { status })) as {
      reports?: CatalogReport[];
    };
    return res.reports ?? [];
  }

  async resolveReport(
    id: string,
    status: Exclude<ReportStatus, "open">,
  ): Promise<void> {
    await this.call("adminResolveReport", { id, status });
  }

  /** Adds a book (no [workId]) or corrects one. Returns the saved book. */
  async saveBook(
    fields: Record<string, unknown>,
    workId?: string,
  ): Promise<CatalogWork> {
    const res = (await this.call("adminUpsertWork", {
      ...(workId ? { workId } : {}),
      fields,
    })) as { work: CatalogWork };
    return res.work;
  }

  /** Folds [duplicateId] into [keepId]. Returns the kept book. */
  async mergeBooks(keepId: string, duplicateId: string): Promise<CatalogWork> {
    if (keepId === duplicateId)
      throw new ApiError("invalid-argument", "Pick two different books.");
    const res = (await this.call("adminMergeWorks", {
      keepId,
      duplicateId,
    })) as { work: CatalogWork };
    return res.work;
  }

  search(
    text: string,
    field: SearchField = "all",
    page = 1,
  ): Promise<SearchResponse> {
    return this.call("catalogSearch", {
      text,
      field,
      page,
      pageSize: 20,
    }) as Promise<SearchResponse>;
  }

  /** A catalog book by its id, or by a provider ref (adds it to the catalog). */
  async getWork(target: string | ProviderRef): Promise<CatalogWork> {
    const res = (await this.call(
      "catalogGetWork",
      typeof target === "string" ? { workId: target } : { ref: target },
    )) as { work: CatalogWork };
    return res.work;
  }
}
