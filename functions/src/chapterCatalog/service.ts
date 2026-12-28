/**
 * Adds, edits and finds books, authors and series in Chapter's own catalogue
 * (see store.ts). It never touches the provider catalog, so an ISBN
 * Hardcover already has is no conflict here: only another book of Chapter's
 * catalogue can hold it.
 */
import { AdminError } from "../admin/service";
import { uuidv7 } from "../catalog/ids";
import { isbn13To10, normalizeIsbn } from "../catalog/isbn";
import {
  CHAPTER_SOURCE,
  type CatalogAuthorRef,
  type CatalogSeriesRef,
  type EditionFormat,
} from "../catalog/types";
import { isAudio, normalizeAsin, usesAsin } from "./asin";
import { DRIVE_FILE_ID, MAX_DRIVE_FILES } from "./drive";
import { richValues, type RichDocument } from "./rich";
import {
  ChapterIsbnTaken,
  type ChapterAuthor,
  type ChapterBook,
  type ChapterEdition,
  type ChapterKind,
  type Contributor,
  type ChapterSeries,
  type ChapterStore,
  type LinkField,
} from "./store";
import { inheritFrom } from "./parts";
import {
  coverOf,
  isTranslation,
  keepTranslatedText,
  pagesOf,
  shownTranslation,
  textOf,
} from "./translations";

// ─── Inputs (absent fields are left as they are; null clears) ───

export interface SeriesLinkInput {
  name: string;
  position: number | null;
  /** How the number is shown when it isn't plain, e.g. "0.5" or "1-3". */
  label?: string | null;
  /** A main entry (counted in the series); defaults to a whole number. */
  isPrimary?: boolean;
  /** The series meant, when several share the name; "new" for a new one. */
  seriesId?: string;
}

/** A name, or a name with the author meant (an id, or "new" for a new one). */
export type AuthorLinkInput = string | { name: string; id: string };

/** One of several records sharing a typed name. */
export interface NameChoice {
  id: string;
  name: string;
  /** What tells it apart: a note, life dates or a description. */
  detail: string | null;
  bookCount: number;
}

export interface EditionInput {
  format?: EditionFormat;
  /** Dropped from Audible and Kindle editions, which have an ASIN. */
  isbn?: string | null;
  /** Kept only on Audible and Kindle editions. */
  asin?: string | null;
  publisher?: string | null;
  publishedDate?: string | null;
  pageCount?: number | null;
  audioDurationSec?: number | null;
  language?: string | null;
  coverUrl?: string | null;
  /** Audio editions only; [] removes them. Dropped from other formats. */
  driveFileIds?: string[];
  contributors?: Contributor[];
  /** This edition's own, which a translation needs; else empty = the book's. */
  title?: string | null;
  subtitle?: string | null;
  description?: string | null;
  descriptionRich?: RichDocument | null;
}

export interface BookInput {
  title?: string;
  subtitle?: string | null;
  authors?: AuthorLinkInput[];
  description?: string | null;
  /** Wins over [description], which then holds its plain text. */
  descriptionRich?: RichDocument | null;
  firstPublishedDate?: string | null;
  /** The original language, which the title and description are in. */
  language?: string | null;
  genres?: string[];
  tropes?: string[];
  moods?: string[];
  series?: SeriesLinkInput[];
  coverUrl?: string | null;
  pageCount?: number | null;
  defaultEditionId?: string | null;
  /**
   * Makes this a part of another book, whose authors, series, genres and
   * language it then has ([number] defaults to the next); null: on its own.
   */
  partOf?: { bookId: string; number?: number } | null;
  /**
   * The books this one collects (Find Me: Shadow Me and Reveal Me), by id,
   * in place of those it had; null or empty: none.
   */
  contains?: string[] | null;
  /** When adding a book: its editions, the first becoming the default. */
  editions?: EditionInput[];
  /** When adding a book: one edition (what the app sends). */
  edition?: EditionInput;
}

export interface AuthorInput {
  name?: string;
  disambiguation?: string | null;
  bio?: string | null;
  bioRich?: RichDocument | null;
  photoUrl?: string | null;
  photoCredit?: string | null;
  birthDate?: string | null;
  deathDate?: string | null;
}

export interface SeriesInput {
  name?: string;
  description?: string | null;
  descriptionRich?: RichDocument | null;
  isCompleted?: boolean | null;
  plannedCount?: number | null;
}

// ─── Outputs ───

/** What the admin tools get back: a record without its search fields. */
export type BookView = Omit<ChapterBook, "searchKeys">;
export type AuthorView = Omit<ChapterAuthor, "searchKeys" | "nameKey">;
export type SeriesView = Omit<ChapterSeries, "searchKeys" | "nameKey">;

/** A book in a list: an author's books, a series' entries, search results. */
export interface BookSummary {
  id: string;
  title: string;
  subtitle: string | null;
  authors: string[];
  coverUrl: string | null;
  firstPublishedYear: number | null;
  seriesName: string | null;
  seriesPosition: number | null;
  pageCount: number | null;
  /** On a part: the book it's a part of, and which part. */
  partOf: string | null;
  partNumber: number | null;
  editionCount: number;
}

export interface AuthorPage {
  author: AuthorView;
  /** Oldest first. */
  books: BookSummary[];
}

export interface SeriesEntry {
  book: BookSummary;
  position: number | null;
  positionLabel: string | null;
  isPrimary: boolean;
  /** The ids of the books that collect this one (Find Me for Shadow Me). */
  collectedIn: string[];
  /** Their titles, in the same order: what "In Find Me" names. */
  collectedInTitles: string[];
  /** Its editions, in the book's order: the chips under it. */
  editions: EditionSummary[];
}

