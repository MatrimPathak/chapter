import { normalizeIsbn } from "../catalog/isbn";
import {
  CatalogError,
  matchedSummaryOf,
  summaryOf,
  type CatalogService,
  type CoversResponse,
  type WorkResult,
} from "../catalog/service";
import type {
  BookVersion,
  CatalogAuthor,
  CatalogEdition,
  CatalogSeries,
  CatalogWork,
  Page,
  ProviderRef,
  SearchQuery,
  SearchResponse,
  SimilarResponse,
  WorkSummary,
} from "../catalog/types";
import {
  ChapterCatalogService,
  nameKeyOf,
  words,
  type BookSummary,
  type BookView,
} from "./service";
import { normalizeAsin } from "./asin";
import { standsFor } from "./parts";
import type { ChapterBook, ChapterSeries, ChapterStore } from "./store";
import {
  coverOf,
  isTranslation,
  pagesOf,
  shownTranslation,
  textOf,
} from "./translations";

/** The reader calls. */
export type ReaderCatalog = Pick<
  CatalogService,
  | "search"
  | "trending"
  | "similar"
  | "lookupIsbn"
  | "getWork"
  | "getCovers"
  | "getAuthor"
  | "getSeries"
>;

/** What Chapter's catalogue needs of the existing one: finding books only. */
export type FindingCatalog = Pick<
  CatalogService,
  "search" | "trending" | "similar" | "getWork" | "lookupIsbn"
>;

/**
 * A book on the reader's shelves, and the edition they have. A book once
 * added by hand (`manual-…`, no saved copy) comes with its [title] and
 * [authors] from the shelf, so it can be matched to Chapter's.
 */
export interface ShelfItem {
  workId: string;
  editionId?: string | null;
  title?: string | null;
  authors?: string[] | null;
}

/** The ISBN-13 in a hand-added book's id or its edition's (`isbn-…`). */
function handIsbnOf({ workId, editionId }: ShelfItem): string | null {
  const isbn = (s: string | null | undefined, prefix: string) =>
    s?.startsWith(prefix) && /^\d{13}$/.test(s.slice(prefix.length))
      ? s.slice(prefix.length)
      : null;
  return isbn(workId, "manual-") ?? isbn(editionId, "isbn-");
}

/** Chapter's details for a book on the reader's shelves, by its id there. */
export interface ShelfBook {
  workId: string;
  /**
   * The book's id in Chapter's catalogue, which its series list it by; may
   * differ from [workId].
   */
  chapterId: string;
  title: string;
  subtitle: string | null;
  authors: string[];
  coverUrl: string | null;
  /** The series [seriesName] is, so the shelf groups the book under it. */
  seriesId: string | null;
  seriesName: string | null;
  seriesPosition: number | null;
  genres: string[];
  firstPublishedYear: number | null;
  /** On a part of a book: which, of how many. */
  partNumber: number | null;
  partCount: number | null;
  /** The part read before it; numbers may have gaps. Null on the first. */
  partBefore: number | null;
}

type PartPlace = Pick<ShelfBook, "partCount" | "partBefore">;

/** The existing catalogue's saved copies, read from Firestore only. */
export interface SavedWorks {
  getWork(id: string): Promise<CatalogWork | null>;
  worksTitled(title: string): Promise<CatalogWork[]>;
  findByIsbn(isbn13s: string[]): Promise<{ workId: string } | null>;
  getSeries(id: string): Promise<CatalogSeries | null>;
}

/** Books of Chapter's catalogue read to match a list; the newest ones. */
const MAX_INDEXED = 2000;

/** A miss in Chapter's catalogue; the app says "Not in Chapter's catalogue yet". */
export const NOT_IN_CHAPTER = "Not in Chapter's catalogue yet";

type Index = {
  byId: Map<string, ChapterBook>;
  byKey: Map<string, ChapterBook>;
  match: (work: CatalogWork) => ChapterBook | undefined;
  matchHand: (item: ShelfItem) => ChapterBook | undefined;
};

/**
 * Every reader's catalogue (TD-77): Chapter's own. Book pages, series,
 * authors, covers and ISBN lookups read only Chapter's catalogue. A book on
 * a shelf under the existing catalogue's id is matched to Chapter's by its
 * saved copy (title and author, then ISBN), never by asking a provider, and
 * keeps that id so the reader's progress and notes still belong to it.
 * The existing catalogue ([finding]) is used only to find books: search and
 * Discover's lists. A book found there that Chapter lacks opens read-only,
 * marked `chapter: "missing"`.
 */
