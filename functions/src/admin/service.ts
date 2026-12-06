/**
 * Chapter's own catalog maintenance: admins add books, correct any book,
 * merge duplicates and work through readers' reports. Every entry point is
 * guarded by the `admin` custom claim in the callables.
 */
import { uuidv7 } from "../catalog/ids";
import { isbn13To10, normalizeIsbn } from "../catalog/isbn";
import type { CatalogStore } from "../catalog/store";
import type {
  CatalogEdition,
  CatalogWork,
  EditionFormat,
} from "../catalog/types";
import {
  OVERRIDE_FIELDS,
  applyOverride,
  combineOverrides,
  type SeriesOverride,
  type WorkOverride,
} from "./overrides";

export class AdminError extends Error {
  constructor(
    readonly code:
      | "not-found"
      | "already-exists"
      | "invalid-argument"
      | "resource-exhausted"
      | "failed-precondition",
    message: string,
    /** Sent to the caller with the error, e.g. choices to pick from. */
    readonly details?: Record<string, unknown>,
  ) {
    super(message);
  }
}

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

/** Storage the admin tools need beyond the catalog store. */
export interface AdminStore extends CatalogStore {
  putOverride(workId: string, override: WorkOverride): Promise<void>;
  /**
   * Saves [keep] (with the duplicate's editions already moved in), points
   * the duplicate's ISBNs and provider ids at it, and marks [duplicateId]
   * merged. One transaction.
   */
  mergeWorks(keep: CatalogWork, duplicateId: string, at: string): Promise<void>;
  addReport(report: Omit<CatalogReport, "id">): Promise<string>;
  listReports(status: ReportStatus, limit: number): Promise<CatalogReport[]>;
  /** False when there's no such report. */
  setReportStatus(
    id: string,
    status: ReportStatus,
    by: string,
    at: string,
  ): Promise<boolean>;
  stats(today: Date): Promise<AdminStats>;
}

/** What an admin types for a book. Absent fields are left as they are. */
export interface WorkInput {
  title?: string;
  subtitle?: string | null;
  authors?: string[];
  description?: string | null;
  firstPublishedDate?: string | null;
  language?: string | null;
  genres?: string[];
  series?: SeriesOverride | null;
  coverUrl?: string | null;
  pageCount?: number | null;
  /** Adds an edition with this ISBN (10 or 13) if the book lacks it. */
  isbn?: string;
  publisher?: string | null;
  format?: EditionFormat;
}

export const REPORTS_PER_MINUTE = 5;

export class AdminService {
  constructor(
    private readonly store: AdminStore,
    private readonly now: () => Date = () => new Date(),
  ) {}

  /** Adds a book no provider knows (or one an admin wants as Chapter's own). */
  async createWork(admin: string, input: WorkInput): Promise<CatalogWork> {
    const title = input.title?.trim();
    if (!title) throw new AdminError("invalid-argument", "A title is needed.");
    const at = this.now().toISOString();
    const id = uuidv7(this.now().getTime());
    const edition = await this.newEdition(id, input);
    const base: CatalogWork = {
      id,
      title,
      subtitle: null,
      authors: [],
      description: null,
      firstPublishedDate: null,
      language: null,
      genres: [],
      series: [],
      coverUrl: null,
      pageCount: null,
      defaultEditionId: edition?.id ?? null,
      editions: edition ? [edition] : [],
      providerIds: {},
      provenance: {},
      refreshedAt: at,
      addedByAdmin: true,
    };
    const override = overrideFromInput(input, admin, at);
    const work = applyOverride(base, override);
    if (edition && !edition.coverUrl) edition.coverUrl = work.coverUrl;
    await this.store.putOverride(id, override);
    await this.store.saveWork(work, { authors: [], series: [] });
    return work;
  }