/** An edition in a list: what its chip and hover card show. */
export interface EditionSummary {
  id: string;
  format: ChapterEdition["format"];
  /** Its own title, else the book's. */
  title: string;
  isbn13: string | null;
  isbn10: string | null;
  asin: string | null;
  coverUrl: string | null;
  publishedDate: string | null;
  language: string | null;
}

export interface SeriesPage {
  series: SeriesView;
  /** In reading order; unnumbered last. */
  entries: SeriesEntry[];
  primaryCount: number;
  /** The author of most main entries. */
  author: string | null;
}

const MAX_EDITIONS = 50;
const MAX_PARTS = 20;
/** The most books one book can collect. */
const MAX_CONTAINED = 20;
const MAX_RESULTS = 50;
/** An author or series with more books than this isn't listed in full. */
const MAX_LINKED = 500;
/** Longer words are matched on their first letters only. */
const MAX_KEY_LENGTH = 20;
const MAX_KEYS = 400;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const NOT_FOUND = {
  books: "That book isn't in your catalogue.",
  authors: "That author isn't in your catalogue.",
  series: "That series isn't in your catalogue.",
} as const;

function newBook(
  admin: string,
  at: string,
  givenTitle: string | undefined,
): ChapterBook {
  const title = givenTitle?.trim();
  if (!title) throw new AdminError("invalid-argument", "A title is needed.");
  return {
    id: uuidv7(Date.parse(at)),
    title,
    subtitle: null,
    authors: [],
    description: null,
    descriptionRich: null,
    firstPublishedDate: null,
    language: null,
    genres: [],
    series: [],
    coverUrl: null,
    pageCount: null,
    defaultEditionId: null,
    editions: [],
    providerIds: {},
    provenance: {},
    refreshedAt: at,
    addedByAdmin: true,
    tropes: [],
    moods: [],
    authorIds: [],
    seriesIds: [],
    createdAt: at,
    createdBy: admin,
    updatedAt: at,
    updatedBy: admin,
    searchKeys: [],
  };
}

/** Makes a part a book of its own. */
function unlink(book: ChapterBook): void {
  book.partOf = null;
  // Its number was the main book's, so it stays uncounted until edited.
  for (const s of book.series) s.positionLabel = positionLabelOf(s.position);
}

export class ChapterCatalogService {
  constructor(
    private readonly store: ChapterStore,
    private readonly now: () => Date = () => new Date(),
  ) {}

  // ─── Books ───

  /** Adds a book ([id] absent) or edits one. */
  async upsertBook(
    admin: string,
    id: string | undefined,
    input: BookInput,
  ): Promise<BookView> {
    const at = this.now().toISOString();
    const book = id
      ? await this.mustGet("books", id)
      : newBook(admin, at, input.title);
    const before = structuredClone(book);
    const link = input.partOf === undefined ? book.partOf : input.partOf;
    const whole = link ? await this.wholeFor(book, link) : null;
    await this.applyBookInput(
      book,
      whole ? without(input, "authors", "series", "genres", "language") : input,
      admin,
      at,
    );
    if (whole) inheritFrom(book, whole.book, whole.number);
    else if (book.partOf) unlink(book);
    if (input.contains !== undefined)
      book.contains = await this.containedFor(book, input.contains ?? []);
    if (id) keepTranslatedText(book, before);
    else await this.addFirstEditions(book, input);
    return this.saveWithParts(book, admin, at);
  }

  /** The editions a new [book] comes with, and what it takes from them. */
  private async addFirstEditions(
    book: ChapterBook,
    input: BookInput,
  ): Promise<void> {
    const firsts = input.editions ?? (input.edition ? [input.edition] : []);
    if (firsts.length > MAX_EDITIONS)
      throw new AdminError(
        "invalid-argument",
        `A book can have at most ${MAX_EDITIONS} editions.`,
      );
    for (const e of firsts) {
      // An edition without its own cover shows the book's, so a later
      // change to the book's cover reaches it: none is copied here.
      // One at a time: each checks its ISBN against the ones before it.
      const edition = await this.editionFrom(book, undefined, e); // NOSONAR
      book.editions.push(edition);
      book.defaultEditionId ??= edition.id;
    }
    // A new book's page count, language and cover come from its first
    // edition when the book itself doesn't give them.
    const lead = book.editions[0];
    if (!lead) return;
    // An audiobook has no pages, so the first edition that does.
    book.pageCount ??=
      book.editions.find((e) => e.pageCount)?.pageCount ?? null;
    // A part's language is the single volume's.
    if (!book.partOf) book.language ??= lead.language ?? null;
    book.coverUrl ??= lead.coverUrl ?? null;
    for (const e of book.editions) requireOwnTitle(book, e);
  }

  /** Adds an edition ([editionId] absent) to a book, or edits one. */
  async saveEdition(
    admin: string,
    workId: string,
    editionId: string | undefined,
    input: EditionInput,
  ): Promise<BookView> {
    const book = await this.mustGet("books", workId);
    const at = this.now().toISOString();
    const index = editionId
      ? book.editions.findIndex((e) => e.id === editionId)
      : -1;
    if (editionId && index < 0)
      throw new AdminError("not-found", "That edition isn't on this book.");
    if (!editionId && book.editions.length >= MAX_EDITIONS)
      throw new AdminError(
        "failed-precondition",
        `A book can have at most ${MAX_EDITIONS} editions.`,
      );
    const edition = await this.editionFrom(
      book,
      index >= 0 ? book.editions[index] : undefined,
      input,
    );
    requireOwnTitle(book, edition);
    if (index >= 0) book.editions[index] = edition;
    else book.editions.push(edition);
    book.defaultEditionId ??= edition.id;
    return this.saveWithParts(book, admin, at);
  }