/** The most collections a book page lists a book in. */
const MAX_COLLECTIONS = 20;

export class ChapterReaderCatalog implements ReaderCatalog {
  private readonly pages: ChapterCatalogService;
  private cached: { index: Promise<Index>; at: number } | null = null;

  /**
   * [indexTtlMs]: how long the in-memory index of Chapter's books is reused
   * (every reader's shelf reads it); 0 builds it on every call.
   */
  constructor(
    private readonly finding: FindingCatalog,
    private readonly store: ChapterStore,
    private readonly saved: SavedWorks,
    private readonly indexTtlMs = 0,
    private readonly now: () => number = Date.now,
  ) {
    this.pages = new ChapterCatalogService(store);
  }

  /**
   * Chapter's books first, then the providers' others. With [chapterOnly]
   * (imports), Chapter's books alone, without a provider call.
   */
  async search(
    uid: string,
    query: SearchQuery,
    page: Page,
    chapterOnly = false,
  ): Promise<SearchResponse> {
    const only = (results: WorkSummary[]): SearchResponse => ({
      results,
      page: 1,
      hasMore: false,
      provider: null,
      degraded: false,
    });
    if (query.field === "all" || query.field === "isbn") {
      // Some ASINs are also valid ISBN-10s, so both are tried.
      const isbn = normalizeIsbn(query.text);
      const asin = normalizeAsin(query.text);
      const own =
        (isbn && (await this.byCode(isbn))) ||
        (asin && (await this.byCode(asin)));
      if (own) return only([matchedSummaryOf(own)]);
      if (isbn)
        return chapterOnly ? only([]) : this.finding.search(uid, query, page);
    }
    if (chapterOnly)
      return only(
        page.page === 1
          ? (await this.ownMatches(query)).map((b) => summaryOf(workOf(b)))
          : [],
      );
    const [own, rest] = await Promise.all([
      this.ownMatches(query),
      this.finding.search(uid, query, page),
    ]);
    const mine = own.map((b) => summaryOf(workOf(b)));
    const keys = new Set(own.flatMap(keysOf));
    const others = rest.results.filter(
      (r) => !bookKeys(r).some((k) => keys.has(k)),
    );
    return {
      ...rest,
      // Every page drops the duplicates; only the first lists Chapter's.
      results:
        page.page === 1
          ? [...mine, ...(await this.dressed(others))]
          : await this.dressed(others),
      degraded: rest.degraded && mine.length === 0,
    };
  }

  async trending(uid: string, limit: number): Promise<SearchResponse> {
    const found = await this.finding.trending(uid, limit);
    return { ...found, results: await this.dressed(found.results) };
  }

  /**
   * Chapter's details for the books on the reader's shelves it has, and the
   * ids of those it hasn't ([missing]), which the app hides until it has.
   */
  async shelf(
    items: ShelfItem[],
  ): Promise<{ books: ShelfBook[]; missing: string[] }> {
    if (items.length === 0) return { books: [], missing: [] };
    const index = await this.index();
    const placeOf = ({ partOf }: ChapterBook): PartPlace => {
      if (!partOf) return { partCount: null, partBefore: null };
      const numbers = [...index.byId.values()].flatMap((x) =>
        x.partOf?.bookId === partOf.bookId ? [x.partOf.number] : [],
      );
      const before = numbers.filter((n) => n < partOf.number);
      return {
        partCount: numbers.length,
        partBefore: before.length > 0 ? Math.max(...before) : null,
      };
    };
    const books = await Promise.all(
      items.map(async (item) => {
        const { workId, editionId } = item;
        const own = index.byId.get(workId);
        if (own)
          return shelfBookOf(workOf(own), own.id, editionId, placeOf(own));
        if (workId.startsWith("manual-")) {
          const hand = index.matchHand(item);
          return hand
            ? shelfBookOf(
                { ...workOf(hand), id: workId },
                hand.id,
                editionId,
                placeOf(hand),
              )
            : null;
        }
        const saved = await this.savedWork(workId);
        const match = saved && index.match(saved);
        return match
          ? shelfBookOf(
              shownAs({ ...saved, id: workId }, match).work,
              match.id,
              editionId,
              placeOf(match),
            )
          : null;
      }),
    );
    return {
      books: books.filter((b) => b !== null),
      missing: items.flatMap((item, i) => (books[i] ? [] : [item.workId])),
    };
  }