  /** Corrects [workId]; the correction outlives every provider refresh. */
  async updateWork(
    admin: string,
    workId: string,
    input: WorkInput,
  ): Promise<CatalogWork> {
    const existing = await this.store.getWork(workId);
    if (!existing) throw new AdminError("not-found", "No such book.");
    if (existing.mergedInto)
      throw new AdminError(
        "failed-precondition",
        "This book was merged into another; edit that one.",
      );
    const at = this.now().toISOString();
    const override = combineOverrides(
      await this.store.getOverride(workId),
      overrideFromInput(input, admin, at),
    );
    const work = applyOverride(existing, override);
    const edition = await this.newEdition(workId, input, existing);
    if (edition) {
      work.editions = [...work.editions, edition].slice(0, 50);
      work.defaultEditionId ??= edition.id;
    }
    await this.store.putOverride(workId, override);
    await this.store.saveWork(work, { authors: [], series: [] });
    return work;
  }

  /**
   * Folds [duplicateId] into [keepId]: its editions, ISBNs and provider ids
   * move over, and gaps in the kept book are filled from it. The duplicate
   * stays readable, marked merged, for readers who already added it.
   */
  async mergeWorks(keepId: string, duplicateId: string): Promise<CatalogWork> {
    if (keepId === duplicateId)
      throw new AdminError("invalid-argument", "Pick two different books.");
    const [keep, duplicate] = await Promise.all([
      this.store.getWork(keepId),
      this.store.getWork(duplicateId),
    ]);
    if (!keep || !duplicate) throw new AdminError("not-found", "No such book.");
    if (keep.mergedInto || duplicate.mergedInto)
      throw new AdminError("failed-precondition", "Already merged.");
    const merged = mergedWork(keep, duplicate);
    // Corrections on the duplicate that filled a gap in the kept book move with
    // it, or the kept book's next provider refresh would drop them.
    const [keepOverride, duplicateOverride] = await Promise.all([
      this.store.getOverride(keepId),
      this.store.getOverride(duplicateId),
    ]);
    const carried = carriedOverride(keep, duplicateOverride);
    if (carried)
      await this.store.putOverride(
        keepId,
        keepOverride ? combineOverrides(carried, keepOverride) : carried,
      );
    await this.store.mergeWorks(merged, duplicateId, this.now().toISOString());
    return merged;
  }

  /** A reader says something about a book is wrong. */
  async report(
    uid: string,
    input: { workId: string; kind: ReportKind; message: string },
  ): Promise<{ id: string }> {
    if (
      !(await this.store.consumeRate(
        uid,
        "report",
        REPORTS_PER_MINUTE,
        this.now(),
      ))
    )
      throw new AdminError("resource-exhausted", "Too many reports.");
    const work = await this.store.getWork(input.workId);
    if (!work) throw new AdminError("not-found", "No such book.");
    const id = await this.store.addReport({
      workId: work.id,
      workTitle: work.title,
      kind: input.kind,
      message: input.message.trim(),
      uid,
      status: "open",
      createdAt: this.now().toISOString(),
      resolvedAt: null,
      resolvedBy: null,
    });
    return { id };
  }

  listReports(status: ReportStatus): Promise<CatalogReport[]> {
    return this.store.listReports(status, 100);
  }

  async resolveReport(
    admin: string,
    id: string,
    status: Exclude<ReportStatus, "open">,
  ): Promise<void> {
    const ok = await this.store.setReportStatus(
      id,
      status,
      admin,
      this.now().toISOString(),
    );
    if (!ok) throw new AdminError("not-found", "No such report.");
  }

  stats(): Promise<AdminStats> {
    return this.store.stats(this.now());
  }