  async removeEdition(
    admin: string,
    workId: string,
    editionId: string,
  ): Promise<BookView> {
    const book = await this.mustGet("books", workId);
    if (!book.editions.some((e) => e.id === editionId))
      throw new AdminError("not-found", "That edition isn't on this book.");
    book.editions = book.editions.filter((e) => e.id !== editionId);
    if (book.defaultEditionId === editionId)
      book.defaultEditionId = book.editions[0]?.id ?? null;
    return this.saveWithParts(book, admin, this.now().toISOString());
  }

  // ─── Parts ───

  /** The parts of a book, in order. */
  async partsOf(id: string): Promise<ChapterBook[]> {
    const parts = await this.store.booksLinkedTo("partOfIds", id, MAX_LINKED);
    return parts.sort((a, b) => a.partOf!.number - b.partOf!.number);
  }

  async listParts(id: string): Promise<BookSummary[]> {
    return (await this.partsOf(id)).map((b) => summaryOf(b));
  }

  /** The book [part] is to be a part of, and its number there, checked. */
  private async wholeFor(
    part: ChapterBook,
    link: { bookId: string; number?: number },
  ): Promise<{ book: ChapterBook; number: number }> {
    const refuse = (why: string) => new AdminError("failed-precondition", why);
    if (link.bookId === part.id)
      throw refuse("A book can't be a part of itself.");
    const book = await this.mustGet("books", link.bookId);
    if (book.partOf)
      throw refuse(
        `“${book.title}” is itself a part of “${book.partOf.title}”.`,
      );
    if ((await this.partsOf(part.id)).length > 0)
      throw refuse(
        `“${part.title}” has parts of its own. Take them off first.`,
      );
    const others = (await this.partsOf(book.id)).filter(
      (b) => b.id !== part.id,
    );
    if (others.length >= MAX_PARTS)
      throw refuse(`A book can have at most ${MAX_PARTS} parts.`);
    const number =
      link.number ?? Math.max(0, ...others.map((b) => b.partOf!.number)) + 1;
    const taken = others.find((b) => b.partOf!.number === number);
    if (taken) throw refuse(`“${taken.title}” is already part ${number}.`);
    return { book, number };
  }

  /** The books [book] is to collect, checked: each once, and in the catalogue. */
  private async containedFor(
    book: ChapterBook,
    ids: string[],
  ): Promise<string[]> {
    const refuse = (why: string) => new AdminError("failed-precondition", why);
    const unique = [...new Set(ids)];
    if (unique.includes(book.id)) throw refuse("A book can't contain itself.");
    if (unique.length > MAX_CONTAINED)
      throw refuse(`A book can contain at most ${MAX_CONTAINED} books.`);
    if (unique.length > 0) {
      const holder = (await this.store.booksContaining([book.id], 1))[0];
      if (holder)
        throw refuse(
          `“${book.title}” is collected in “${holder.title}”, so it can't collect books itself.`,
        );
    }
    for (const id of unique) {
      const other = await this.store.get("books", id); // NOSONAR: few, in turn
      if (!other)
        throw new AdminError("not-found", "That book isn't in the catalogue.");
      if (other.contains?.length)
        throw refuse(`“${other.title}” collects other books itself.`);
    }
    return unique;
  }

  /** The books [id] collects, as summaries, in the order they were added. */
  async listContained(id: string): Promise<BookSummary[]> {
    const book = await this.mustGet("books", id);
    const found = await Promise.all(
      (book.contains ?? []).map((c) => this.store.get("books", c)),
    );
    return found.flatMap((b) => (b ? [summaryOf(b)] : []));
  }

  /** Saves [book], and its parts when what they take from it changed. */
  private async saveWithParts(
    book: ChapterBook,
    admin: string,
    at: string,
  ): Promise<BookView> {
    const saved = await this.saveBook(book, admin, at);
    await Promise.all(
      (await this.partsOf(book.id)).map(async (part) => {
        const before = structuredClone(part);
        inheritFrom(part, saved, part.partOf!.number);
        keepTranslatedText(part, before);
        await this.saveBook(part, admin, at);
      }),
    );
    return viewOfBook(saved);
  }

  // ─── Authors and series ───

  /** Adds an author ([id] absent) or edits one; a new name reaches their books. */
  async upsertAuthor(
    admin: string,
    id: string | undefined,
    input: AuthorInput,
  ): Promise<AuthorView> {
    const at = this.now().toISOString();
    const author = id
      ? await this.mustGet("authors", id)
      : this.newAuthor(admin, at, requireName(input.name));
    const renamed =
      input.name !== undefined && input.name.trim() !== author.name;
    if (input.name !== undefined) setName(author, requireName(input.name));
    for (const f of ["disambiguation", "photoUrl", "photoCredit"] as const)
      if (input[f] !== undefined) author[f] = clean(input[f]);
    const bio = richValues(input.bio, input.bioRich);
    if (bio) {
      author.bio = bio.plain;
      author.bioRich = bio.rich;
    }
    if (input.birthDate !== undefined) author.birthDate = input.birthDate;
    if (input.deathDate !== undefined) author.deathDate = input.deathDate;
    stamp(author, admin, at);
    await this.store.saveAuthor(author);
    if (id && renamed) {
      const books = await this.allLinkedBooks("authorIds", id);
      await Promise.all(
        books.map((book) => {
          book.authors = book.authors.map((a) =>
            a.id === id ? { ...a, name: author.name } : a,
          );
          return this.saveBook(book, admin, at);
        }),
      );
    }
    return viewOfNamed(author);
  }

