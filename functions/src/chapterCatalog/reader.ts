import { normalizeIsbn } from "../catalog/isbn";
import {
  matchedSummaryOf,
  summaryOf,
  type CatalogService,
  type CoversResponse,
  type WorkResult,
} from "../catalog/service";
import type {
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
import type { ChapterStore } from "./store";
import type { CatalogSource } from "./source";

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

/**
 * The reader calls for an admin. A book, author or series of Chapter's own
 * catalogue always opens by its id, so one on the admin's shelves keeps
 * working when they switch back. With [source] `chapter`, searches and scans
 * also look there first; what it lacks comes from the existing catalogue,
 * marked `chapter: "missing"` so the app can say so.
 */
export class AdminReaderCatalog implements ReaderCatalog {
  private readonly pages: ChapterCatalogService;

  constructor(
    private readonly existing: ReaderCatalog,
    private readonly store: ChapterStore,
    private readonly source: CatalogSource,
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
    const keys = new Set(mine.flatMap(bookKeys));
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

  trending(uid: string, limit: number): Promise<SearchResponse> {
    return this.existing.trending(uid, limit);
  }

  async similar(
    uid: string,
    workId: string,
    limit: number,
  ): Promise<SimilarResponse> {
    const own = await this.store.get("books", workId);
    if (!own) return this.existing.similar(uid, workId, limit);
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
    return own ?? this.marked(await this.existing.lookupIsbn(uid, rawIsbn));
  }

  async getWork(
    uid: string,
    target: { workId?: string; ref?: ProviderRef },
  ): Promise<WorkResult> {
    const own = target.workId
      ? await this.store.get("books", target.workId)
      : null;
    if (own) return { work: workOf(own), editionId: own.defaultEditionId };
    const found = await this.existing.getWork(uid, target);
    return this.source === "chapter" ? this.marked(found) : found;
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
    if (!own) return this.existing.getAuthor(uid, target);
    const page = await this.pages.getAuthor(own.id);
    return {
      id: own.id,
      name: own.name,
      bio: own.bio,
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
    if (!own) return this.existing.getSeries(uid, target);
    const page = await this.pages.getSeries(own.id);
    return {
      id: own.id,
      name: own.name,
      description: own.description,
      entries: page.entries.map(({ book, ...entry }) => ({
        ...entry,
        work: summaryOfOwn(book),
      })),
      primaryCount: page.primaryCount,
      isCompleted: own.isCompleted,
      author: page.author,
      providerIds: {},
      refreshedAt: own.updatedAt,
    };
  }
  // ─── Internals ───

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
      if (field === "title") return words(`${b.title} ${b.subtitle ?? ""}`);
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
    if (await this.has(found.work)) return found;
    return { ...found, work: { ...found.work, chapter: "missing" } };
  }

  /** By title and author, else by any of its editions' ISBNs. */
  private async has(work: CatalogWork): Promise<boolean> {
    const keys = new Set(bookKeys(summaryOf(work)));
    const sameTitle = (await this.pages.find(
      "books",
      work.title,
    )) as BookView[];
    if (
      sameTitle.some((b) =>
        bookKeys(summaryOf(workOf(b))).some((k) => keys.has(k)),
      )
    )
      return true;
    const hits = await Promise.all(
      work.editions.flatMap((e) =>
        e.isbn13 ? [this.store.findByIsbn(e.isbn13)] : [],
      ),
    );
    return hits.some((h) => h !== null);
  }
}

/** One key per author, so a book matches whichever author is listed. */
function bookKeys(b: Pick<WorkSummary, "title" | "authors">): string[] {
  return b.authors.map((a) => `${nameKeyOf(b.title)}|${nameKeyOf(a)}`);
}

/** A book of Chapter's catalogue as readers get it, without admin fields. */
function workOf(b: BookView): CatalogWork {
  return {
    id: b.id,
    title: b.title,
    subtitle: b.subtitle,
    authors: b.authors,
    description: b.description,
    firstPublishedDate: b.firstPublishedDate,
    language: b.language,
    genres: b.genres,
    series: b.series,
    coverUrl: b.coverUrl,
    pageCount: b.pageCount,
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
      coverUrl: e.coverUrl,
      providerIds: e.providerIds,
    })),
    providerIds: b.providerIds,
    provenance: b.provenance,
    refreshedAt: b.refreshedAt,
    chapter: "own",
  };
}

/** The app opens it by its id; the ref only fills a required field. */
function summaryOfOwn(b: BookSummary): WorkSummary {
  return { ...b, ref: { provider: "openLibrary", externalId: b.id } };
}
