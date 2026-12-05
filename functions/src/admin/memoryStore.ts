import { MemoryCatalogStore } from "../catalog/store";
import type { CatalogWork } from "../catalog/types";
import type { WorkOverride } from "./overrides";
import type {
  AdminStats,
  AdminStore,
  CatalogReport,
  ReportStatus,
} from "./service";

/** In-memory admin store for tests. Same semantics as Firestore. */
export class MemoryAdminStore extends MemoryCatalogStore implements AdminStore {
  readonly reports = new Map<string, CatalogReport>();
  users = 0;
  daily = { isbnLookups: 0, searches: 0, providerFailures: 0 };
  private nextReport = 1;

  async putOverride(workId: string, override: WorkOverride) {
    this.overrides.set(workId, structuredClone(override));
  }

  async mergeWorks(keep: CatalogWork, duplicateId: string, at: string) {
    const duplicate = this.works.get(duplicateId);
    if (!duplicate) return;
    this.works.set(keep.id, structuredClone(keep));
    for (const e of keep.editions) {
      const hit = e.isbn13 ? this.isbnIndex.get(e.isbn13) : undefined;
      if (e.isbn13 && (!hit || hit.workId === duplicateId))
        this.isbnIndex.set(e.isbn13, { workId: keep.id, editionId: e.id });
    }
    for (const [k, v] of this.refIndex)
      if (v === duplicateId) this.refIndex.set(k, keep.id);
    duplicate.mergedInto = keep.id;
    duplicate.refreshedAt = at;
  }

  async addReport(report: Omit<CatalogReport, "id">) {
    const id = `r${this.nextReport++}`;
    this.reports.set(id, { id, ...report });
    return id;
  }

  async listReports(status: ReportStatus, limit: number) {
    return [...this.reports.values()]
      .filter((r) => r.status === status)
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .slice(0, limit)
      .map((r) => structuredClone(r));
  }

  async setReportStatus(
    id: string,
    status: ReportStatus,
    by: string,
    at: string,
  ) {
    const r = this.reports.get(id);
    if (!r) return false;
    Object.assign(r, { status, resolvedBy: by, resolvedAt: at });
    return true;
  }

  async stats(): Promise<AdminStats> {
    const works = [...this.works.values()];
    return {
      users: this.users,
      catalogWorks: works.filter((w) => !w.mergedInto).length,
      addedByAdmin: works.filter((w) => w.addedByAdmin).length,
      openReports: [...this.reports.values()].filter((r) => r.status === "open")
        .length,
      ...this.daily,
    };
  }
}