  /** Every book linked to [id], read [MAX_LINKED] at a time. */
  private async allLinkedBooks(
    field: LinkField,
    id: string,
  ): Promise<ChapterBook[]> {
    const all: ChapterBook[] = [];
    let after: string | undefined;
    for (;;) {
      const page = await this.store.booksLinkedTo(field, id, MAX_LINKED, after);
      all.push(...page);
      if (page.length < MAX_LINKED) return all;
      after = page.at(-1)!.id;
    }
  }

  /** Adds a series ([id] absent) or edits one; a new name reaches its books. */
  async upsertSeries(
    admin: string,
    id: string | undefined,
    input: SeriesInput,
  ): Promise<SeriesView> {
    const at = this.now().toISOString();
    const series = id
      ? await this.mustGet("series", id)
      : this.newSeries(admin, at, requireName(input.name));
    const renamed =
      input.name !== undefined && input.name.trim() !== series.name;
    if (input.name !== undefined) setName(series, requireName(input.name));
    const description = richValues(input.description, input.descriptionRich);
    if (description) {
      series.description = description.plain;
      series.descriptionRich = description.rich;
    }
    if (input.isCompleted !== undefined) series.isCompleted = input.isCompleted;
    if (input.plannedCount !== undefined)
      series.plannedCount = input.plannedCount;
    stamp(series, admin, at);
    await this.store.saveSeries(series);
    if (id && renamed) {
      const books = await this.allLinkedBooks("seriesIds", id);
      await Promise.all(
        books.map((book) => {
          book.series = book.series.map((s) =>
            s.seriesId === id ? { ...s, name: series.name } : s,
          );
          return this.saveBook(book, admin, at);
        }),
      );
    }
    return viewOfNamed(series);
  }

  // ─── Deleting ───

  /**
   * Deletes a book, freeing its ISBNs, or an author or series that no book
   * names (otherwise refused, saying how many do). Permanent.
   */
  async remove(kind: ChapterKind, id: string): Promise<void> {
    await this.mustGet(kind, id);
    if (kind === "books") {
      if ((await this.partsOf(id)).length > 0)
        throw new AdminError(
          "failed-precondition",
          "This book has parts. Delete them, or take them off it, first.",
        );
      return this.store.deleteBook(id);
    }
    const field = kind === "authors" ? "authorIds" : "seriesIds";
    const linked = await this.store.booksLinkedTo(field, id, MAX_LINKED);
    if (linked.length > 0) {
      const what = kind === "authors" ? "this author" : "this series";
      const books =
        linked.length === 1 ? "1 book names" : `${linked.length} books name`;
      throw new AdminError(
        "failed-precondition",
        `${books} ${what}. Take ${what} off ${linked.length === 1 ? "it" : "them"} first.`,
      );
    }
    await this.store.deleteRecord(kind, id);
  }

  // ─── Reading ───

  async getBook(id: string): Promise<BookView> {
    return viewOfBook(await this.mustGet("books", id));
  }

  async getAuthor(id: string): Promise<AuthorPage> {
    const author = await this.mustGet("authors", id);
    const books = await this.store.booksLinkedTo("authorIds", id, MAX_LINKED);
    books.sort(
      (a, b) =>
        (a.firstPublishedDate ?? "9999").localeCompare(
          b.firstPublishedDate ?? "9999",
        ) || a.title.localeCompare(b.title),
    );
    return {
      author: viewOfNamed(author),
      books: books.map((book) => summaryOf(book)),
    };
  }

  async getSeries(id: string): Promise<SeriesPage> {
    const series = await this.mustGet("series", id);
    const books = await this.store.booksLinkedTo("seriesIds", id, MAX_LINKED);
    const entries: SeriesEntry[] = books
      .map((book) => {
        const link = book.series.find((s) => s.seriesId === id)!;
        return {
          book: summaryOf(book, link),
          position: link.position,
          positionLabel: link.positionLabel,
          isPrimary: link.isPrimary,
          collectedIn: [] as string[],
          collectedInTitles: [] as string[],
          editions: editionsOf(book),
        };
      })
      .sort(
        (a, b) =>
          // Both unnumbered: 0, not Infinity - Infinity.
          (a.position === b.position
            ? 0
            : (a.position ?? Infinity) - (b.position ?? Infinity)) ||
          // The single volume, then its parts.
          (a.book.partNumber ?? 0) - (b.book.partNumber ?? 0) ||
          a.book.title.localeCompare(b.book.title),
      );
    const ids = entries.map((e) => e.book.id);
    for (const c of await this.store.booksContaining(ids, MAX_LINKED))
      for (const e of entries)
        if (c.contains?.includes(e.book.id)) {
          e.collectedIn.push(c.id);
          e.collectedInTitles.push(c.title);
        }
    const counts = new Map<string, number>();
    for (const e of entries)
      if (e.isPrimary)
        for (const name of e.book.authors)
          counts.set(name, (counts.get(name) ?? 0) + 1);
    const author = [...counts].sort((a, b) => b[1] - a[1])[0]?.[0] ?? null;
    return {
      series: viewOfNamed(series),
      entries,
      primaryCount: entries.filter((e) => e.isPrimary).length,
      author,
    };
  }