  /**
   * What a book of Chapter's is about; for any other book, Discover's
   * "because you like" list from the providers, with Chapter's books opening
   * as Chapter's.
   */
  async similar(
    uid: string,
    workId: string,
    limit: number,
  ): Promise<SimilarResponse> {
    const own = await this.store.get("books", workId);
    if (!own) {
      const found = await this.finding.similar(uid, workId, limit);
      const results = await this.dressed(found.results);
      return { ...found, results, chapter: true };
    }
    return {
      results: [],
      themes: [...own.tropes, ...own.genres].slice(0, 8),
      degraded: false,
    };
  }

  /**
   * A scan: Chapter's catalogue first, by ISBN-13 (or ASIN). Not there, the
   * providers': another edition of a book Chapter has opens as Chapter's,
   * any other book read-only (`chapter: "missing"`). With [chapterOnly]
   * (imports), a miss in Chapter's catalogue is not found.
   */
  async lookupIsbn(
    uid: string,
    rawIsbn: string,
    chapterOnly = false,
  ): Promise<WorkResult> {
    const isbn = normalizeIsbn(rawIsbn);
    const own = isbn ? await this.byCode(isbn) : null;
    if (own) return this.withVersions(own, own.work.id);
    if (chapterOnly) throw new CatalogError("not-found", NOT_IN_CHAPTER);
    const found = await this.finding.lookupIsbn(uid, rawIsbn);
    const match = await this.match(found.work);
    return match
      ? this.withVersions(
          { work: workOf(match), editionId: match.defaultEditionId },
          match.id,
        )
      : missing(found);
  }

  /**
   * A book of Chapter's by its id; a book saved under the existing
   * catalogue's id with Chapter's details, under that id; a book found by
   * a provider ref as Chapter's book when Chapter has it. Any other is
   * read-only (`chapter: "missing"`).
   */
  async getWork(
    uid: string,
    target: { workId?: string; ref?: ProviderRef; chapter?: boolean },
  ): Promise<WorkResult> {
    const own = target.workId
      ? await this.store.get("books", target.workId)
      : null;
    if (own)
      return this.withVersions(
        { work: workOf(own), editionId: own.defaultEditionId },
        own.id,
      );
    if (target.workId) {
      const saved = await this.savedWork(target.workId);
      if (!saved) throw new CatalogError("not-found", NOT_IN_CHAPTER);
      const match = await this.match(saved);
      return match
        ? this.withVersions(
            shownAs({ ...saved, id: target.workId }, match),
            match.id,
          )
        : missing({ work: saved, editionId: saved.defaultEditionId });
    }
    if (!target.ref) throw new CatalogError("not-found", NOT_IN_CHAPTER);
    // Found by search: the provider's book, only to see whether Chapter has it.
    const found = await this.finding.getWork(uid, { ref: target.ref });
    const match = await this.match(found.work);
    return match
      ? this.withVersions(
          { work: workOf(match), editionId: match.defaultEditionId },
          match.id,
        )
      : missing(found);
  }

  async getCovers(_uid: string, workId: string): Promise<CoversResponse> {
    const own = await this.ownOf(workId);
    if (!own) return { covers: [], partial: false };
    const seen = new Set<string>();
    return {
      covers: own.editions.flatMap((e) => {
        if (!e.coverUrl || seen.has(e.coverUrl)) return [];
        seen.add(e.coverUrl);
        return [
          {
            coverUrl: e.coverUrl,
            editionId: e.id,
            isbn13: e.isbn13,
            format: e.format,
            publisher: e.publisher,
            publishedDate: e.publishedDate,
            language: e.language,
          },
        ];
      }),
      partial: false,
    };
  }

  async getAuthor(
    _uid: string,
    target: { authorId?: string; ref?: ProviderRef },
  ): Promise<CatalogAuthor> {
    const own = target.authorId
      ? await this.store.get("authors", target.authorId)
      : null;
    if (!own) throw new CatalogError("not-found", NOT_IN_CHAPTER);
    const page = await this.pages.getAuthor(own.id);
    return {
      id: own.id,
      name: own.name,
      bio: own.bio,
      bioRich: own.bioRich ?? null,
      photoUrl: own.photoUrl,
      photoCredit: own.photoCredit,
      birthDate: own.birthDate,
      deathDate: own.deathDate,
      works: page.books.map(summaryOfOwn),
      providerIds: {},
      refreshedAt: own.updatedAt,
    };
  }