  /** A new edition for [input]'s ISBN, unless the book already has it. */
  private async newEdition(
    workId: string,
    input: WorkInput,
    existing?: CatalogWork,
  ): Promise<CatalogEdition | null> {
    if (!input.isbn) return null;
    const isbn13 = normalizeIsbn(input.isbn);
    if (!isbn13) throw new AdminError("invalid-argument", "Invalid ISBN.");
    if (existing?.editions.some((e) => e.isbn13 === isbn13)) return null;
    const owner = await this.store.findByIsbn([isbn13]);
    if (owner && owner.workId !== workId)
      throw new AdminError(
        "already-exists",
        `Another book in the Hardcover catalog (${owner.workId}) already has ISBN ${isbn13}. Merge the two instead.`,
      );
    return {
      id: uuidv7(this.now().getTime()),
      workId,
      format: input.format ?? "paperback",
      isbn10: isbn13To10(isbn13),
      isbn13,
      publisher: input.publisher?.trim() || null,
      publishedDate: input.firstPublishedDate ?? null,
      pageCount: input.pageCount ?? null,
      audioDurationSec: null,
      language: input.language ?? null,
      coverUrl: input.coverUrl ?? null,
      providerIds: {},
    };
  }
}

/** The admin's typed [input] as a correction; absent fields are left out. */
export function overrideFromInput(
  input: WorkInput,
  admin: string,
  at: string,
): WorkOverride {
  const clean = (s: string | null | undefined) => {
    if (s === undefined) return undefined;
    return s?.trim() || null;
  };
  const o: WorkOverride = { updatedAt: at, updatedBy: admin };
  for (const field of OVERRIDE_FIELDS) {
    const value = input[field];
    if (value === undefined) continue;
    switch (field) {
      case "title":
        if (typeof value === "string" && value.trim()) o.title = value.trim();
        break;
      case "authors":
      case "genres":
        o[field] = (value as string[])
          .map((v) => v.trim())
          .filter((v) => v.length > 0);
        break;
      case "series":
        o.series = value as SeriesOverride | null;
        break;
      case "pageCount":
        o.pageCount = value as number | null;
        break;
      default:
        o[field] = clean(value as string | null);
    }
  }
  return o;
}

/** [keep] with [duplicate]'s editions and ids, and its gaps filled. */
/**
 * The fields of [duplicate]'s override that [mergedWork] copies onto [keep]
 * (those [keep] has no value for), or null if there are none.
 */
export function carriedOverride(
  keep: CatalogWork,
  duplicate: WorkOverride | null,
): WorkOverride | null {
  if (!duplicate) return null;
  const empty = (v: unknown) =>
    v === null || v === undefined || (Array.isArray(v) && v.length === 0);
  const out: Record<string, unknown> = {};
  for (const field of OVERRIDE_FIELDS) {
    if (field === "title" || duplicate[field] === undefined) continue;
    if (empty(keep[field])) out[field] = structuredClone(duplicate[field]);
  }
  if (Object.keys(out).length === 0) return null;
  return {
    ...out,
    updatedAt: duplicate.updatedAt,
    updatedBy: duplicate.updatedBy,
  } as WorkOverride;
}

export function mergedWork(
  keep: CatalogWork,
  duplicate: CatalogWork,
): CatalogWork {
  const out = structuredClone(keep);
  const isbns = new Set(out.editions.flatMap((e) => e.isbn13 ?? []));
  for (const e of duplicate.editions) {
    if (e.isbn13 && isbns.has(e.isbn13)) continue;
    if (out.editions.length >= 50) break;
    out.editions.push({ ...e, workId: keep.id });
    if (e.isbn13) isbns.add(e.isbn13);
  }
  out.providerIds = { ...duplicate.providerIds, ...keep.providerIds };
  const fill = <K extends keyof CatalogWork>(k: K) => {
    if (
      out[k] === null ||
      (Array.isArray(out[k]) && (out[k] as unknown[]).length === 0)
    ) {
      out[k] = structuredClone(duplicate[k]);
      if (duplicate.provenance[k as string])
        out.provenance[k as string] = duplicate.provenance[k as string]!;
    }
  };
  for (const k of [
    "subtitle",
    "description",
    "firstPublishedDate",
    "language",
    "coverUrl",
    "pageCount",
    "genres",
    "series",
    "authors",
  ] as const)
    fill(k);
  out.defaultEditionId ??= out.editions[0]?.id ?? null;
  return out;
}