  /**
   * Books, authors or series matching [text]: the start of words in their
   * name (for books: title, subtitle, authors and series), every word typed.
   * For books an ISBN, ASIN or id finds that book. Empty text lists the newest.
   */
  async find(
    kind: ChapterKind,
    text: string,
  ): Promise<BookView[] | AuthorView[] | SeriesView[]> {
    const view = (r: ChapterBook | ChapterAuthor | ChapterSeries) =>
      kind === "books"
        ? viewOfBook(r as ChapterBook)
        : viewOfNamed(r as ChapterAuthor | ChapterSeries);
    const query = text.trim();
    if (!query)
      return (await this.store.listNewest(kind, MAX_RESULTS)).map(
        view,
      ) as never;
    if (UUID.test(query)) {
      const r = await this.store.get(kind, query.toLowerCase());
      return (r ? [view(r)] : []) as never;
    }
    if (kind === "books") {
      const book = await this.findByCode(query);
      if (book) return [viewOfBook(book)];
      if (normalizeIsbn(query)) return [];
    }
    const tokens = words(query).map((w) => w.slice(0, MAX_KEY_LENGTH));
    if (tokens.length === 0) return [];
    const longest = tokens.reduce(
      (a, b) => (b.length > a.length ? b : a),
      tokens[0]!,
    );
    const candidates = await this.store.findByKey(kind, longest, 200);
    return candidates
      .filter((r) => tokens.every((t) => r.searchKeys.includes(t)))
      .sort((a, b) => nameOf(a).localeCompare(nameOf(b)))
      .slice(0, MAX_RESULTS)
      .map(view) as never;
  }

  count(kind: ChapterKind): Promise<number> {
    return this.store.count(kind);
  }

  // ─── Internals ───

  /** The book with an edition whose ISBN or ASIN is [query]. */
  private async findByCode(query: string): Promise<ChapterBook | null> {
    for (const code of [normalizeIsbn(query), normalizeAsin(query)]) {
      const hit = code ? await this.store.findByIsbn(code) : null;
      const book = hit ? await this.store.get("books", hit.workId) : null;
      if (book) return book;
    }
    return null;
  }

  private async mustGet<K extends ChapterKind>(kind: K, id: string) {
    const r = await this.store.get(kind, id);
    if (!r) throw new AdminError("not-found", NOT_FOUND[kind]);
    return r;
  }

  private async applyBookInput(
    book: ChapterBook,
    input: BookInput,
    admin: string,
    at: string,
  ): Promise<void> {
    const mark = (field: string) => {
      book.provenance[field] = { provider: CHAPTER_SOURCE, fetchedAt: at };
    };
    if (input.title !== undefined) {
      const title = input.title.trim();
      if (!title)
        throw new AdminError("invalid-argument", "A title is needed.");
      book.title = title;
      mark("title");
    }
    for (const f of [
      "subtitle",
      "firstPublishedDate",
      "language",
      "coverUrl",
    ] as const) {
      if (input[f] === undefined) continue;
      book[f] = clean(input[f]);
      mark(f);
    }
    const description = richValues(input.description, input.descriptionRich);
    if (description) {
      book.description = description.plain;
      book.descriptionRich = description.rich;
      mark("description");
    }
    if (input.pageCount !== undefined) {
      book.pageCount = input.pageCount;
      mark("pageCount");
    }
    if (input.genres !== undefined) {
      book.genres = cleanList(input.genres);
      mark("genres");
    }
    if (input.tropes !== undefined) book.tropes = cleanList(input.tropes);
    if (input.moods !== undefined) book.moods = cleanList(input.moods);
    if (input.authors !== undefined) {
      book.authors = await this.linkAuthors(book, input.authors, admin, at);
      mark("authors");
    }
    if (input.series !== undefined) {
      book.series = await this.linkSeries(book, input.series, admin, at);
      mark("series");
    }
    if (input.defaultEditionId !== undefined)
      setDefaultEdition(book, input.defaultEditionId);
  }

  /**
   * Each author linked: the one picked by id; else the book's author of that
   * name; else the only one of that name; else a new one. A name several
   * authors share, with none picked, is refused with them as choices.
   */
  private async linkAuthors(
    book: ChapterBook,
    links: AuthorLinkInput[],
    admin: string,
    at: string,
  ): Promise<CatalogAuthorRef[]> {
    const current = book.authors.map((a) => ({ id: a.id, name: a.name }));
    const resolve = (typed: string, picked: string | undefined) =>
      this.resolveName("authors", current, typed, picked, admin, at);
    const out: CatalogAuthorRef[] = [];
    for (const link of links) {
      const typed = (typeof link === "string" ? link : link.name).trim();
      if (!typed) continue;
      const picked = typeof link === "string" ? undefined : link.id;
      // One at a time: a name typed twice must make one author, not two.
      const record = await resolve(typed, picked); // NOSONAR
      if (out.some((a) => a.id === record.id)) continue;
      out.push({ id: record.id, name: record.name });
    }
    return out;
  }