  /**
   * A series of Chapter's by its id. A series saved from the existing
   * catalogue (an older shelf link) opens Chapter's series of that name, or
   * the one with most of its books; none, not found.
   */
  async getSeries(
    _uid: string,
    target: { seriesId?: string; ref?: ProviderRef },
  ): Promise<CatalogSeries> {
    if (!target.seriesId) throw new CatalogError("not-found", NOT_IN_CHAPTER);
    const own = await this.store.get("series", target.seriesId);
    if (own) return this.ownSeries(own);
    const saved = await this.saved.getSeries(target.seriesId);
    const same = saved && (await this.chapterSeriesOf(saved));
    if (!same) throw new CatalogError("not-found", NOT_IN_CHAPTER);
    return this.ownSeries(same);
  }

  // ─── Internals ───

  private async ownSeries(own: ChapterSeries): Promise<CatalogSeries> {
    const page = await this.pages.getSeries(own.id);
    return {
      id: own.id,
      name: own.name,
      description: own.description,
      descriptionRich: own.descriptionRich ?? null,
      entries: page.entries.map(({ book, ...entry }) => ({
        ...entry,
        work: summaryOfOwn(book),
        chapterId: book.id,
        partOf: book.partOf,
        partNumber: book.partNumber,
        hasEditions: book.editionCount > 0,
      })),
      primaryCount: page.primaryCount,
      isCompleted: own.isCompleted,
      author: page.author,
      providerIds: {},
      refreshedAt: own.updatedAt,
      chapter: true as const,
    };
  }

  /** Chapter's series for [found]: the one of its name, else most of its books. */
  private async chapterSeriesOf(
    found: CatalogSeries,
  ): Promise<ChapterSeries | null> {
    const { byKey } = await this.index();
    const shared = new Map<string, { name: string; books: number }>();
    const seen = new Set<string>();
    for (const { work } of found.entries) {
      const own = bookKeys(work).flatMap((k) => byKey.get(k) ?? [])[0];
      if (!own || seen.has(own.id)) continue;
      seen.add(own.id);
      for (const s of own.series) {
        if (!s.seriesId) continue;
        const books = (shared.get(s.seriesId)?.books ?? 0) + 1;
        shared.set(s.seriesId, { name: s.name, books });
      }
    }
    const key = nameKeyOf(found.name);
    const best = [...shared].sort(
      ([, a], [, b]) =>
        Number(nameKeyOf(b.name) === key) - Number(nameKeyOf(a.name) === key) ||
        b.books - a.books,
    )[0];
    return best ? this.store.get("series", best[0]) : null;
  }

  /**
   * [found], with the single volume and parts when [chapterId] is published
   * both ways, the books it collects when it is a collection (Bound and
   * Unbound holds Bound and Unbound), and the collections it is in.
   */
  private async withVersions(
    found: WorkResult,
    chapterId: string,
  ): Promise<WorkResult> {
    const own = await this.store.get("books", chapterId);
    const work = { ...found.work, chapterId };
    if (!own) return { ...found, work };
    const wholeId = own.partOf?.bookId ?? chapterId;
    const [parts, held, holders] = await Promise.all([
      this.pages.partsOf(wholeId),
      Promise.all(
        (own.contains ?? []).map((id) => this.store.get("books", id)),
      ),
      this.store.booksContaining([own.id], MAX_COLLECTIONS),
    ]);
    const contained = held.filter((b): b is ChapterBook => !!b);
    const collections = holders.filter((b) => b.id !== own.id);
    if (parts.length === 0 && !contained.length && !collections.length) {
      return { ...found, work };
    }
    const index = await this.index();
    const version = async (b: ChapterBook): Promise<BookVersion> => {
      const { title, coverUrl, partNumber } = workOf(b);
      const saved =
        b.id === own.id ? found.work : await this.savedCopyOf(b, index.match);
      return {
        workId: saved?.id ?? b.id,
        chapterId: b.id,
        title,
        coverUrl,
        number: partNumber ?? null,
        hasEditions: b.editions.length > 0,
      };
    };
    const whole =
      parts.length === 0
        ? null
        : own.partOf
          ? await this.store.get("books", wholeId)
          : own;
    return {
      ...found,
      work: {
        ...work,
        ...(whole && { single: await version(whole) }),
        ...(parts.length > 0 && {
          parts: await Promise.all(parts.map(version)),
        }),
        ...(contained.length > 0 && {
          contained: await Promise.all(contained.map(version)),
        }),
        ...(collections.length > 0 && {
          collectedIn: await Promise.all(collections.map(version)),
        }),
      },
    };
  }

