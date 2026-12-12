import { normalizeIsbn } from "../catalog/isbn";
import { shortBlurb } from "../catalog/providers/hardcover";
import {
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
import type { CatalogSource } from "./source";
import {
  coverOf,
  isTranslation,
  pagesOf,
  shownTranslation,
  textOf,
} from "./translations";

/** The reader calls, whichever catalogue answers them. */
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

/** A book on the reader's shelves, and the edition they have. */
export interface ShelfItem {
  workId: string;
  editionId?: string | null;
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

/** The existing catalogue's saved books. */
export interface SavedWorks {
  getWork(id: string): Promise<CatalogWork | null>;
  worksTitled(title: string): Promise<CatalogWork[]>;
  findByIsbn(isbn13s: string[]): Promise<{ workId: string } | null>;
}

/** Books of Chapter's catalogue read to match a list; the newest ones. */
const MAX_INDEXED = 2000;

/**
 * The reader calls for an admin. A book, author or series of Chapter's own
 * catalogue always opens by its id, so one on the admin's shelves keeps
 * working when they switch back. With [source] `chapter`, searches and scans
 * also look there first; what it lacks comes from the existing catalogue,
 * marked `chapter: "missing"` so the app can say so. Book pages, shelves and
 * lists show Chapter's details for the existing catalogue's copy of a book
 * too, under its own id.
 */
export class AdminReaderCatalog implements ReaderCatalog {
  private readonly pages: ChapterCatalogService;

  constructor(
    private readonly existing: ReaderCatalog,
    private readonly store: ChapterStore,
    private readonly source: CatalogSource,
    private readonly saved: SavedWorks,
  ) {
    this.pages = new ChapterCatalogService(store);
  }

  async search(
    uid: string,
    query: SearchQuery,
    page: Page,
  ): Promise<SearchResponse> {
    if (this.source !== "chapter")
      return this.existing.search(uid, query, page);
    if (query.field === "all" || query.field === "isbn") {
      // Some ASINs are also valid ISBN-10s, so both are tried.
      const isbn = normalizeIsbn(query.text);
      const asin = normalizeAsin(query.text);
      const own =
        (isbn && (await this.byCode(isbn))) ||
        (asin && (await this.byCode(asin)));
      if (own)
        return {
          results: [matchedSummaryOf(own)],
          page: 1,
          hasMore: false,
          provider: null,
          degraded: false,
        };
      if (isbn) return this.existing.search(uid, query, page);
    }
    const [own, rest] = await Promise.all([
      this.ownMatches(query),
      this.existing.search(uid, query, page),
    ]);
    const mine = own.map((b) => summaryOf(workOf(b)));
    const keys = new Set(own.flatMap(keysOf));
    const others = rest.results.filter(
      (r) => !bookKeys(r).some((k) => keys.has(k)),
    );
    return {
      ...rest,
      // Every page drops the duplicates; only the first lists your books.
      results: page.page === 1 ? [...mine, ...others] : others,
      degraded: rest.degraded && mine.length === 0,
    };
  }

  async trending(uid: string, limit: number): Promise<SearchResponse> {
    const found = await this.existing.trending(uid, limit);
    return { ...found, results: await this.dressed(found.results) };
  }

  /** Chapter's details for the books on the admin's shelves that it has. */
  async shelf(items: ShelfItem[]): Promise<{ books: ShelfBook[] }> {
    if (this.source !== "chapter" || items.length === 0) return { books: [] };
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
      items.map(async ({ workId, editionId }) => {
        const own = index.byId.get(workId);
        if (own)
          return shelfBookOf(workOf(own), own.id, editionId, placeOf(own));
        const saved = await this.saved.getWork(workId);
        const match = saved && index.match(saved);
        return match
          ? shelfBookOf(
              shownAs(saved, match).work,
              match.id,
              editionId,
              placeOf(match),
            )
          : null;
      }),
    );
    return { books: books.filter((b) => b !== null) };
  }

  async similar(
    uid: string,
    workId: string,
    limit: number,
  ): Promise<SimilarResponse> {
    const own = await this.store.get("books", workId);
    if (!own) {
      const found = await this.existing.similar(uid, workId, limit);
      if (this.source !== "chapter") return found;
      const results = await this.dressed(found.results);
      return { ...found, results, chapter: true };
    }
    return {
      results: [],
      themes: [...own.tropes, ...own.genres].slice(0, 8),
      degraded: false,
    };
  }

  async lookupIsbn(uid: string, rawIsbn: string): Promise<WorkResult> {
    if (this.source !== "chapter")
      return this.existing.lookupIsbn(uid, rawIsbn);
    const isbn = normalizeIsbn(rawIsbn);
    const own = isbn ? await this.byCode(isbn) : null;
    if (own) return this.withVersions(own, own.work.id);
    const found = await this.existing.lookupIsbn(uid, rawIsbn);
    const match = await this.match(found.work);
    // Another edition of a book Chapter has: its details, and the one scanned.
    return match
      ? this.withVersions(shownAs(found.work, match, found.editionId), match.id)
      : this.marked(found);
  }

  async getWork(
    uid: string,
    {
      chapter = false,
      ...target
    }: { workId?: string; ref?: ProviderRef; chapter?: boolean },
  ): Promise<WorkResult> {
    const own = target.workId
      ? await this.store.get("books", target.workId)
      : null;
    if (own) {
      const work = workOf(own);
      if (chapter && this.source === "chapter") work.chapterId = own.id;
      return this.withVersions(
        { work, editionId: own.defaultEditionId },
        own.id,
      );
    }
    const found = await this.existing.getWork(uid, target);
    if (this.source !== "chapter") return found;
    const match = chapter ? await this.match(found.work) : null;
    return match
      ? this.withVersions(shownAs(found.work, match), match.id)
      : this.marked(found);
  }

  async getCovers(uid: string, workId: string): Promise<CoversResponse> {
    const own = await this.store.get("books", workId);
    if (!own) return this.existing.getCovers(uid, workId);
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
    uid: string,
    target: { authorId?: string; ref?: ProviderRef },
  ): Promise<CatalogAuthor> {
    const own = target.authorId
      ? await this.store.get("authors", target.authorId)
      : null;
    if (!own) {
      const found = await this.existing.getAuthor(uid, target);
      return { ...found, works: await this.dressed(found.works) };
    }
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

  async getSeries(
    uid: string,
    target: { seriesId?: string; ref?: ProviderRef },
  ): Promise<CatalogSeries> {
    const own = target.seriesId
      ? await this.store.get("series", target.seriesId)
      : null;
    if (!own) {
      const found = await this.existing.getSeries(uid, target);
      return this.source === "chapter" ? this.seriesShownAs(found) : found;
    }
    return this.ownSeries(own);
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
      ...(this.source === "chapter" && { chapter: true as const }),
    };
  }

  /**
   * Chapter's series in place of [found], under its id: the one of that name,
   * else the one with most of its books. A book both have keeps the existing
   * id, which the reader's shelves use. Without one, [found] with Chapter's
   * details for the books it has.
   */
  private async seriesShownAs(found: CatalogSeries): Promise<CatalogSeries> {
    const { byKey, byId, match } = await this.index();
    const existing = new Map<string, WorkSummary>();
    const ownOf = new Map<WorkSummary, ChapterBook>();
    const shared = new Map<string, { name: string; books: number }>();
    for (const { work } of found.entries) {
      const own = bookKeys(work).flatMap((k) => byKey.get(k) ?? [])[0];
      if (!own || existing.has(own.id)) continue;
      existing.set(own.id, work);
      ownOf.set(work, own);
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
    const own = best && (await this.store.get("series", best[0]));
    if (!own) {
      const works = await this.dressed(found.entries.map((e) => e.work));
      const entries = withParts(found.entries, ownOf);
      const main = (list: CatalogSeries["entries"]) =>
        list.filter((e) => e.isPrimary).length;
      return {
        ...found,
        entries: entries.map((e, i) => ({ ...e, work: works[i]! })),
        // Parts that counted as main books no longer do.
        primaryCount:
          found.primaryCount - (main(found.entries) - main(entries)),
        chapter: true,
      };
    }
    const series = await this.ownSeries(own);
    // A book the existing series lacks may still be on the reader's shelves.
    await Promise.all(
      series.entries.map(async ({ work }) => {
        if (existing.has(work.id!)) return;
        const book = byId.get(work.id!);
        const same = book && (await this.savedCopyOf(book, match));
        if (same) existing.set(work.id!, summaryOf(same));
      }),
    );
    return {
      ...series,
      id: found.id,
      providerIds: found.providerIds,
      entries: series.entries.map((e) => {
        const { id, ref, rating, ratingsCount } =
          existing.get(e.work.id!) ?? e.work;
        const own = byId.get(e.work.id!);
        const description = shortBlurb(
          (own && workOf(own).description) ?? undefined,
        );
        return {
          ...e,
          work: { ...e.work, id, ref, rating, ratingsCount, description },
        };
      }),
    };
  }

  /**
   * [found], with the single volume and parts when [chapterId] is published
   * both ways.
   */
  private async withVersions(
    found: WorkResult,
    chapterId: string,
  ): Promise<WorkResult> {
    const own = await this.store.get("books", chapterId);
    const wholeId = own?.partOf?.bookId ?? chapterId;
    const parts = await this.pages.partsOf(wholeId);
    if (!own || parts.length === 0) return found;
    const whole = own.partOf ? await this.store.get("books", wholeId) : own;
    const index = this.source === "chapter" ? await this.index() : null;
    const version = async (b: ChapterBook): Promise<BookVersion> => {
      const { title, coverUrl, partNumber } = workOf(b);
      const saved =
        b.id === own.id
          ? found.work
          : index && (await this.savedCopyOf(b, index.match));
      return {
        workId: saved?.id ?? b.id,
        chapterId: b.id,
        title,
        coverUrl,
        number: partNumber ?? null,
        hasEditions: b.editions.length > 0,
      };
    };
    return {
      ...found,
      work: {
        ...found.work,
        ...(whole && { single: await version(whole) }),
        parts: await Promise.all(parts.map(version)),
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
    const first = hit && (await this.saved.getWork(hit.workId));
    const work = first?.mergedInto
      ? await this.saved.getWork(first.mergedInto)
      : first;
    return work && isOwn(work) ? work : null;
  }

  /** [list] with Chapter's details for the books it has, ids unchanged. */
  private async dressed(list: WorkSummary[]): Promise<WorkSummary[]> {
    if (this.source !== "chapter" || list.length === 0) return list;
    const { byKey } = await this.index();
    return list.map((r) => {
      const own = bookKeys(r).flatMap((k) => byKey.get(k) ?? [])[0];
      if (!own) return r;
      const s = summaryOf(workOf(own));
      return {
        ...r,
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
  private async index() {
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
    return { byId, byKey, match };
  }

  /** By ISBN-13 or ASIN. */
  private async byCode(code: string): Promise<WorkResult | null> {
    const hit = await this.store.findByIsbn(code);
    const book = hit ? await this.store.get("books", hit.workId) : null;
    return book ? { work: workOf(book), editionId: hit!.editionId } : null;
  }

  /** Your books matching [query]; publishers and subjects aren't indexed. */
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

  /** Says so when Chapter's catalogue doesn't have this book either. */
  private async marked(found: WorkResult): Promise<WorkResult> {
    if (await this.match(found.work)) return found;
    return { ...found, work: { ...found.work, chapter: "missing" } };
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

/**
 * The existing catalogue's [entries] linked as Chapter's books ([ownOf]) are:
 * a part listed with its single volume takes that one's place in the series.
 */
function withParts(
  entries: CatalogSeries["entries"],
  ownOf: Map<WorkSummary, ChapterBook>,
): CatalogSeries["entries"] {
  const listed = new Map(
    entries.flatMap((e) => {
      const own = ownOf.get(e.work);
      return own ? [[own.id, e] as const] : [];
    }),
  );
  return entries.map((e) => {
    const own = ownOf.get(e.work);
    if (!own) return e;
    const linked = {
      ...e,
      chapterId: own.id,
      hasEditions: own.editions.length > 0,
    };
    const whole = own.partOf && listed.get(own.partOf.bookId);
    if (!own.partOf || !whole) return linked;
    const { bookId, number } = own.partOf;
    return {
      ...linked,
      partOf: bookId,
      partNumber: number,
      position: whole.position,
      positionLabel:
        whole.positionLabel && `${whole.positionLabel}, Part ${number}`,
      isPrimary: false,
    };
  });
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