  /** The author or series meant by [typed] (see linkAuthors). */
  private async resolveName(
    kind: "authors" | "series",
    current: { id: string | null | undefined; name: string }[],
    typed: string,
    picked: string | undefined,
    admin: string,
    at: string,
  ): Promise<{ id: string; name: string }> {
    const create = async () => {
      if (kind === "authors") {
        const a = this.newAuthor(admin, at, typed);
        await this.store.saveAuthor(a);
        return a;
      }
      const s = this.newSeries(admin, at, typed);
      await this.store.saveSeries(s);
      return s;
    };
    if (picked === "new") return create();
    if (picked) return this.mustGet(kind, picked);
    const key = nameKeyOf(typed);
    const linked = current.find((r) => r.id && nameKeyOf(r.name) === key);
    if (linked) return { id: linked.id!, name: linked.name };
    const found = (await this.store.findByName(kind, key)) as (
      ChapterAuthor | ChapterSeries
    )[];
    if (found.length === 0) return create();
    if (found.length === 1) return found[0]!;
    const field = kind === "authors" ? "authorIds" : "seriesIds";
    found.sort((a, b) => a.createdAt.localeCompare(b.createdAt));
    const choices: NameChoice[] = await Promise.all(
      found.map(async (r) => ({
        id: r.id,
        name: r.name,
        detail: detailOf(r),
        bookCount: (await this.store.booksLinkedTo(field, r.id, MAX_LINKED))
          .length,
      })),
    );
    const what = kind === "authors" ? "authors" : "series";
    throw new AdminError(
      "failed-precondition",
      `There are ${found.length} ${what} called “${found[0]!.name}”. Choose which one you mean.`,
      { ambiguous: { field: kind, name: typed, choices } },
    );
  }

  private async linkSeries(
    book: ChapterBook,
    links: SeriesLinkInput[],
    admin: string,
    at: string,
  ): Promise<CatalogSeriesRef[]> {
    const current = book.series.map((s) => ({ id: s.seriesId, name: s.name }));
    const resolve = (typed: string, picked: string | undefined) =>
      this.resolveName("series", current, typed, picked, admin, at);
    const out: CatalogSeriesRef[] = [];
    for (const link of links) {
      const name = link.name.trim();
      if (!name) continue;
      // One at a time: a name typed twice must make one series, not two.
      const record = await resolve(name, link.seriesId); // NOSONAR
      if (out.some((s) => s.seriesId === record.id)) continue;
      out.push({
        seriesId: record.id,
        name: record.name,
        position: link.position,
        positionLabel: clean(link.label) ?? positionLabelOf(link.position),
        isPrimary:
          link.isPrimary ??
          (link.position !== null && Number.isInteger(link.position)),
      });
    }
    return out;
  }

  private async editionFrom(
    book: ChapterBook,
    previous: ChapterEdition | undefined,
    input: EditionInput,
  ): Promise<ChapterEdition> {
    const edition: ChapterEdition = previous
      ? structuredClone(previous)
      : {
          id: uuidv7(this.now().getTime()),
          workId: book.id,
          format: "paperback",
          isbn10: null,
          isbn13: null,
          asin: null,
          publisher: null,
          publishedDate: null,
          pageCount: null,
          audioDurationSec: null,
          language: null,
          coverUrl: null,
          providerIds: {},
          title: null,
          subtitle: null,
          description: null,
          descriptionRich: null,
          contributors: [],
        };
    applyEditionFields(edition, input);
    // An edition has an ASIN or an ISBN, by its format; the other goes.
    if (usesAsin(edition.format)) {
      await this.setIsbn(book, edition, "");
      if (input.asin !== undefined)
        await this.setAsin(book, edition, input.asin?.trim() ?? "");
    } else {
      edition.asin = null;
      if (input.isbn !== undefined)
        await this.setIsbn(book, edition, input.isbn?.trim() ?? "");
    }
    return edition;
  }

  /**
   * Gives [edition] the ISBN [raw] (none when blank), refused when another
   * edition of [book] or another book already has it.
   */
  private async setIsbn(
    book: ChapterBook,
    edition: ChapterEdition,
    raw: string,
  ): Promise<void> {
    if (!raw) {
      edition.isbn13 = null;
      edition.isbn10 = null;
      return;
    }
    const isbn13 = normalizeIsbn(raw);
    if (!isbn13) throw new AdminError("invalid-argument", "Invalid ISBN.");
    await this.checkFree(book, edition, isbn13);
    edition.isbn13 = isbn13;
    edition.isbn10 = isbn13To10(isbn13);
  }

  /** Like [setIsbn], for the ASIN. */
  private async setAsin(
    book: ChapterBook,
    edition: ChapterEdition,
    raw: string,
  ): Promise<void> {
    const asin = normalizeAsin(raw);
    if (raw && !asin)
      throw new AdminError(
        "invalid-argument",
        "An ASIN is 10 letters and numbers, like B002V1A0WE.",
      );
    if (asin) await this.checkFree(book, edition, asin);
    edition.asin = asin;
  }

  /** Refuses [code], an ISBN-13 or ASIN, when another edition has it. */
  private async checkFree(
    book: ChapterBook,
    edition: ChapterEdition,
    code: string,
  ): Promise<void> {
    if (
      book.editions.some(
        (e) => e.id !== edition.id && (e.isbn13 === code || e.asin === code),
      )
    )
      throw new AdminError(
        "already-exists",
        `Another edition of this book already has ${codeLabel(code)}.`,
      );
    const owner = await this.store.findByIsbn(code);
    if (owner && owner.workId !== book.id)
      throw await this.codeTaken(code, owner.workId);
  }