  /**
   * The existing catalogue's copy of [own], by any of its titles, else ISBN.
   * It may hold a single volume and its parts as editions of one book, so
   * only a copy [match] gives to [own]: two books never share an id, and so
   * a shelf entry and progress.
   */
  private async savedCopyOf(
    own: ChapterBook,
    match: (work: CatalogWork) => ChapterBook | undefined,
  ): Promise<CatalogWork | null> {
    const isOwn = (w: CatalogWork) => match(w)?.id === own.id;
    const titles = new Set(
      [own, ...own.editions].flatMap((x) => (x.title ? [x.title] : [])),
    );
    const titled = await Promise.all(
      [...titles].map((t) => this.saved.worksTitled(t)),
    );
    const same = titled.flat().find(isOwn);
    if (same) return same;
    const hit = await this.saved.findByIsbn(
      own.editions.flatMap((e) => (e.isbn13 ? [e.isbn13] : [])),
    );
    const work = hit && (await this.savedWork(hit.workId));
    return work && isOwn(work) ? work : null;
  }

  /** The saved copy of [id], or the one an admin merged it into. */
  private async savedWork(id: string): Promise<CatalogWork | null> {
    const first = await this.saved.getWork(id);
    return first?.mergedInto
      ? ((await this.saved.getWork(first.mergedInto)) ?? first)
      : first;
  }

  /** Chapter's book [workId] is, by its own id or its saved copy. */
  private async ownOf(workId: string): Promise<ChapterBook | null> {
    const own = await this.store.get("books", workId);
    if (own) return own;
    const saved = await this.savedWork(workId);
    const match = saved && (await this.match(saved));
    return match ? this.store.get("books", match.id) : null;
  }

  /**
   * [list] with Chapter's details and id for the books it has, so they open
   * as Chapter's; the others unchanged.
   */
  private async dressed(list: WorkSummary[]): Promise<WorkSummary[]> {
    if (list.length === 0) return list;
    const { byKey } = await this.index();
    return list.map((r) => {
      const own = bookKeys(r).flatMap((k) => byKey.get(k) ?? [])[0];
      if (!own) return r;
      const s = summaryOf(workOf(own));
      return {
        ...r,
        id: own.id,
        title: s.title,
        subtitle: s.subtitle,
        authors: s.authors,
        coverUrl: s.coverUrl ?? r.coverUrl,
        firstPublishedYear: s.firstPublishedYear ?? r.firstPublishedYear,
        pageCount: s.pageCount ?? r.pageCount,
      };
    });
  }

  /** Chapter's books in memory, to match many at once (as [match] does one). */
  private index(): Promise<Index> {
    const at = this.now();
    if (this.cached && at - this.cached.at < this.indexTtlMs)
      return this.cached.index;
    const index = this.buildIndex();
    this.cached = { index, at };
    // A failed read isn't kept.
    index.catch(() => {
      if (this.cached?.index === index) this.cached = null;
    });
    return index;
  }

