import { FieldPath, type Firestore } from "firebase-admin/firestore";

import {
  ChapterIsbnTaken,
  isbnHitsOf,
  type ChapterAuthor,
  type ChapterBook,
  type ChapterIsbnHit,
  type ChapterKind,
  type ChapterSeries,
  type ChapterStore,
  type LinkField,
  type RecordOf,
} from "./store";

/** Chapter's catalogue lives in its own collections, never the provider catalog's. */
export const CHAPTER_COLLECTIONS = {
  books: "chapter_works",
  authors: "chapter_authors",
  series: "chapter_series",
  isbn: "chapter_isbn",
} as const;
const C = CHAPTER_COLLECTIONS;

export class FirestoreChapterStore implements ChapterStore {
  constructor(private readonly db: Firestore) {}

  async get<K extends ChapterKind>(
    kind: K,
    id: string,
  ): Promise<RecordOf<K> | null> {
    const snap = await this.db.collection(C[kind]).doc(id).get();
    return snap.exists ? (snap.data() as RecordOf<K>) : null;
  }

  async saveBook(book: ChapterBook): Promise<void> {
    const bookRef = this.db.collection(C.books).doc(book.id);
    const hits = isbnHitsOf(book);
    await this.db.runTransaction(async (tx) => {
      const previousSnap = await tx.get(bookRef);
      const previous = previousSnap.exists
        ? isbnHitsOf(previousSnap.data() as ChapterBook)
        : new Map<string, ChapterIsbnHit>();
      const wanted = [...hits.keys()];
      const snaps = wanted.length
        ? await tx.getAll(
            ...wanted.map((i) => this.db.collection(C.isbn).doc(i)),
          )
        : [];
      snaps.forEach((snap, i) => {
        const owner = snap.exists ? (snap.data() as ChapterIsbnHit) : null;
        if (owner && owner.workId !== book.id)
          throw new ChapterIsbnTaken(wanted[i]!, owner.workId);
      });
      tx.set(bookRef, book);
      for (const [isbn, hit] of hits)
        tx.set(this.db.collection(C.isbn).doc(isbn), hit);
      for (const isbn of previous.keys())
        if (!hits.has(isbn)) tx.delete(this.db.collection(C.isbn).doc(isbn));
    });
  }

  async saveAuthor(author: ChapterAuthor): Promise<void> {
    await this.db.collection(C.authors).doc(author.id).set(author);
  }

  async saveSeries(series: ChapterSeries): Promise<void> {
    await this.db.collection(C.series).doc(series.id).set(series);
  }

  async deleteBook(id: string): Promise<void> {
    const bookRef = this.db.collection(C.books).doc(id);
    await this.db.runTransaction(async (tx) => {
      const snap = await tx.get(bookRef);
      if (!snap.exists) return;
      const isbns = [...isbnHitsOf(snap.data() as ChapterBook).keys()];
      const refs = isbns.map((i) => this.db.collection(C.isbn).doc(i));
      const owners = refs.length ? await tx.getAll(...refs) : [];
      owners.forEach((o, i) => {
        if (o.exists && (o.data() as ChapterIsbnHit).workId === id)
          tx.delete(refs[i]!);
      });
      tx.delete(bookRef);
    });
  }

  async deleteRecord(kind: "authors" | "series", id: string): Promise<void> {
    await this.db.collection(C[kind]).doc(id).delete();
  }

  async findByIsbn(code: string): Promise<ChapterIsbnHit | null> {
    const snap = await this.db.collection(C.isbn).doc(code).get();
    return snap.exists ? (snap.data() as ChapterIsbnHit) : null;
  }

  async findByName(kind: "authors" | "series", nameKey: string) {
    const snap = await this.db
      .collection(C[kind])
      .where("nameKey", "==", nameKey)
      .limit(10)
      .get();
    return snap.docs.map((d) => d.data()) as ChapterAuthor[] | ChapterSeries[];
  }

  async booksLinkedTo(
    field: LinkField,
    id: string,
    limit: number,
    after?: string,
  ): Promise<ChapterBook[]> {
    let query = this.db
      .collection(C.books)
      .where(field, "array-contains", id)
      .orderBy(FieldPath.documentId());
    if (after !== undefined) query = query.startAfter(after);
    const snap = await query.limit(limit).get();
    return snap.docs.map((d) => d.data() as ChapterBook);
  }

  async booksContaining(ids: string[], limit: number): Promise<ChapterBook[]> {
    const found = new Map<string, ChapterBook>();
    // `array-contains-any` takes at most 30 values.
    for (let i = 0; i < ids.length && found.size < limit; i += 30) {
      const snap = await this.db // NOSONAR: groups in turn, few per series
        .collection(C.books)
        .where("contains", "array-contains-any", ids.slice(i, i + 30))
        .limit(limit)
        .get();
      for (const d of snap.docs) found.set(d.id, d.data() as ChapterBook);
    }
    return [...found.values()].slice(0, limit);
  }

  async booksWithDriveFiles(
    ids: string[],
    limit: number,
  ): Promise<ChapterBook[]> {
    const found = new Map<string, ChapterBook>();
    // `array-contains-any` takes at most 30 values.
    for (let i = 0; i < ids.length && found.size < limit; i += 30) {
      const snap = await this.db // NOSONAR: groups in turn, few per edition
        .collection(C.books)
        .where("driveFileIds", "array-contains-any", ids.slice(i, i + 30))
        .limit(limit)
        .get();
      for (const d of snap.docs) found.set(d.id, d.data() as ChapterBook);
    }
    return [...found.values()].slice(0, limit);
  }

  async listNewest<K extends ChapterKind>(
    kind: K,
    limit: number,
  ): Promise<RecordOf<K>[]> {
    const snap = await this.db
      .collection(C[kind])
      .orderBy("createdAt", "desc")
      .limit(limit)
      .get();
    return snap.docs.map((d) => d.data() as RecordOf<K>);
  }

  async findByKey<K extends ChapterKind>(
    kind: K,
    key: string,
    limit: number,
  ): Promise<RecordOf<K>[]> {
    const snap = await this.db
      .collection(C[kind])
      .where("searchKeys", "array-contains", key)
      .limit(limit)
      .get();
    return snap.docs.map((d) => d.data() as RecordOf<K>);
  }

  async count(kind: ChapterKind): Promise<number> {
    const snap = await this.db.collection(C[kind]).count().get();
    return snap.data().count;
  }
}
