import type {
  AdminStats,
  CatalogReport,
  CatalogWork,
  ChapterAuthor,
  ChapterAuthorPage,
  ChapterBook,
  ChapterBookSummary,
  ChapterKind,
  ChapterSeries,
  ChapterSeriesPage,
  ProviderRef,
  ReportStatus,
  SearchField,
  SearchResponse,
} from "./types";

/** What `chapterFind` returns for each kind. */
export interface ChapterResults {
  books: ChapterBook;
  authors: ChapterAuthor;
  series: ChapterSeries;
}

/** Calls the callable [name] with [data] and returns its result. */
export type Caller = (name: string, data: unknown) => Promise<unknown>;

/** A callable failed; [code] is the Cloud Functions code, e.g. `permission-denied`. */
export class ApiError extends Error {
  constructor(
    readonly code: string,
    message: string,
    /** What the server sent with the error, e.g. choices to pick from. */
    readonly details?: unknown,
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
      return error.message || "Another book already has this ISBN.";
    case "not-found":
      return error.message || "That book isn't in Chapter's catalog.";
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

  // ─── Chapter's own catalogue ───

  /** Adds a book (no [workId]) or edits one. Returns the saved book. */
  async saveChapterBook(
    fields: Record<string, unknown>,
    workId?: string,
  ): Promise<ChapterBook> {
    const res = (await this.call("chapterUpsertBook", {
      ...(workId ? { workId } : {}),
      fields,
    })) as { work: ChapterBook };
    return res.work;
  }

  /** Adds an edition (no [editionId]) or edits one. Returns the book. */
  async saveEdition(
    workId: string,
    fields: Record<string, unknown>,
    editionId?: string,
  ): Promise<ChapterBook> {
    const res = (await this.call("chapterSaveEdition", {
      workId,
      ...(editionId ? { editionId } : {}),
      fields,
    })) as { work: ChapterBook };
    return res.work;
  }

  async removeEdition(workId: string, editionId: string): Promise<ChapterBook> {
    const res = (await this.call("chapterRemoveEdition", {
      workId,
      editionId,
    })) as { work: ChapterBook };
    return res.work;
  }

  async saveAuthor(
    fields: Record<string, unknown>,
    id?: string,
  ): Promise<ChapterAuthor> {
    const res = (await this.call("chapterUpsertAuthor", {
      ...(id ? { id } : {}),
      fields,
    })) as { author: ChapterAuthor };
    return res.author;
  }

  async saveSeries(
    fields: Record<string, unknown>,
    id?: string,
  ): Promise<ChapterSeries> {
    const res = (await this.call("chapterUpsertSeries", {
      ...(id ? { id } : {}),
      fields,
    })) as { series: ChapterSeries };
    return res.series;
  }

  /** A book with its parts and the books it collects. */
  async getChapterBook(id: string): Promise<ChapterBook> {
    const res = (await this.call("chapterGet", { kind: "books", id })) as {
      work: ChapterBook;
      parts?: ChapterBookSummary[];
      contained?: ChapterBookSummary[];
    };
    return {
      ...res.work,
      parts: res.parts ?? [],
      contained: res.contained ?? [],
    };
  }

  getAuthorPage(id: string): Promise<ChapterAuthorPage> {
    return this.call("chapterGet", {
      kind: "authors",
      id,
    }) as Promise<ChapterAuthorPage>;
  }

  getSeriesPage(id: string): Promise<ChapterSeriesPage> {
    return this.call("chapterGet", {
      kind: "series",
      id,
    }) as Promise<ChapterSeriesPage>;
  }

  /** Books, authors or series matching [text]; the newest when it's empty. */
  async findChapter<K extends ChapterKind>(
    kind: K,
    text: string,
  ): Promise<ChapterResults[K][]> {
    const res = (await this.call("chapterFind", { kind, text })) as {
      results?: ChapterResults[K][];
    };
    return res.results ?? [];
  }

  /** Deletes a book, or an author or series no book names. Permanent. */
  async deleteChapter(kind: ChapterKind, id: string): Promise<void> {
    await this.call("chapterDelete", { kind, id });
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

  /**
   * The existing catalogue's saved book, by its id or a provider ref (adds it
   * to that catalogue), for the forms that correct and merge it. Readers get
   * Chapter's catalogue (TD-77), so this asks for the existing record.
   */
  async getWork(target: string | ProviderRef): Promise<CatalogWork> {
    const res = (await this.call(
      "catalogGetWork",
      typeof target === "string"
        ? { workId: target, existing: true }
        : { ref: target, existing: true },
    )) as { work: CatalogWork };
    return res.work;
  }
}