  private async buildIndex(): Promise<Index> {
    const byId = new Map<string, ChapterBook>();
    const byKey = new Map<string, ChapterBook>();
    const byIsbn = new Map<string, ChapterBook>();
    for (const b of await this.store.listNewest("books", MAX_INDEXED)) {
      byId.set(b.id, b);
      for (const e of b.editions) if (e.isbn13) byIsbn.set(e.isbn13, b);
    }
    // Parts first, so a single volume of the same title wins.
    const books = [...byId.values()];
    for (const b of [
      ...books.filter((x) => x.partOf),
      ...books.filter((x) => !x.partOf),
    ])
      for (const k of keysOf(b)) {
        const had = byKey.get(k);
        const id = b.partOf && had ? standsFor([had, b])! : b.id;
        byKey.set(k, byId.get(id) ?? b);
      }
    const match = (work: CatalogWork): ChapterBook | undefined => {
      const titled = bookKeys(summaryOf(work)).flatMap(
        (k) => byKey.get(k) ?? [],
      )[0];
      if (titled) return titled;
      const id = standsFor(
        work.editions.flatMap((e) =>
          e.isbn13 ? (byIsbn.get(e.isbn13) ?? []) : [],
        ),
      );
      return id ? byId.get(id) : undefined;
    };
    const matchHand = (item: ShelfItem): ChapterBook | undefined => {
      const titled = item.title
        ? bookKeys({ title: item.title, authors: item.authors ?? [] }).flatMap(
            (k) => byKey.get(k) ?? [],
          )[0]
        : undefined;
      if (titled) return titled;
      const isbn = handIsbnOf(item);
      return isbn ? byIsbn.get(isbn) : undefined;
    };
    return { byId, byKey, match, matchHand };
  }

  /** By ISBN-13 or ASIN. */
  private async byCode(code: string): Promise<WorkResult | null> {
    const hit = await this.store.findByIsbn(code);
    const book = hit ? await this.store.get("books", hit.workId) : null;
    return book ? { work: workOf(book), editionId: hit!.editionId } : null;
  }

  /** Chapter's books matching [query]; publishers and subjects aren't indexed. */
  private async ownMatches({ text, field }: SearchQuery): Promise<BookView[]> {
    if (field === "isbn" || field === "publisher" || field === "subject")
      return [];
    const found = (await this.pages.find("books", text)) as BookView[];
    if (field === "all") return found;
    const typed = words(text);
    const within = (b: BookView) => {
      if (field === "title")
        return words(
          [b, ...b.editions]
            .map((x) => `${x.title ?? ""} ${x.subtitle ?? ""}`)
            .join(" "),
        );
      const named = field === "author" ? b.authors : b.series;
      return words(named.map((x) => x.name).join(" "));
    };
    return found.filter((b) => {
      const names = within(b);
      return typed.every((t) => names.some((n) => n.startsWith(t)));
    });
  }

  /** Chapter's copy, by title and author, else by any edition's ISBN. */
  private async match(work: CatalogWork): Promise<BookView | null> {
    const keys = new Set(bookKeys(summaryOf(work)));
    const sameTitle = (await this.pages.find(
      "books",
      work.title,
    )) as BookView[];
    const same = sameTitle.filter((b) => keysOf(b).some((k) => keys.has(k)));
    const titled = standsFor(same);
    if (titled) return this.store.get("books", titled);
    const hits = await Promise.all(
      work.editions.flatMap((e) =>
        e.isbn13 ? [this.store.findByIsbn(e.isbn13)] : [],
      ),
    );
    const ids = new Set(hits.flatMap((h) => (h ? [h.workId] : [])));
    const books = await Promise.all(
      [...ids].map((id) => this.store.get("books", id)),
    );
    const id = standsFor(books.filter((b) => b !== null));
    return id ? this.store.get("books", id) : null;
  }
}

/** A book Chapter's catalogue doesn't have: read-only in the app. */
function missing(found: WorkResult): WorkResult {
  return { ...found, work: { ...found.work, chapter: "missing" } };
}

/** One key per author, so a book matches whichever author is listed. */
function bookKeys(b: Pick<WorkSummary, "title" | "authors">): string[] {
  return b.authors.map((a) => `${nameKeyOf(b.title)}|${nameKeyOf(a)}`);
}

/** [bookKeys] under every title [b] has: the original's and its editions'. */
function keysOf(b: BookView | ChapterBook): string[] {
  const authors = b.authors.map((a) => a.name);
  return [b, ...b.editions].flatMap(({ title }) =>
    title ? bookKeys({ title, authors }) : [],
  );
}

/**
 * [own]'s details under [existing]'s id, so the reader's shelf, progress and
 * notes still belong to it. Only Chapter's editions are listed; one both have
 * keeps the existing id. The app knows the reader's own copy without it, and
 * [scanned] keeps the one just looked up. A series both have keeps the
 * existing link, whose books have the ids the reader's shelves use.
 */
