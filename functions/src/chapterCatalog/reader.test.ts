import { beforeEach, describe, expect, it, vi } from "vitest";

import type { CatalogWork, WorkSummary } from "../catalog/types";
import { AdminReaderCatalog, type ReaderCatalog } from "./reader";
import { ChapterCatalogService, type BookView } from "./service";
import type { CatalogSource } from "./source";
import { MemoryChapterStore } from "./store";

const UID = "admin-uid";
const ISBN = "9780306406157";
const ISBN_B = "9781861972712";
const PAGE = { page: 1, pageSize: 20 };

const hit = (title: string, author: string): WorkSummary => ({
  id: null,
  ref: { provider: "hardcover", externalId: title },
  title,
  subtitle: null,
  authors: [author],
  coverUrl: null,
  firstPublishedYear: null,
  seriesName: null,
  seriesPosition: null,
  pageCount: null,
});

const work = (over: Partial<CatalogWork> = {}): CatalogWork => ({
  id: "existing-1",
  title: "Dune",
  subtitle: null,
  authors: [{ id: null, name: "Frank Herbert" }],
  description: null,
  firstPublishedDate: null,
  language: null,
  genres: [],
  series: [],
  coverUrl: null,
  pageCount: null,
  defaultEditionId: null,
  editions: [],
  providerIds: { hardcover: "1" },
  provenance: {},
  refreshedAt: "2026-12-01T00:00:00Z",
  ...over,
});

describe("AdminReaderCatalog", () => {
  let store: MemoryChapterStore;
  let deal: BookView;
  let found: CatalogWork;
  const existing = {
    search: vi.fn(),
    trending: vi.fn(),
    similar: vi.fn(),
    lookupIsbn: vi.fn(),
    getWork: vi.fn(),
    getCovers: vi.fn(),
    getAuthor: vi.fn(),
    getSeries: vi.fn(),
  };
  const reader = (source: CatalogSource) =>
    new AdminReaderCatalog(existing as unknown as ReaderCatalog, store, source);

  beforeEach(async () => {
    vi.resetAllMocks();
    store = new MemoryChapterStore();
    deal = await new ChapterCatalogService(store).upsertBook(UID, undefined, {
      title: "The Deal",
      authors: ["Elle Kennedy"],
      genres: ["Romance"],
      tropes: ["Fake dating"],
      series: [{ name: "Off-Campus", position: 1 }],
      edition: {
        isbn: ISBN,
        format: "paperback",
        coverUrl: "https://example.com/c.jpg",
      },
    });
    found = work();
    existing.search.mockResolvedValue({
      results: [hit("The Deal", "Elle Kennedy"), hit("The Deal", "Someone")],
      page: 1,
      hasMore: true,
      provider: "hardcover",
      degraded: false,
    });
    existing.getWork.mockImplementation(async () => ({
      work: found,
      editionId: null,
    }));
    existing.lookupIsbn.mockImplementation(async () => ({
      work: found,
      editionId: null,
    }));
  });

  it("lists your books first and drops the existing catalogue's copy", async () => {
    const query = { text: "the deal", field: "all" as const };
    const first = await reader("chapter").search(UID, query, PAGE);
    expect(first.results.map((r) => [r.id, r.authors[0]])).toEqual([
      [deal.id, "Elle Kennedy"],
      [null, "Someone"],
    ]);
    expect(first.hasMore).toBe(true);
    const second = await reader("chapter").search(UID, query, {
      ...PAGE,
      page: 2,
    });
    expect(second.results.map((r) => r.authors[0])).toEqual(["Someone"]);
  });

  it("searches only the field asked for", async () => {
    const ids = async (text: string, field: "title" | "author" | "series") =>
      (
        await reader("chapter").search(UID, { text, field }, PAGE)
      ).results.flatMap((r) => r.id ?? []);
    expect(await ids("kennedy", "author")).toEqual([deal.id]);
    expect(await ids("kennedy", "title")).toEqual([]);
    expect(await ids("off campus", "series")).toEqual([deal.id]);
  });

  it("finds your edition by ISBN, else falls back with a mark", async () => {
    const own = await reader("chapter").lookupIsbn(UID, ISBN);
    expect(own.work).toMatchObject({ id: deal.id, chapter: "own" });
    expect(own.editionId).toBe(deal.editions[0]!.id);
    expect(own.work).not.toHaveProperty("createdBy");
    expect(existing.lookupIsbn).not.toHaveBeenCalled();

    const other = await reader("chapter").lookupIsbn(UID, ISBN_B);
    expect(other.work).toMatchObject({ id: "existing-1", chapter: "missing" });
    expect(found).not.toHaveProperty("chapter");
  });

  it("finds your edition by ASIN, even one that is also an ISBN-10", async () => {
    const chapter = new ChapterCatalogService(store);
    for (const asin of ["B002V1A0WE", "1861972717"]) {
      const book = await chapter.upsertBook(UID, undefined, {
        title: `Audio ${asin}`,
        edition: { format: "audible", asin },
      });
      for (const field of ["all", "isbn"] as const) {
        const { results } = await reader("chapter").search(
          UID,
          { text: asin, field },
          PAGE,
        );
        expect(results.map((r) => r.id)).toEqual([book.id]);
      }
    }
    expect(existing.search).not.toHaveBeenCalled();
  });

  it("doesn't mark an existing book your catalogue also has", async () => {
    const open = async () =>
      (await reader("chapter").getWork(UID, { workId: "existing-1" })).work
        .chapter;
    expect(await open()).toBe("missing");
    found = work({
      title: "The Deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
    });
    expect(await open()).toBeUndefined();
    // Another title, the same ISBN.
    const edition = { ...deal.editions[0]!, id: "x", workId: "existing-1" };
    found = work({ title: "Off-Campus 1", editions: [edition] });
    expect(await open()).toBeUndefined();
  });

  it("uses the existing catalogue when chosen, but still opens your books", async () => {
    const r = reader("existing");
    await r.lookupIsbn(UID, ISBN);
    expect(existing.lookupIsbn).toHaveBeenCalledWith(UID, ISBN);
    expect(
      (await r.search(UID, { text: "the deal", field: "all" }, PAGE)).results,
    ).toHaveLength(2);
    expect(
      (await r.getWork(UID, { workId: "existing-1" })).work.chapter,
    ).toBeUndefined();
    expect((await r.getWork(UID, { workId: deal.id })).work.title).toBe(
      "The Deal",
    );
  });

  it("serves your authors, series, covers and themes", async () => {
    const r = reader("chapter");
    const author = await r.getAuthor(UID, { authorId: deal.authors[0]!.id! });
    expect(author.works.map((w) => w.id)).toEqual([deal.id]);
    const series = await r.getSeries(UID, {
      seriesId: deal.series[0]!.seriesId!,
    });
    expect(series.entries[0]).toMatchObject({
      position: 1,
      work: { id: deal.id },
    });
    expect((await r.getCovers(UID, deal.id)).covers).toHaveLength(1);
    expect((await r.similar(UID, deal.id, 12)).themes).toEqual([
      "Fake dating",
      "Romance",
    ]);
    expect(existing.getAuthor).not.toHaveBeenCalled();
  });
});