  /** Saves [book] with its links, search keys and stamp brought up to date. */
  private async saveBook(
    book: ChapterBook,
    admin: string,
    at: string,
  ): Promise<ChapterBook> {
    book.authorIds = book.authors.flatMap((a) => (a.id ? [a.id] : []));
    book.seriesIds = book.series.flatMap((s) =>
      s.seriesId ? [s.seriesId] : [],
    );
    book.partOfIds = book.partOf ? [book.partOf.bookId] : [];
    book.driveFileIds = book.editions.flatMap((e) => e.driveFileIds ?? []);
    await this.checkDriveFilesFree(book);
    book.searchKeys = searchKeysOf([
      book.title,
      book.subtitle ?? "",
      ...book.authors.map((a) => a.name),
      ...book.series.map((s) => s.name),
      ...book.editions.map((e) => e.title ?? ""),
      ...book.editions.flatMap((e) =>
        (e.contributors ?? []).map((c) => c.name),
      ),
    ]);
    book.refreshedAt = at;
    book.updatedAt = at;
    book.updatedBy = admin;
    try {
      await this.store.saveBook(book);
    } catch (e) {
      // Another admin saved the same ISBN or ASIN in the meantime.
      if (e instanceof ChapterIsbnTaken)
        throw await this.codeTaken(e.code, e.workId);
      throw e;
    }
    return book;
  }

  /**
   * Refuses a Google Drive file that two editions of [book] share, or that
   * another book already has: Prologue plays one book per file.
   */
  private async checkDriveFilesFree(book: ChapterBook): Promise<void> {
    const ids = book.driveFileIds ?? [];
    if (new Set(ids).size < ids.length)
      throw new AdminError(
        "already-exists",
        "Another edition of this book already has that audio file.",
      );
    if (ids.length === 0) return;
    const other = (await this.store.booksWithDriveFiles(ids, 2)).find(
      (b) => b.id !== book.id,
    );
    if (!other) return;
    const file = ids.find((id) => other.driveFileIds?.includes(id));
    throw new AdminError(
      "already-exists",
      `“${other.title}” already has the audio file ${file}. Each file can be on one book: check the link, or remove it from that book first.`,
    );
  }

  private async codeTaken(code: string, ownerId: string) {
    const owner = await this.store.get("books", ownerId);
    const name = owner ? `“${owner.title}”` : "Another book";
    return new AdminError(
      "already-exists",
      `${name} in your catalogue already has ${codeLabel(code)}. Open that book to edit it instead.`,
    );
  }

  private newAuthor(admin: string, at: string, name: string): ChapterAuthor {
    const author: ChapterAuthor = {
      id: uuidv7(this.now().getTime()),
      name: "",
      nameKey: "",
      disambiguation: null,
      bio: null,
      bioRich: null,
      photoUrl: null,
      photoCredit: null,
      birthDate: null,
      deathDate: null,
      createdAt: at,
      createdBy: admin,
      updatedAt: at,
      updatedBy: admin,
      searchKeys: [],
    };
    setName(author, name);
    return author;
  }

  private newSeries(admin: string, at: string, name: string): ChapterSeries {
    const series: ChapterSeries = {
      id: uuidv7(this.now().getTime()),
      name: "",
      nameKey: "",
      description: null,
      descriptionRich: null,
      isCompleted: null,
      plannedCount: null,
      createdAt: at,
      createdBy: admin,
      updatedAt: at,
      updatedBy: admin,
      searchKeys: [],
    };
    setName(series, name);
    return series;
  }
}

// ─── Helpers ───

/** "ISBN 978…" or "ASIN B0…". */
function codeLabel(code: string): string {
  return `${code.length === 13 ? "ISBN" : "ASIN"} ${code}`;
}

function clean(s: string | null | undefined): string | null {
  return s?.trim() || null;
}

function cleanList(values: string[]): string[] {
  const seen = new Set<string>();
  const out: string[] = [];
  for (const v of values) {
    const t = v.trim();
    if (t && !seen.has(t.toLowerCase())) {
      seen.add(t.toLowerCase());
      out.push(t);
    }
  }
  return out;
}

/** Names trimmed, empty ones dropped, each name and role once. */
function cleanContributors(list: Contributor[]): Contributor[] {
  const seen = new Set<string>();
  const out: Contributor[] = [];
  for (const c of list) {
    const name = c.name.trim();
    const key = `${c.role}:${nameKeyOf(name)}`;
    if (name && !seen.has(key)) {
      seen.add(key);
      out.push({ name, role: c.role });
    }
  }
  return out;
}

function detailOf(r: ChapterAuthor | ChapterSeries): string | null {
  if ("bio" in r) {
    if (r.disambiguation) return r.disambiguation;
    const born = r.birthDate?.slice(0, 4);
    const died = r.deathDate?.slice(0, 4);
    if (born || died) return `${born ?? "?"}–${died ?? ""}`;
    return r.bio ? r.bio.slice(0, 80) : null;
  }
  return r.description ? r.description.slice(0, 80) : null;
}

function requireName(name: string | undefined): string {
  const n = name?.trim();
  if (!n) throw new AdminError("invalid-argument", "A name is needed.");
  return n;
}

function setName(r: ChapterAuthor | ChapterSeries, name: string): void {
  r.name = name.trim();
  r.nameKey = nameKeyOf(name);
  r.searchKeys = searchKeysOf([r.name]);
}

function stamp(r: ChapterAuthor | ChapterSeries, admin: string, at: string) {
  r.updatedAt = at;
  r.updatedBy = admin;
}

function nameOf(r: ChapterBook | ChapterAuthor | ChapterSeries): string {
  return "title" in r ? r.title : r.name;
}

/** "3", "2.5", or null: how a series number is shown. */
export function positionLabelOf(position: number | null): string | null {
  if (position === null) return null;
  return Number.isInteger(position)
    ? String(position)
    : String(Number(position.toFixed(2)));
}

