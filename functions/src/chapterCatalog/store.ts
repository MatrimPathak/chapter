/**
 * Chapter's own catalogue: books, authors and series an admin adds, kept
 * apart from the catalog cached from Hardcover and the other providers
 * (`catalog_*`). No provider reads or writes it. It is built up in the admin
 * tools, and only admins can use it in the app (reader.ts), until readers
 * switch over to it.
 */
import type { CatalogEdition, CatalogWork } from "../catalog/types";
import type { RichDocument } from "./rich";

interface Stamped {
  createdAt: string;
  createdBy: string;
  updatedAt: string;
  updatedBy: string;
  /** Word prefixes for search (see service.ts `searchKeysOf`). */
  searchKeys: string[];
}

export const CONTRIBUTOR_ROLES = [
  "narrator",
  "illustrator",
  "translator",
] as const;
export type ContributorRole = (typeof CONTRIBUTOR_ROLES)[number];

/** Someone besides the author who made an edition: a narrator, illustrator or translator. */
export interface Contributor {
  name: string;
  role: ContributorRole;
}

export interface ChapterEdition extends CatalogEdition {
  /**
   * This edition's own title, subtitle and description; null = the book's,
   * except on a translation (see translations.ts).
   */
  title: string | null;
  subtitle: string | null;
  description: string | null;
  descriptionRich: RichDocument | null;
  contributors: Contributor[];
  /**
   * On an audio edition: the Google Drive file ids of its audio, in playing
   * order, from "Anyone with the link" share links. Prologue streams them.
   * Absent on older editions and on every other format.
   */
  driveFileIds?: string[];
}

/**
 * On a part of a book also published as one volume: that book, and what the
 * part shows when it has none of its own (see parts.ts).
 */
export interface PartLink extends Pick<
  CatalogWork,
  "title" | "coverUrl" | "description"
> {
  bookId: string;
  /** From 1. */
  number: number;
  descriptionRich: RichDocument | null;
}

/** A book: a catalog work plus its links, tags and who made it. */
export interface ChapterBook
  extends
    Omit<CatalogWork, "editions" | "single" | "parts" | "partNumber">,
    Stamped {
  editions: ChapterEdition[];
  /** The description as rich text; `description` holds its plain text. */
  descriptionRich: RichDocument | null;
  /** "Enemies to lovers", "Found family"; genres and moods are pills too. */
  tropes: string[];
  /** "Cosy", "Dark", "Hopeful". */
  moods: string[];
  /** Every author's id, for an author's books. */
  authorIds: string[];
  /** Every series' id, for a series' books. */
  seriesIds: string[];
  partOf?: PartLink | null;
  /** [partOf]'s id, for a book's parts. */
  partOfIds?: string[];
  /**
   * The books this one collects, by id: Find Me holds Shadow Me and Reveal
   * Me. A reader with this book has read, or owns, each of them.
   */
  contains?: string[];
  /**
   * Every edition's Google Drive file ids, for refusing a file that's
   * already on another book (TD-80).
   */
  driveFileIds?: string[];
}

export interface ChapterAuthor extends Stamped {
  id: string;
  name: string;
  /** The name lower-cased without accents, to link a typed name to it. */
  nameKey: string;
  /** Tells two authors of the same name apart, e.g. "the historian". */
  disambiguation: string | null;
  bio: string | null;
  /** The bio as rich text; `bio` holds its plain text. */
  bioRich: RichDocument | null;
  photoUrl: string | null;
  photoCredit: string | null;
  /** YYYY, YYYY-MM or YYYY-MM-DD. */
  birthDate: string | null;
  deathDate: string | null;
}

export interface ChapterSeries extends Stamped {
  id: string;
  name: string;
  nameKey: string;
  description: string | null;
  descriptionRich: RichDocument | null;
  /** Every book is out; null when unknown. */
  isCompleted: boolean | null;
  /** Main books planned in all, when known. */
  plannedCount: number | null;
}

export type ChapterKind = "books" | "authors" | "series";
export type ChapterRecord = ChapterBook | ChapterAuthor | ChapterSeries;
export type RecordOf<K extends ChapterKind> = K extends "books"
  ? ChapterBook
  : K extends "authors"
    ? ChapterAuthor
    : ChapterSeries;

export interface ChapterIsbnHit {
  workId: string;
  editionId: string;
}

/** Another book of Chapter's catalogue already has [code], an ISBN-13 or ASIN. */
export class ChapterIsbnTaken extends Error {
  constructor(
    readonly code: string,
    readonly workId: string,
  ) {
    super(`${code} already belongs to ${workId}`);
  }
}

/** What [ChapterStore.booksLinkedTo] can look up. */
export type LinkField = "authorIds" | "seriesIds" | "partOfIds";