function shownAs(
  existing: CatalogWork,
  own: BookView | ChapterBook,
  scanned: string | null = null,
): WorkResult {
  const work = workOf(own);
  const idOf = new Map<string, string>();
  for (const e of work.editions) {
    const same =
      e.isbn13 && existing.editions.find((x) => x.isbn13 === e.isbn13);
    idOf.set(e.id, same ? same.id : e.id);
  }
  const taken = new Set(idOf.values());
  const defaultEditionId = work.defaultEditionId
    ? (idOf.get(work.defaultEditionId) ?? null)
    : null;
  return {
    work: {
      ...work,
      id: existing.id,
      chapterId: own.id,
      providerIds: existing.providerIds,
      // Chapter's own series, so a library book's series link opens
      // Chapter's series, not the existing catalogue's.
      series: work.series,
      defaultEditionId,
      editions: [
        ...work.editions.map((e) => ({
          ...e,
          id: idOf.get(e.id)!,
          workId: existing.id,
        })),
        ...existing.editions
          .filter((e) => e.id === scanned && !taken.has(e.id))
          .map((e) => ({ ...e, coverUrl: work.coverUrl ?? e.coverUrl })),
      ],
    },
    editionId: scanned ?? defaultEditionId,
  };
}

/**
 * A book of Chapter's catalogue as readers get it, without admin fields. One
 * first published in another language has its English edition's details when
 * there is one, and each edition says its own.
 */
function workOf(b: BookView | ChapterBook): CatalogWork {
  const shown = shownTranslation(b);
  const translated = b.editions.some((e) =>
    isTranslation(e.language, b.language),
  );
  return {
    id: b.id,
    ...textOf(b, shown),
    ...(translated && { originalTitle: b.title }),
    ...(b.partOf && { partNumber: b.partOf.number }),
    authors: b.authors,
    firstPublishedDate: b.firstPublishedDate,
    language: b.language,
    genres: b.genres,
    series: b.series,
    coverUrl: coverOf(b),
    pageCount: pagesOf(b),
    defaultEditionId: b.defaultEditionId,
    editions: b.editions.map((e): CatalogEdition => ({
      id: e.id,
      workId: e.workId,
      format: e.format,
      isbn10: e.isbn10,
      isbn13: e.isbn13,
      asin: e.asin ?? null,
      publisher: e.publisher,
      publishedDate: e.publishedDate,
      pageCount: e.pageCount,
      audioDurationSec: e.audioDurationSec,
      language: e.language,
      // The work's cover may be a translation's, so each has its own.
      coverUrl: e.coverUrl ?? (translated ? b.coverUrl : null),
      providerIds: e.providerIds,
      ...(translated && {
        text: textOf(b, e),
        translators: (e.contributors ?? [])
          .filter((c) => c.role === "translator")
          .map((c) => c.name),
      }),
    })),
    providerIds: b.providerIds,
    provenance: b.provenance,
    refreshedAt: b.refreshedAt,
    chapter: "own",
  };
}

/** The series a book is shown in: its main one, else its first. */
function mainSeriesOf(
  work: CatalogWork,
): CatalogWork["series"][number] | undefined {
  return work.series.find((s) => s.isPrimary) ?? work.series[0];
}

/** With the cover of the edition the reader has, when Chapter has that one. */
function shelfBookOf(
  work: CatalogWork,
  chapterId: string,
  editionId: string | null | undefined,
  place: PartPlace,
): ShelfBook {
  const edition = work.editions.find(
    // An edition the reader added by ISBN is `isbn-<ISBN-13>` in the app.
    (e) => e.id === editionId || `isbn-${e.isbn13}` === editionId,
  );
  const series = mainSeriesOf(work);
  const { authors, firstPublishedYear } = summaryOf(work);
  const { title, subtitle } = edition?.text ?? work;
  return {
    workId: work.id,
    chapterId,
    title,
    subtitle,
    authors,
    coverUrl: edition?.coverUrl ?? work.coverUrl,
    seriesId: series?.seriesId ?? null,
    seriesName: series?.name ?? null,
    seriesPosition: series?.position ?? null,
    genres: work.genres,
    firstPublishedYear,
    partNumber: work.partNumber ?? null,
    ...place,
  };
}

/** The app opens it by its id; the ref only fills a required field. */
function summaryOfOwn(b: BookSummary): WorkSummary {
  return { ...b, ref: { provider: "openLibrary", externalId: b.id } };
}
