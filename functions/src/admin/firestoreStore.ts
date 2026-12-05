import { FieldValue, type Firestore } from "firebase-admin/firestore";

import { FirestoreCatalogStore } from "../catalog/firestoreStore";
import type { CatalogWork } from "../catalog/types";
import type { WorkOverride } from "./overrides";
import type {
  AdminStats,
  AdminStore,
  CatalogReport,
  ReportStatus,
} from "./service";

const C = {
  works: "catalog_works",
  overrides: "catalog_overrides",
  isbn: "catalog_isbn",
  index: "catalog_providerIndex",
  reports: "catalog_reports",
  stats: "ops_stats",
  users: "users",
} as const;

/** `ops_stats/{yyyy-mm-dd}` for [date] in UTC. */
export function statsDay(date: Date): string {
  return date.toISOString().slice(0, 10);
}

/**
 * Adds to today's server-side counters. Best effort: a failed count never
 * fails the reader's request.
 */
export async function bumpStat(
  db: Firestore,
  field: "isbnLookups" | "searches" | "providerFailures",
  now = new Date(),
): Promise<void> {
  try {
    await db
      .collection(C.stats)
      .doc(statsDay(now))
      .set({ [field]: FieldValue.increment(1) }, { merge: true });
  } catch {
    // Counting is not worth an error.
  }
}

export class FirestoreAdminStore
  extends FirestoreCatalogStore
  implements AdminStore
{
  constructor(private readonly firestore: Firestore) {
    super(firestore);
  }

  async putOverride(workId: string, override: WorkOverride): Promise<void> {
    await this.firestore.collection(C.overrides).doc(workId).set(override);
  }

  async mergeWorks(
    keep: CatalogWork,
    duplicateId: string,
    at: string,
  ): Promise<void> {
    const db = this.firestore;
    const isbnRefs = keep.editions
      .filter((e) => e.isbn13)
      .map((e) => [e, db.collection(C.isbn).doc(e.isbn13!)] as const);
    await db.runTransaction(async (tx) => {
      const isbnSnaps = isbnRefs.length
        ? await tx.getAll(...isbnRefs.map(([, r]) => r))
        : [];
      const indexSnaps = await tx.get(
        db.collection(C.index).where("internalId", "==", duplicateId),
      );
      tx.set(db.collection(C.works).doc(keep.id), keep);
      isbnRefs.forEach(([edition, ref], i) => {
        const snap = isbnSnaps[i];
        if (!snap?.exists || snap.get("workId") === duplicateId)
          tx.set(ref, { workId: keep.id, editionId: edition.id });
      });
      for (const doc of indexSnaps.docs)
        tx.update(doc.ref, { internalId: keep.id });
      tx.update(db.collection(C.works).doc(duplicateId), {
        mergedInto: keep.id,
        refreshedAt: at,
      });
    });
  }

  async addReport(report: Omit<CatalogReport, "id">): Promise<string> {
    const ref = await this.firestore.collection(C.reports).add(report);
    return ref.id;
  }

  async listReports(
    status: ReportStatus,
    limit: number,
  ): Promise<CatalogReport[]> {
    const snap = await this.firestore
      .collection(C.reports)
      .where("status", "==", status)
      .orderBy("createdAt", "desc")
      .limit(limit)
      .get();
    return snap.docs.map((d) => ({ id: d.id, ...d.data() }) as CatalogReport);
  }

  async setReportStatus(
    id: string,
    status: ReportStatus,
    by: string,
    at: string,
  ): Promise<boolean> {
    const ref = this.firestore.collection(C.reports).doc(id);
    return this.firestore.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) return false;
      tx.update(ref, { status, resolvedBy: by, resolvedAt: at });
      return true;
    });
  }

  async stats(today: Date): Promise<AdminStats> {
    const db = this.firestore;
    const count = async (q: FirebaseFirestore.Query) =>
      (await q.count().get()).data().count;
    const days = Array.from({ length: 7 }, (_, i) =>
      db
        .collection(C.stats)
        .doc(statsDay(new Date(today.getTime() - i * 86_400_000))),
    );
    const [users, works, merged, byAdmin, openReports, daily] =
      await Promise.all([
        count(db.collection(C.users)),
        count(db.collection(C.works)),
        count(db.collection(C.works).where("mergedInto", "!=", null)),
        count(db.collection(C.works).where("addedByAdmin", "==", true)),
        count(db.collection(C.reports).where("status", "==", "open")),
        db.getAll(...days),
      ]);
    const sum = (field: string) =>
      daily.reduce((total, d) => total + ((d.get(field) as number) ?? 0), 0);
    return {
      users,
      catalogWorks: works - merged,
      addedByAdmin: byAdmin,
      openReports,
      isbnLookups: sum("isbnLookups"),
      searches: sum("searches"),
      providerFailures: sum("providerFailures"),
    };
  }
}