/** Persistence for Chapter's catalogue: Firestore in production, memory in tests. */
export interface ChapterStore {
  get<K extends ChapterKind>(kind: K, id: string): Promise<RecordOf<K> | null>;
  /**
   * Writes [book] and keeps the ISBN index in step with its editions (new
   * ISBNs claimed, removed ones freed), in one transaction. Throws
   * [ChapterIsbnTaken] when another book already has one of them.
   */
  saveBook(book: ChapterBook): Promise<void>;
  saveAuthor(author: ChapterAuthor): Promise<void>;
  saveSeries(series: ChapterSeries): Promise<void>;
  /** Removes a book and frees its ISBNs, in one transaction. */
  deleteBook(id: string): Promise<void>;
  deleteRecord(kind: "authors" | "series", id: string): Promise<void>;
  /** By ISBN-13 or ASIN: one index, as their lengths differ. */
  findByIsbn(code: string): Promise<ChapterIsbnHit | null>;
  /** Authors or series whose `nameKey` is exactly [nameKey]. */
  findByName(
    kind: "authors" | "series",
    nameKey: string,
  ): Promise<ChapterAuthor[] | ChapterSeries[]>;
  /**
   * Books linked to an author (`authorIds`) or a series (`seriesIds`), or
   * parts of a book (`partOfIds`), in id order; with [after], those after that book id (for reading in pages).
   */
  booksLinkedTo(
    field: LinkField,
    id: string,
    limit: number,
    after?: string,
  ): Promise<ChapterBook[]>;
  /** Books whose `contains` names any of [ids], at most [limit]. */
  booksContaining(ids: string[], limit: number): Promise<ChapterBook[]>;
  /** Books with any of the Google Drive files [ids], at most [limit]. */
  booksWithDriveFiles(ids: string[], limit: number): Promise<ChapterBook[]>;
  /** Newest first. */
  listNewest<K extends ChapterKind>(
    kind: K,
    limit: number,
  ): Promise<RecordOf<K>[]>;
  /** Records whose `searchKeys` contain [key]. */
  findByKey<K extends ChapterKind>(
    kind: K,
    key: string,
    limit: number,
  ): Promise<RecordOf<K>[]>;
  count(kind: ChapterKind): Promise<number>;
}

export class MemoryChapterStore implements ChapterStore {
  readonly books = new Map<string, ChapterBook>();
  readonly authors = new Map<string, ChapterAuthor>();
  readonly series = new Map<string, ChapterSeries>();
  readonly isbns = new Map<string, ChapterIsbnHit>();

  private table<K extends ChapterKind>(kind: K): Map<string, RecordOf<K>> {
    const tables = {
      books: this.books,
      authors: this.authors,
      series: this.series,
    };
    return tables[kind] as Map<string, RecordOf<K>>;
  }

  async get<K extends ChapterKind>(kind: K, id: string) {
    const r = this.table(kind).get(id);
    return r ? structuredClone(r) : null;
  }

  async saveBook(book: ChapterBook) {
    const hits = isbnHitsOf(book);
    for (const isbn of hits.keys()) {
      const owner = this.isbns.get(isbn);
      if (owner && owner.workId !== book.id)
        throw new ChapterIsbnTaken(isbn, owner.workId);
    }
    const previous = this.books.get(book.id);
    if (previous)
      for (const isbn of isbnHitsOf(previous).keys())
        if (!hits.has(isbn)) this.isbns.delete(isbn);
    for (const [isbn, hit] of hits) this.isbns.set(isbn, hit);
    this.books.set(book.id, structuredClone(book));
  }

  async saveAuthor(author: ChapterAuthor) {
    this.authors.set(author.id, structuredClone(author));
  }

  async saveSeries(series: ChapterSeries) {
    this.series.set(series.id, structuredClone(series));
  }

  async deleteBook(id: string) {
    const book = this.books.get(id);
    if (!book) return;
    for (const isbn of isbnHitsOf(book).keys())
      if (this.isbns.get(isbn)?.workId === id) this.isbns.delete(isbn);
    this.books.delete(id);
  }

  async deleteRecord(kind: "authors" | "series", id: string) {
    this.table(kind).delete(id);
  }

  async findByIsbn(code: string) {
    return this.isbns.get(code) ?? null;
  }

  async findByName(kind: "authors" | "series", nameKey: string) {
    return [...this.table(kind).values()]
      .filter((r) => r.nameKey === nameKey)
      .map((r) => structuredClone(r)) as ChapterAuthor[] | ChapterSeries[];
  }

  async booksLinkedTo(
    field: LinkField,
    id: string,
    limit: number,
    after?: string,
  ) {
    return [...this.books.values()]
      .filter((b) => b[field]?.includes(id))
      .filter((b) => after === undefined || b.id > after)
      .sort((a, b) => (a.id < b.id ? -1 : 1))
      .slice(0, limit)
      .map((b) => structuredClone(b));
  }

  async booksContaining(ids: string[], limit: number) {
    return [...this.books.values()]
      .filter((b) => b.contains?.some((id) => ids.includes(id)))
      .sort((a, b) => (a.id < b.id ? -1 : 1))
      .slice(0, limit)
      .map((b) => structuredClone(b));
  }

  async booksWithDriveFiles(ids: string[], limit: number) {
    return [...this.books.values()]
      .filter((b) => b.driveFileIds?.some((id) => ids.includes(id)))
      .sort((a, b) => (a.id < b.id ? -1 : 1))
      .slice(0, limit)
      .map((b) => structuredClone(b));
  }

  async listNewest<K extends ChapterKind>(kind: K, limit: number) {
    return [...this.table(kind).values()]
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .slice(0, limit)
      .map((r) => structuredClone(r));
  }

  async findByKey<K extends ChapterKind>(kind: K, key: string, limit: number) {
    return [...this.table(kind).values()]
      .filter((r) => r.searchKeys.includes(key))
      .slice(0, limit)
      .map((r) => structuredClone(r));
  }

  async count(kind: ChapterKind) {
    return this.table(kind).size;
  }
}

/** Each ISBN-13 and ASIN of [book]'s editions with the edition that has it. */
export function isbnHitsOf(book: ChapterBook): Map<string, ChapterIsbnHit> {
  const out = new Map<string, ChapterIsbnHit>();
  for (const e of book.editions)
    for (const code of [e.isbn13, e.asin])
      if (code && !out.has(code))
        out.set(code, { workId: book.id, editionId: e.id });
  return out;
}
