import type { Firestore } from "firebase-admin/firestore";

/**
 * Which catalogue an admin's own searches, scans and book pages use:
 * `existing` (Hardcover's) or `chapter` (Chapter's first, then the existing
 * one). Every other reader always uses the existing one.
 */
export const CATALOG_SOURCES = ["existing", "chapter"] as const;
export type CatalogSource = (typeof CATALOG_SOURCES)[number];

/** One document per admin, by uid. Server-only (the rules' default deny). */
export const ADMIN_SETTINGS = "admin_settings";

export async function getCatalogSource(
  db: Firestore,
  uid: string,
): Promise<CatalogSource> {
  const snap = await db.collection(ADMIN_SETTINGS).doc(uid).get();
  return snap.get("catalogSource") === "chapter" ? "chapter" : "existing";
}

export async function setCatalogSource(
  db: Firestore,
  uid: string,
  source: CatalogSource,
): Promise<void> {
  await db
    .collection(ADMIN_SETTINGS)
    .doc(uid)
    .set({ catalogSource: source }, { merge: true });
}
