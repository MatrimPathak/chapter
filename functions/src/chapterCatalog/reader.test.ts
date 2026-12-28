import { beforeEach, describe, expect, it, vi } from "vitest";

import type { CatalogWork, WorkSummary } from "../catalog/types";
import {
  ChapterReaderCatalog,
  NOT_IN_CHAPTER,
  type FindingCatalog,
} from "./reader";
import { ChapterCatalogService, type BookView } from "./service";
import { MemoryChapterStore } from "./store";

const UID = "reader-uid";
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

describe("ChapterReaderCatalog", () => {
  let store: MemoryChapterStore;
  let deal: BookView;
  let found: CatalogWork;
  const existing = {
    search: vi.fn(),
    trending: vi.fn(),
    similar: vi.fn(),
    getWork: vi.fn(),
    lookupIsbn: vi.fn(),
  };
  const savedSeries = vi.fn();
  const reader = (indexTtlMs = 0, now?: () => number) =>
    new ChapterReaderCatalog(
      existing as unknown as FindingCatalog,
      store,
      {
        getWork: async (id: string) => (id === found.id ? found : null),
        worksTitled: async (title: string) =>
          title === found.title ? [found] : [],
        findByIsbn: async (isbns: string[]) =>
          found.editions.some((e) => e.isbn13 && isbns.includes(e.isbn13))
            ? { workId: found.id }
            : null,
        getSeries: savedSeries,
      },
      indexTtlMs,
      now,
    );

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
      editionId: "e-scan",
    }));
  });

  describe("a book first published in another language", () => {
    const SV = "Män som hatar kvinnor";
    const EN = "The Girl with the Dragon Tattoo";
    let girl: BookView;
    beforeEach(async () => {
      girl = await new ChapterCatalogService(store).upsertBook(UID, undefined, {
        title: SV,
        subtitle: "Roman",
        description: "En flicka.",
        language: "sv",
        authors: ["Stieg Larsson"],
        series: [{ name: "Millennium", position: 1 }],
        coverUrl: "https://example.com/sv.jpg",
        editions: [
          { language: "sv" },
          {
            language: "en",
            title: EN,
            isbn: ISBN_B,
            coverUrl: "https://example.com/en.jpg",
            description: "A girl.",
            contributors: [{ name: "Reg Keeland", role: "translator" }],
          },
        ],
      });
      found = work({
        title: EN,
        authors: [{ id: null, name: "Stieg Larsson" }],
      });
      existing.search.mockResolvedValue({
        results: [hit(EN, "Stieg Larsson")],
        page: 1,
        hasMore: false,
        provider: "hardcover",
        degraded: false,
      });
    });

    it("shows the English edition's details, and each edition's own", async () => {
      const { work: shown } = await reader().getWork(UID, {
        workId: "existing-1",
        chapter: true,
      });
      expect(shown).toMatchObject({
        id: "existing-1",
        chapterId: girl.id,
        title: EN,
        // The Swedish one isn't the English edition's.
        subtitle: null,
        description: "A girl.",
        coverUrl: "https://example.com/en.jpg",
        language: "sv",
        originalTitle: SV,
      });
      expect(shown.editions).toMatchObject([
        {
          text: { title: SV, subtitle: "Roman", description: "En flicka." },
          coverUrl: "https://example.com/sv.jpg",
          translators: [],
        },
        { text: { title: EN, subtitle: null }, translators: ["Reg Keeland"] },
      ]);
    });

    it("is found by either title, and listed once in English", async () => {
      for (const text of ["dragon tattoo", "hatar kvinnor"])
        for (const field of ["all", "title"] as const) {
          const r = await reader().search(UID, { text, field }, PAGE);
          expect(r.results.map((x) => [x.id, x.title])).toEqual([
            [girl.id, EN],
          ]);
        }
      const author = await reader().getAuthor(UID, {
        authorId: girl.authors[0]!.id!,
      });
      expect(author.works.map((w) => w.title)).toEqual([EN]);
    });

    it("shows the edition on the reader's shelf", async () => {
      const [sv, en] = girl.editions;
      for (const [editionId, title] of [
        [sv!.id, SV],
        [en!.id, EN],
        [null, EN],
      ] as const) {
        const { books } = await reader().shelf([
          { workId: "existing-1", editionId },
        ]);
        expect(books.map((b) => b.title)).toEqual([title]);
      }
    });

    it("opens Chapter's series for a shelf book's old series, whatever its title", async () => {
      const fire = await new ChapterCatalogService(store).upsertBook(
        UID,
        undefined,
        {
          title: "The Girl Who Played with Fire",
          authors: ["Stieg Larsson"],
          series: [{ name: "Millennium", position: 2 }],
        },
      );
      savedSeries.mockResolvedValue({
        id: "s-old",
        name: "Millennium",
        description: null,
        entries: [
          {
            work: hit("The Girl Who Played with Fire", "Stieg Larsson"),
            position: 2,
            positionLabel: "2",
            isPrimary: true,
          },
        ],
        primaryCount: 1,
        providerIds: {},
        refreshedAt: "2026-12-01T00:00:00Z",
      });
      const { entries } = await reader().getSeries(UID, { seriesId: "s-old" });
      // Chapter's ids: the app finds the shelf's copy by its Chapter id.
      expect(entries.map((e) => [e.work.id, e.work.title])).toEqual([
        [girl.id, EN],
        [fire.id, "The Girl Who Played with Fire"],
      ]);
    });

    it("keeps the original's details without an English edition", async () => {
      await new ChapterCatalogService(store).removeEdition(
        UID,
        girl.id,
        girl.editions[1]!.id,
      );
      const { work: shown } = await reader().getWork(UID, {
        workId: girl.id,
      });
      expect(shown.title).toBe(SV);
      expect(shown).not.toHaveProperty("originalTitle");
      expect(shown.editions[0]).not.toHaveProperty("text");
    });
  });

  it("shows pages added or changed on an edition after the book was", async () => {
    const admin = new ChapterCatalogService(store);
    const pages = async () => [
      (await reader().getWork(UID, { workId: deal.id })).work.pageCount,
      (
        await reader().getSeries(UID, {
          seriesId: deal.series[0]!.seriesId!,
        })
      ).entries[0]!.work.pageCount,
    ];
    expect(await pages()).toEqual([null, null]);
    const first = deal.editions[0]!.id;
    await admin.saveEdition(UID, deal.id, undefined, { pageCount: 694 });
    expect(await pages()).toEqual([694, 694]);
    // The default edition's win.
    await admin.saveEdition(UID, deal.id, first, { pageCount: 342 });
    expect(await pages()).toEqual([342, 342]);
    await admin.saveEdition(UID, deal.id, first, { pageCount: 350 });
    expect(await pages()).toEqual([350, 350]);
  });

  it("tells readers which books collect a series entry", async () => {
    const admin = new ChapterCatalogService(store);
    const shadow = await admin.upsertBook(UID, undefined, {
      title: "Shadow Me",
      series: [{ name: "Shatter Me", position: 4.5 }],
    });
    const find = await admin.upsertBook(UID, undefined, {
      title: "Find Me",
      contains: [shadow.id],
    });
    const series = await reader().getSeries(UID, {
      seriesId: shadow.series[0]!.seriesId!,
    });
    expect(
      series.entries.map((e) => [
        e.chapterId,
        e.collectedIn,
        e.collectedInTitles,
      ]),
    ).toEqual([[shadow.id, [find.id], ["Find Me"]]]);
  });

  describe("a book that collects others", () => {
    it("lists what a collection holds, and where a book is held", async () => {
      const admin = new ChapterCatalogService(store);
      const book = (title: string, isbn: string) =>
        admin.upsertBook(UID, undefined, {
          title,
          authors: ["Ali Hazelwood"],
          editions: [{ isbn }],
        });
      const bound = await book("Bound", "9780593550403");
      const unbound = await book("Unbound", "9780593550410");
      const both = await admin.upsertBook(UID, undefined, {
        title: "Bound and Unbound",
        authors: ["Ali Hazelwood"],
        contains: [bound.id, unbound.id],
      });

      const { work: collection } = await reader().getWork(UID, {
        workId: both.id,
        chapter: true,
      });
      expect(collection.contained!.map((b) => [b.title, b.chapterId])).toEqual([
        ["Bound", bound.id],
        ["Unbound", unbound.id],
      ]);
      expect(collection.collectedIn).toBeUndefined();
      expect(collection.parts).toBeUndefined();

      const { work: part } = await reader().getWork(UID, {
        workId: unbound.id,
        chapter: true,
      });
      expect(part.collectedIn!.map((b) => b.title)).toEqual([
        "Bound and Unbound",
      ]);
      expect(part.contained).toBeUndefined();

      const { work: alone } = await reader().getWork(UID, {
        workId: deal.id,
        chapter: true,
      });
      expect(alone.contained).toBeUndefined();
      expect(alone.collectedIn).toBeUndefined();
    });
  });

  describe("a book also published in parts", () => {
    const AUTHOR = "George R. R. Martin";
    const [SINGLE, ONE, TWO] = [
      "9780553106633",
      "9780006479901",
      "9780007119554",
    ];
    let storm: BookView;
    let steel: BookView;
    let blood: BookView;
    beforeEach(async () => {
      const admin = new ChapterCatalogService(store);
      storm = await admin.upsertBook(UID, undefined, {
        title: "A Storm of Swords",
        authors: [AUTHOR],
        description: "The whole story.",
        series: [{ name: "A Song of Ice and Fire", position: 3 }],
        editions: [{ isbn: SINGLE }],
      });
      const part = (title: string, isbn: string) =>
        admin.upsertBook(UID, undefined, {
          title,
          partOf: { bookId: storm.id },
          editions: [{ isbn }],
        });
      steel = await part("Steel and Snow", ONE!);
      blood = await part("Blood and Gold", TWO!);
    });
    const edition = (id: string, isbn13: string) =>
      ({ id, workId: "existing-1", isbn13 }) as CatalogWork["editions"][number];

    it("opens the version scanned and lists the others", async () => {
      const { work: w, editionId } = await reader().lookupIsbn(UID, ONE!);
      expect(w.id).toBe(steel.id);
      expect(editionId).toBe(steel.editions[0]!.id);
      expect(w.description).toBe("The whole story.");
      expect(w.partNumber).toBe(1);
      expect(w.series[0]).toMatchObject({
        position: 3,
        positionLabel: "3, Part 1",
        isPrimary: false,
      });
      expect(w.single).toMatchObject({ workId: storm.id, number: null });
      expect(w.parts!.map((p) => [p.workId, p.number])).toEqual([
        [steel.id, 1],
        [blood.id, 2],
      ]);
      const whole = await reader().lookupIsbn(UID, SINGLE!);
      expect(whole.work.id).toBe(storm.id);
      expect(whole.work.partNumber).toBeUndefined();
      expect(whole.work.parts).toHaveLength(2);
    });

    it("never gives two versions the existing catalogue's one book", async () => {
      for (const title of ["A Storm of Swords", "Storm of Swords, Books 1-2"]) {
        found = work({
          title,
          authors: [{ id: null, name: AUTHOR }],
          editions: [edition("a", ONE!), edition("b", TWO!)],
        });
        // The shelf's copy holds the whole story, so it is the single volume.
        const { work: shown } = await reader().getWork(UID, {
          workId: "existing-1",
          chapter: true,
        });
        expect(shown.chapterId).toBe(storm.id);
        expect(shown.single!.workId).toBe("existing-1");
        expect(shown.parts!.map((p) => p.workId)).toEqual([steel.id, blood.id]);
        const { books } = await reader().shelf([
          { workId: "existing-1" },
          { workId: steel.id },
        ]);
        expect(books.map((b) => [b.title, b.partNumber, b.partCount])).toEqual([
          ["A Storm of Swords", null, null],
          ["Steel and Snow", 1, 2],
        ]);
      }
    });

    it("keeps a part's own shelf copy apart from the single volume", async () => {
      found = work({
        title: "Steel and Snow",
        authors: [{ id: null, name: AUTHOR }],
        editions: [edition("a", ONE!)],
      });
      const { work: shown } = await reader().getWork(UID, {
        workId: "existing-1",
        chapter: true,
      });
      expect(shown.chapterId).toBe(steel.id);
      expect(shown.single!.workId).toBe(storm.id);
    });

    it("counts them as one book in the series, linked to each other", async () => {
      const series = await reader().getSeries(UID, {
        seriesId: storm.series[0]!.seriesId!,
      });
      expect(series.primaryCount).toBe(1);
      expect(
        series.entries.map((e) => [e.work.id, e.chapterId, e.partOf]),
      ).toEqual([
        [storm.id, storm.id, null],
        [steel.id, steel.id, storm.id],
        [blood.id, blood.id, storm.id],
      ]);
      expect(series.entries.map((e) => e.positionLabel)).toEqual([
        "3",
        "3, Part 1",
        "3, Part 2",
      ]);
    });

    it("says which part comes before, even with a gap in the numbers", async () => {
      const admin = new ChapterCatalogService(store);
      await admin.upsertBook(UID, blood.id, {
        partOf: { bookId: storm.id, number: 3 },
      });
      const { books } = await reader().shelf([
        { workId: steel.id },
        { workId: blood.id },
      ]);
      expect(books.map((b) => [b.partNumber, b.partBefore])).toEqual([
        [1, null],
        [3, 1],
      ]);
    });
  });

  it("lists your books first and drops the existing catalogue's copy", async () => {
    const query = { text: "the deal", field: "all" as const };
    const first = await reader().search(UID, query, PAGE);
    expect(first.results.map((r) => [r.id, r.authors[0]])).toEqual([
      [deal.id, "Elle Kennedy"],
      [null, "Someone"],
    ]);
    expect(first.hasMore).toBe(true);
    const second = await reader().search(UID, query, {
      ...PAGE,
      page: 2,
    });
    expect(second.results.map((r) => r.authors[0])).toEqual(["Someone"]);
  });

  it("searches only the field asked for", async () => {
    existing.search.mockResolvedValue({ results: [], page: 1 });
    const ids = async (text: string, field: "title" | "author" | "series") =>
      (await reader().search(UID, { text, field }, PAGE)).results.flatMap(
        (r) => r.id ?? [],
      );
    expect(await ids("kennedy", "author")).toEqual([deal.id]);
    expect(await ids("kennedy", "title")).toEqual([]);
    expect(await ids("off campus", "series")).toEqual([deal.id]);
  });

  it("scans Chapter's catalogue first, then the providers read-only", async () => {
    const own = await reader().lookupIsbn(UID, ISBN);
    expect(own.work).toMatchObject({
      id: deal.id,
      chapterId: deal.id,
      chapter: "own",
    });
    expect(own.editionId).toBe(deal.editions[0]!.id);
    expect(own.work).not.toHaveProperty("createdBy");
    expect(existing.lookupIsbn).not.toHaveBeenCalled();

    // Not in Chapter: the provider's book, read-only.
    const other = await reader().lookupIsbn(UID, ISBN_B);
    expect(other).toMatchObject({
      work: { id: "existing-1", chapter: "missing" },
      editionId: "e-scan",
    });
    expect(found).not.toHaveProperty("chapter");

    // Another edition of a book Chapter has: Chapter's book.
    found = work({
      title: "The Deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
    });
    const same = await reader().lookupIsbn(UID, ISBN_B);
    expect(same.work).toMatchObject({ id: deal.id, chapter: "own" });
  });

  it("looks an ISBN up in Chapter's catalogue only for imports", async () => {
    await expect(reader().lookupIsbn(UID, ISBN_B, true)).rejects.toMatchObject({
      code: "not-found",
      message: NOT_IN_CHAPTER,
    });
    expect(existing.lookupIsbn).not.toHaveBeenCalled();
    expect(existing.search).not.toHaveBeenCalled();
  });

  it("finds your edition by ASIN, even one that is also an ISBN-10", async () => {
    const chapter = new ChapterCatalogService(store);
    for (const asin of ["B002V1A0WE", "1861972717"]) {
      const book = await chapter.upsertBook(UID, undefined, {
        title: `Audio ${asin}`,
        edition: { format: "audible", asin },
      });
      for (const field of ["all", "isbn"] as const) {
        const { results } = await reader().search(
          UID,
          { text: asin, field },
          PAGE,
        );
        expect(results.map((r) => r.id)).toEqual([book.id]);
      }
    }
    expect(existing.search).not.toHaveBeenCalled();
  });

  it("opens a saved book Chapter lacks read-only, without a provider call", async () => {
    const open = async () =>
      (await reader().getWork(UID, { workId: "existing-1" })).work.chapter;
    expect(await open()).toBe("missing");
    found = work({
      title: "The Deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
    });
    expect(await open()).toBe("own");
    // Another title, the same ISBN.
    const edition = { ...deal.editions[0]!, id: "x", workId: "existing-1" };
    found = work({ title: "Off-Campus 1", editions: [edition] });
    expect(await open()).toBe("own");
    expect(existing.getWork).not.toHaveBeenCalled();
    // Not saved anywhere: not found.
    await expect(
      reader().getWork(UID, { workId: "nowhere" }),
    ).rejects.toMatchObject({ code: "not-found" });
  });

  it("opens a search result as Chapter's book, or read-only when it lacks it", async () => {
    const ref = { provider: "hardcover" as const, externalId: "9" };
    found = work({
      title: "The deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
    });
    const mine = await reader().getWork(UID, { ref });
    expect(mine.work).toMatchObject({
      id: deal.id,
      chapterId: deal.id,
      chapter: "own",
    });
    found = work();
    const other = await reader().getWork(UID, { ref });
    expect(other.work).toMatchObject({ id: "existing-1", chapter: "missing" });
    expect(existing.getWork).toHaveBeenCalledWith(UID, { ref });
  });

  it("shows your details for an existing book, under its own id", async () => {
    const mine = deal.editions[0]!;
    const shared = { ...mine, id: "e-shared", workId: "existing-1" };
    const other = {
      ...shared,
      id: "e-other",
      isbn13: ISBN_B,
      coverUrl: "https://example.com/old.jpg",
    };
    found = work({
      title: "The Deal",
      authors: [{ id: "a-old", name: "Elle Kennedy" }],
      description: "Old",
      series: [{ ...deal.series[0]!, name: "Off-campus", seriesId: "s-old" }],
      editions: [other, { ...shared, coverUrl: null }],
    });
    const target = { workId: "existing-1", chapter: true };
    const shown = await reader().getWork(UID, target);
    expect(shown.work).toMatchObject({
      id: "existing-1",
      chapter: "own",
      chapterId: deal.id,
      genres: ["Romance"],
      description: null,
      authors: deal.authors,
      // Chapter's series, not the existing one ("s-old").
      series: [{ name: "Off-Campus", seriesId: deal.series[0]!.seriesId }],
      providerIds: { hardcover: "1" },
      defaultEditionId: "e-shared",
    });
    expect(
      shown.work.editions.map((e) => [e.id, e.workId, e.coverUrl]),
    ).toEqual([["e-shared", "existing-1", mine.coverUrl]]);
    expect(shown.editionId).toBe("e-shared");

    // An edition only yours has, on a book matched by title.
    found = { ...found, editions: [other], series: [] };
    const added = (await reader().getWork(UID, target)).work;
    expect(added.editions.map((e) => [e.id, e.workId])).toEqual([
      [mine.id, "existing-1"],
    ]);
    expect(added.series[0]!.seriesId).toBe(deal.series[0]!.seriesId);

    // Matched by ISBN alone.
    found = work({ title: "Off-Campus 1", editions: [shared] });
    expect((await reader().getWork(UID, target)).work.title).toBe("The Deal");
  });

  it("gives Chapter's details for the books on the shelves, and says which it lacks", async () => {
    found = work({
      title: "The deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
      coverUrl: "https://example.com/old.jpg",
    });
    const items = [
      { workId: "existing-1", editionId: "e-any" },
      { workId: deal.id },
      { workId: "unknown" },
      { workId: "manual-1" },
    ];
    const { books, missing } = await reader().shelf(items);
    expect(books.map((b) => b.workId)).toEqual(["existing-1", deal.id]);
    expect(missing).toEqual(["unknown", "manual-1"]);
    expect(books[0]).toEqual({
      workId: "existing-1",
      // Chapter's id, which Chapter's series list the book by.
      chapterId: deal.id,
      partNumber: null,
      partCount: null,
      partBefore: null,
      title: "The Deal",
      subtitle: null,
      authors: ["Elle Kennedy"],
      coverUrl: "https://example.com/c.jpg",
      // Chapter's series, which the shelf then groups the book under.
      seriesId: deal.series[0]!.seriesId,
      seriesName: "Off-Campus",
      seriesPosition: 1,
      genres: ["Romance"],
      firstPublishedYear: null,
    });
    expect(books[1]!.chapterId).toBe(deal.id);
    expect(await reader().shelf([])).toEqual({ books: [], missing: [] });
  });

  it("matches a book once added by hand by its title and author, else its ISBN", async () => {
    const { books, missing } = await reader().shelf([
      { workId: "manual-a", title: "The deal", authors: ["Elle Kennedy"] },
      { workId: `manual-${ISBN}` },
      { workId: "manual-b", editionId: `isbn-${ISBN}`, title: "Renamed" },
      { workId: "manual-c", title: "The Deal", authors: ["Someone Else"] },
      { workId: "manual-d" },
    ]);
    expect(books.map((b) => [b.workId, b.chapterId, b.title])).toEqual([
      ["manual-a", deal.id, "The Deal"],
      [`manual-${ISBN}`, deal.id, "The Deal"],
      ["manual-b", deal.id, "The Deal"],
    ]);
    expect(missing).toEqual(["manual-c", "manual-d"]);
    // Nothing saved is looked up for them.
    expect(existing.getWork).not.toHaveBeenCalled();
  });

  it("brings a hidden shelf book back once Chapter has it", async () => {
    found = work({
      title: "Dune",
      authors: [{ id: null, name: "Frank Herbert" }],
    });
    let clock = 0;
    const r = reader(1000, () => clock);
    expect((await r.shelf([{ workId: "existing-1" }])).missing).toEqual([
      "existing-1",
    ]);
    await new ChapterCatalogService(store).upsertBook(UID, undefined, {
      title: "Dune",
      authors: ["Frank Herbert"],
    });
    // The index is reused for a while, then read again.
    expect((await r.shelf([{ workId: "existing-1" }])).missing).toHaveLength(1);
    clock = 1000;
    const again = await r.shelf([{ workId: "existing-1" }]);
    expect(again.missing).toEqual([]);
    expect(again.books[0]!.title).toBe("Dune");
  });

  it("puts a shelf book in Chapter's own series, even one renamed from the existing one", async () => {
    // Saved from the existing catalogue as book 2 of its only series, which
    // Chapter has under another name.
    found = work({
      title: "The deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
      series: [
        {
          seriesId: "existing-series",
          name: "Some Other Name",
          position: 2,
          positionLabel: null,
          isPrimary: true,
        },
      ],
    });
    const { books } = await reader().shelf([{ workId: "existing-1" }]);
    expect(books[0]!.seriesId).toBe(deal.series[0]!.seriesId);
    expect(books[0]!.seriesName).toBe("Off-Campus");
  });

  it("opens Chapter's books from Discover's lists, with its details", async () => {
    const list = [hit("THE DEAL", "Elle Kennedy"), hit("Dune", "Herbert")];
    existing.trending.mockResolvedValue({ results: list });
    existing.similar.mockResolvedValue({ results: list });
    existing.search.mockResolvedValue({
      results: list,
      page: 2,
      hasMore: false,
    });
    const r = reader();
    for (const shown of [
      (await r.trending(UID, 5)).results,
      (await r.similar(UID, "x", 5)).results,
      (await r.search(UID, { text: "x y", field: "all" }, { ...PAGE, page: 2 }))
        .results,
    ])
      expect(shown).toEqual([
        {
          ...list[0],
          id: deal.id,
          title: "The Deal",
          coverUrl: "https://example.com/c.jpg",
        },
        list[1],
      ]);
  });

  it("searches only Chapter's books for imports", async () => {
    const query = { text: "the deal", field: "all" as const };
    const { results } = await reader().search(UID, query, PAGE, true);
    expect(results.map((r) => r.id)).toEqual([deal.id]);
    const isbn = await reader().search(
      UID,
      { text: ISBN_B, field: "isbn" },
      PAGE,
      true,
    );
    expect(isbn.results).toEqual([]);
    expect(existing.search).not.toHaveBeenCalled();
  });

  it("opens Chapter's series for a series saved from the existing catalogue", async () => {
    const chapter = new ChapterCatalogService(store);
    const prequel = await chapter.upsertBook(UID, undefined, {
      title: "The Prequel",
      authors: ["Elle Kennedy"],
      series: [{ name: "Off-Campus", position: 0 }],
    });
    const old = { ...hit("The Deal", "Elle Kennedy"), id: "w-old" };
    const entry = (w: WorkSummary) => ({ position: 5, work: w });
    const open = (name: string) => {
      savedSeries.mockResolvedValue({
        id: "s-old",
        name,
        entries: [entry(old), entry(hit("Colouring Book", "Someone"))],
      });
      return reader().getSeries(UID, { seriesId: "s-old" });
    };
    // By name, or by the books in it when the names differ.
    for (const name of ["Off Campus", "Hockey Boys"]) {
      const shown = await open(name);
      expect(shown).toMatchObject({
        id: deal.series[0]!.seriesId,
        name: "Off-Campus",
        chapter: true,
      });
      expect(shown.entries.map((e) => [e.position, e.work.id])).toEqual([
        [0, prequel.id],
        [1, deal.id],
      ]);
    }
    // None of its books are Chapter's: not found.
    old.title = "Another";
    await expect(open("Off Campus")).rejects.toMatchObject({
      code: "not-found",
    });
    savedSeries.mockResolvedValue(null);
    await expect(
      reader().getSeries(UID, { seriesId: "s-none" }),
    ).rejects.toMatchObject({ code: "not-found" });
    await expect(
      reader().getSeries(UID, {
        ref: { provider: "hardcover", externalId: "1" },
      }),
    ).rejects.toMatchObject({ code: "not-found" });
  });

  it("serves only Chapter's authors and covers", async () => {
    await expect(
      reader().getAuthor(UID, { authorId: "a-old" }),
    ).rejects.toMatchObject({ code: "not-found" });
    // A shelf book under the existing id gets Chapter's covers.
    found = work({
      title: "The Deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
    });
    expect((await reader().getCovers(UID, "existing-1")).covers).toHaveLength(
      1,
    );
    found = work();
    expect(await reader().getCovers(UID, "existing-1")).toEqual({
      covers: [],
      partial: false,
    });
  });

  it("sends the formatting of descriptions and bios", async () => {
    const chapter = new ChapterCatalogService(store);
    const rich = [
      {
        type: "paragraph" as const,
        content: [{ text: "Hi", bold: true as const }],
      },
    ];
    await chapter.upsertBook(UID, deal.id, { descriptionRich: rich });
    await chapter.upsertAuthor(UID, deal.authors[0]!.id!, { bioRich: rich });
    const seriesId = deal.series[0]!.seriesId!;
    await chapter.upsertSeries(UID, seriesId, { descriptionRich: rich });
    const r = reader();
    const { work: own } = await r.getWork(UID, { workId: deal.id });
    expect(own).toMatchObject({ description: "Hi", descriptionRich: rich });
    expect(
      await r.getAuthor(UID, { authorId: deal.authors[0]!.id! }),
    ).toMatchObject({ bio: "Hi", bioRich: rich });
    expect(await r.getSeries(UID, { seriesId })).toMatchObject({
      description: "Hi",
      descriptionRich: rich,
    });
  });

  it("serves your authors, series, covers and themes", async () => {
    const r = reader();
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
  });
});
