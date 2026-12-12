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
    new AdminReaderCatalog(
      existing as unknown as ReaderCatalog,
      store,
      source,
      {
        getWork: async (id) => (id === found.id ? found : null),
        worksTitled: async (title) => (title === found.title ? [found] : []),
        findByIsbn: async (isbns) =>
          found.editions.some((e) => e.isbn13 && isbns.includes(e.isbn13))
            ? { workId: found.id }
            : null,
      },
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
      editionId: null,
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
      const { work: shown } = await reader("chapter").getWork(UID, {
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
          const r = await reader("chapter").search(UID, { text, field }, PAGE);
          expect(r.results.map((x) => [x.id, x.title])).toEqual([
            [girl.id, EN],
          ]);
        }
      const author = await reader("chapter").getAuthor(UID, {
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
        const { books } = await reader("chapter").shelf([
          { workId: "existing-1", editionId },
        ]);
        expect(books.map((b) => b.title)).toEqual([title]);
      }
    });

    it("keeps the shelf's id in a series, whatever title it's saved under", async () => {
      // The existing series lists another book of it, but not this one.
      await new ChapterCatalogService(store).upsertBook(UID, undefined, {
        title: "The Girl Who Played with Fire",
        authors: ["Stieg Larsson"],
        series: [{ name: "Millennium", position: 2 }],
      });
      existing.getSeries.mockResolvedValue({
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
      const authors = [{ id: null, name: "Stieg Larsson" }];
      const edition = { ...girl.editions[1]!, id: "e-old" };
      for (const saved of [
        work({ title: EN, authors }),
        work({ title: SV, authors }),
        work({ title: "Verblendung", authors, editions: [edition] }),
      ]) {
        found = saved;
        const { entries } = await reader("chapter").getSeries(UID, {
          seriesId: "s-old",
        });
        expect(entries[0]!.work).toMatchObject({ id: "existing-1", title: EN });
      }
    });

    it("keeps the original's details without an English edition", async () => {
      await new ChapterCatalogService(store).removeEdition(
        UID,
        girl.id,
        girl.editions[1]!.id,
      );
      const { work: shown } = await reader("chapter").getWork(UID, {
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
      (await reader("chapter").getWork(UID, { workId: deal.id })).work
        .pageCount,
      (
        await reader("chapter").getSeries(UID, {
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
      const { work: w, editionId } = await reader("chapter").lookupIsbn(
        UID,
        ONE!,
      );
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
      const whole = await reader("chapter").lookupIsbn(UID, SINGLE!);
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
        const { work: shown } = await reader("chapter").getWork(UID, {
          workId: "existing-1",
          chapter: true,
        });
        expect(shown.chapterId).toBe(storm.id);
        expect(shown.single!.workId).toBe("existing-1");
        expect(shown.parts!.map((p) => p.workId)).toEqual([steel.id, blood.id]);
        const { books } = await reader("chapter").shelf([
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
      const { work: shown } = await reader("chapter").getWork(UID, {
        workId: "existing-1",
        chapter: true,
      });
      expect(shown.chapterId).toBe(steel.id);
      expect(shown.single!.workId).toBe(storm.id);
    });

    it("counts them as one book in the series, linked to each other", async () => {
      found = work({
        title: "A Storm of Swords",
        authors: [{ id: null, name: AUTHOR }],
        editions: [edition("a", ONE!), edition("b", TWO!)],
      });
      existing.getSeries.mockResolvedValue({
        id: "s-old",
        name: "A Song of Ice and Fire",
        description: null,
        entries: [
          {
            work: { ...hit("A Storm of Swords", AUTHOR), id: "existing-1" },
            position: 3,
            positionLabel: "3",
            isPrimary: true,
          },
        ],
        primaryCount: 1,
        providerIds: {},
        refreshedAt: "",
      });
      const series = await reader("chapter").getSeries(UID, {
        seriesId: "s-old",
      });
      expect(series.primaryCount).toBe(1);
      expect(
        series.entries.map((e) => [e.work.id, e.chapterId, e.partOf]),
      ).toEqual([
        ["existing-1", storm.id, null],
        [steel.id, steel.id, storm.id],
        [blood.id, blood.id, storm.id],
      ]);
      expect(series.entries.map((e) => e.positionLabel)).toEqual([
        "3",
        "3, Part 1",
        "3, Part 2",
      ]);
    });

    it("links them in the existing series when Chapter has none", async () => {
      const admin = new ChapterCatalogService(store);
      await admin.upsertBook(UID, storm.id, { series: [] });
      const entry = (title: string, position: number) => ({
        work: { ...hit(title, AUTHOR), id: `old ${title}` },
        position,
        positionLabel: String(position),
        isPrimary: true,
      });
      const open = async (titles: string[]) => {
        existing.getSeries.mockResolvedValue({
          id: "s-old",
          name: "A Song of Ice and Fire",
          description: null,
          entries: titles.map((t, i) => entry(t, i + 3)),
          primaryCount: titles.length,
          providerIds: {},
          refreshedAt: "",
        });
        return reader("chapter").getSeries(UID, { seriesId: "s-old" });
      };
      const series = await open([
        "A Storm of Swords",
        "Steel and Snow",
        "Blood and Gold",
        "A Feast for Crows",
      ]);
      expect(series.primaryCount).toBe(2);
      expect(
        series.entries.map((e) => [
          e.work.id,
          e.partOf ?? null,
          e.positionLabel,
          e.isPrimary,
        ]),
      ).toEqual([
        ["old A Storm of Swords", null, "3", true],
        ["old Steel and Snow", storm.id, "3, Part 1", false],
        ["old Blood and Gold", storm.id, "3, Part 2", false],
        ["old A Feast for Crows", null, "6", true],
      ]);
      expect(series.entries[0]!.chapterId).toBe(storm.id);

      // Without the single volume there is nothing to be a part of.
      const alone = await open(["Steel and Snow", "A Feast for Crows"]);
      expect(alone.primaryCount).toBe(2);
      expect(alone.entries[0]).toMatchObject({
        positionLabel: "3",
        isPrimary: true,
      });
    });

    it("says which part comes before, even with a gap in the numbers", async () => {
      const admin = new ChapterCatalogService(store);
      await admin.upsertBook(UID, blood.id, {
        partOf: { bookId: storm.id, number: 3 },
      });
      const { books } = await reader("chapter").shelf([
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

  it("shows your details when another edition of your book is scanned", async () => {
    const scanned = { ...deal.editions[0]!, id: "e-scan", isbn13: ISBN_B };
    found = work({
      title: "The Deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
      editions: [scanned, { ...scanned, id: "e-x", isbn13: null }],
    });
    existing.lookupIsbn.mockResolvedValue({ work: found, editionId: "e-scan" });
    const shown = await reader("chapter").lookupIsbn(UID, ISBN_B);
    expect(shown).toMatchObject({
      editionId: "e-scan",
      work: { id: "existing-1", chapterId: deal.id, genres: ["Romance"] },
    });
    expect(shown.work.editions.map((e) => e.id)).toEqual([
      deal.editions[0]!.id,
      "e-scan",
    ]);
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
    const shown = await reader("chapter").getWork(UID, target);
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
    const added = (await reader("chapter").getWork(UID, target)).work;
    expect(added.editions.map((e) => [e.id, e.workId])).toEqual([
      [mine.id, "existing-1"],
    ]);
    expect(added.series[0]!.seriesId).toBe(deal.series[0]!.seriesId);

    // Matched by ISBN alone.
    found = work({ title: "Off-Campus 1", editions: [shared] });
    expect((await reader("chapter").getWork(UID, target)).work.title).toBe(
      "The Deal",
    );
  });

  it("gives your details for the books on the shelves, only when switched on", async () => {
    found = work({
      title: "The deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
      coverUrl: "https://example.com/old.jpg",
    });
    const items = [
      { workId: "existing-1", editionId: "e-any" },
      { workId: deal.id },
      { workId: "unknown" },
    ];
    const { books } = await reader("chapter").shelf(items);
    expect(books.map((b) => b.workId)).toEqual(["existing-1", deal.id]);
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
    expect(await reader("existing").shelf(items)).toEqual({ books: [] });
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
    const { books } = await reader("chapter").shelf([{ workId: "existing-1" }]);
    expect(books[0]!.seriesId).toBe(deal.series[0]!.seriesId);
    expect(books[0]!.seriesName).toBe("Off-Campus");
  });

  it("uses your titles and covers in the existing catalogue's lists", async () => {
    const list = [hit("THE DEAL", "Elle Kennedy"), hit("Dune", "Herbert")];
    existing.trending.mockResolvedValue({ results: list });
    existing.similar.mockResolvedValue({ results: list });
    existing.getAuthor.mockResolvedValue({ works: list });
    const lists = async (source: CatalogSource) => {
      const r = reader(source);
      return [
        (await r.trending(UID, 5)).results,
        (await r.similar(UID, "x", 5)).results,
        (await r.getAuthor(UID, { authorId: "x" })).works,
      ];
    };
    for (const shown of await lists("chapter"))
      expect(shown).toEqual([
        {
          ...list[0],
          title: "The Deal",
          coverUrl: "https://example.com/c.jpg",
        },
        list[1],
      ]);
    for (const shown of await lists("existing")) expect(shown).toEqual(list);
  });

  it("shows your series instead of the existing one, linked to the shelves", async () => {
    const chapter = new ChapterCatalogService(store);
    const prequel = await chapter.upsertBook(UID, undefined, {
      title: "The Prequel",
      authors: ["Elle Kennedy"],
      description: "Before it all.",
      series: [{ name: "Off-Campus", position: 0 }],
    });
    const old = { ...hit("The Deal", "Elle Kennedy"), id: "w-old", rating: 4 };
    const entry = (w: WorkSummary) => ({ position: 5, work: w });
    const open = async (source: CatalogSource, name: string) => {
      existing.getSeries.mockResolvedValue({
        id: "s-old",
        name,
        entries: [entry(old), entry(hit("Colouring Book", "Someone"))],
      });
      return reader(source).getSeries(UID, { seriesId: "s-old" });
    };
    // By name, or by the books in it when the names differ.
    for (const name of ["Off Campus", "Hockey Boys"]) {
      const shown = await open("chapter", name);
      expect(shown).toMatchObject({
        id: "s-old",
        name: "Off-Campus",
        chapter: true,
      });
      expect(
        shown.entries.map((e) => [e.position, e.work.id, e.work.title]),
      ).toEqual([
        [0, prequel.id, "The Prequel"],
        [1, "w-old", "The Deal"],
      ]);
      expect(shown.entries[0]!.work.description).toBe("Before it all.");
      expect(shown.entries[1]!.work).toMatchObject({
        ref: old.ref,
        rating: 4,
        coverUrl: "https://example.com/c.jpg",
      });
    }
    expect((await open("existing", "Off Campus")).entries).toHaveLength(2);

    // The existing catalogue has the prequel, but not in its series.
    found = work({
      title: "The Prequel",
      authors: [{ id: null, name: "Elle Kennedy" }],
    });
    const linked = await open("chapter", "Off Campus");
    expect(linked.entries.map((e) => e.work.id)).toEqual([
      "existing-1",
      "w-old",
    ]);

    // None of its books are yours: the existing series as it is.
    old.title = "Another";
    const other = await open("chapter", "Off Campus");
    expect(other.entries.map((e) => e.work.title)).toEqual([
      "Another",
      "Colouring Book",
    ]);
  });

  it("leaves the existing record alone when switched off or not for showing", async () => {
    found = work({
      title: "The Deal",
      authors: [{ id: null, name: "Elle Kennedy" }],
    });
    const open = async (source: CatalogSource, chapter?: boolean) =>
      (await reader(source).getWork(UID, { workId: "existing-1", chapter }))
        .work;
    expect(await open("existing", true)).toBe(found);
    expect(await open("chapter")).toBe(found);
    found = work();
    expect((await open("chapter", true)).chapter).toBe("missing");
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
    const r = reader("chapter");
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