/** Copies [input]'s fields other than the ISBN and ASIN onto [edition]. */
function applyEditionFields(edition: ChapterEdition, input: EditionInput) {
  edition.contributors ??= [];
  edition.title ??= null;
  edition.subtitle ??= null;
  edition.description ??= null;
  edition.descriptionRich ??= null;
  if (input.title !== undefined) edition.title = clean(input.title);
  if (input.subtitle !== undefined) edition.subtitle = clean(input.subtitle);
  const description = richValues(input.description, input.descriptionRich);
  if (description) {
    edition.description = description.plain;
    edition.descriptionRich = description.rich;
  }
  if (input.format !== undefined) edition.format = input.format;
  for (const f of [
    "publisher",
    "publishedDate",
    "language",
    "coverUrl",
  ] as const)
    if (input[f] !== undefined) edition[f] = clean(input[f]);
  if (input.pageCount !== undefined) edition.pageCount = input.pageCount;
  if (isAudio(edition.format)) edition.pageCount = null;
  if (input.audioDurationSec !== undefined)
    edition.audioDurationSec = input.audioDurationSec;
  if (input.driveFileIds !== undefined)
    edition.driveFileIds = cleanDriveFileIds(input.driveFileIds);
  // Only audio is streamed; none kept is none stored.
  if (!isAudio(edition.format) || edition.driveFileIds?.length === 0)
    delete edition.driveFileIds;
  if (input.contributors !== undefined)
    edition.contributors = cleanContributors(input.contributors);
}

/**
 * [ids] without blanks or repeats, in their order; refused when one isn't a
 * Drive file id.
 */
export function cleanDriveFileIds(ids: readonly string[]): string[] {
  const out: string[] = [];
  for (const raw of ids) {
    const id = raw.trim();
    if (!id) continue;
    if (!DRIVE_FILE_ID.test(id))
      throw new AdminError("invalid-argument", "Not an audio file link.");
    if (!out.includes(id)) out.push(id);
  }
  if (out.length > MAX_DRIVE_FILES)
    throw new AdminError(
      "invalid-argument",
      `An edition can have at most ${MAX_DRIVE_FILES} audio files.`,
    );
  return out;
}

/** The book's title is in another language than a translation's. */
function requireOwnTitle(book: ChapterBook, edition: ChapterEdition) {
  if (isTranslation(edition.language, book.language) && !edition.title)
    throw new AdminError(
      "invalid-argument",
      "An edition in another language than the original needs its own title.",
    );
}

/** Makes [id] the book's default edition; null means its first. */
function setDefaultEdition(book: ChapterBook, id: string | null) {
  if (id !== null && !book.editions.some((e) => e.id === id))
    throw new AdminError(
      "invalid-argument",
      "The default edition must be one of the book's editions.",
    );
  book.defaultEditionId = id ?? book.editions[0]?.id ?? null;
}

/** A name lower-cased, without accents, punctuation or extra spaces. */
export function nameKeyOf(name: string): string {
  return words(name).join(" ");
}

/** [r] without the fields only the server's lookups use. */
function without<T extends object, K extends keyof T>(
  r: T,
  ...keys: K[]
): Omit<T, K> {
  const hidden = new Set<PropertyKey>(keys);
  return Object.fromEntries(
    Object.entries(r).filter(([k]) => !hidden.has(k)),
  ) as Omit<T, K>;
}

function viewOfBook(book: ChapterBook): BookView {
  return without(book, "searchKeys");
}

function viewOfNamed<T extends ChapterAuthor | ChapterSeries>(
  r: T,
): Omit<T, "searchKeys" | "nameKey"> {
  return without(r, "searchKeys", "nameKey");
}

function summaryOf(book: ChapterBook, link?: CatalogSeriesRef): BookSummary {
  const series = link ?? book.series.find((s) => s.isPrimary) ?? book.series[0];
  const year = Number(book.firstPublishedDate?.slice(0, 4));
  const shown = shownTranslation(book);
  const { title, subtitle } = textOf(book, shown);
  return {
    id: book.id,
    title,
    subtitle,
    authors: book.authors.map((a) => a.name),
    coverUrl: coverOf(book),
    firstPublishedYear: Number.isFinite(year) && year > 0 ? year : null,
    seriesName: series?.name ?? null,
    seriesPosition: series?.position ?? null,
    pageCount: pagesOf(book),
    partOf: book.partOf?.bookId ?? null,
    partNumber: book.partOf?.number ?? null,
    editionCount: book.editions.length,
  };
}

function editionsOf(book: ChapterBook): EditionSummary[] {
  const bookTitle = textOf(book, shownTranslation(book)).title;
  return book.editions.map((e) => ({
    id: e.id,
    format: e.format,
    title: e.title?.trim() || bookTitle,
    isbn13: e.isbn13,
    isbn10: e.isbn10,
    asin: e.asin ?? null,
    coverUrl: e.coverUrl ?? book.coverUrl ?? null,
    publishedDate: e.publishedDate,
    language: e.language,
  }));
}

/** Lower-case words without accents or punctuation. */
export function words(text: string): string[] {
  return text
    .normalize("NFKD")
    .replace(/\p{M}/gu, "")
    .toLowerCase()
    .split(/[^\p{L}\p{N}]+/u)
    .filter((w) => w.length > 0);
}

/** Every prefix (from 2 letters, up to 20) of every word, plus one-letter words whole. */
export function searchKeysOf(texts: string[]): string[] {
  const keys = new Set<string>();
  for (const word of words(texts.join(" "))) {
    const w = word.slice(0, MAX_KEY_LENGTH);
    if (w.length === 1) keys.add(w);
    for (let i = 2; i <= w.length; i++) keys.add(w.slice(0, i));
  }
  return [...keys].slice(0, MAX_KEYS);
}
