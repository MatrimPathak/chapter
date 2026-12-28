import { beforeEach, describe, expect, it } from "vitest";

import { AdminError } from "../admin/service";
import { parseInput } from "../catalog/callables";
import { MemoryCatalogStore } from "../catalog/store";
import { chapterSchemas } from "./callables";
import {
  ChapterCatalogService,
  nameKeyOf,
  searchKeysOf,
  words,
  type BookView,
} from "./service";
import { ChapterIsbnTaken, MemoryChapterStore } from "./store";

const ADMIN = "admin-uid";
// The same book as ISBN-13 and ISBN-10, and a second book.
const ISBN = "9780306406157";
const ISBN10 = "0306406152";
const ISBN_B = "9781861972712";
const MISSING = "0193a000-0000-7000-8000-000000000009";

const titles = (list: unknown[]) => (list as BookView[]).map((b) => b.title);

describe("ChapterCatalogService", () => {
  let store: MemoryChapterStore;
  let clock: Date;
  let chapter: ChapterCatalogService;
  const tick = () => {
    clock = new Date(clock.getTime() + 60_000);
  };
  beforeEach(() => {
    store = new MemoryChapterStore();
    clock = new Date("2026-12-05T10:00:00Z");
    chapter = new ChapterCatalogService(store, () => clock);
  });
  const add = (input: Parameters<ChapterCatalogService["upsertBook"]>[2]) =>
    chapter.upsertBook(ADMIN, undefined, input);

  describe("a book published in parts", () => {
    const SERIES = "A Song of Ice and Fire";
    let storm: BookView;
    beforeEach(async () => {
      storm = await add({
        title: "A Storm of Swords",
        authors: ["George R. R. Martin"],
        genres: ["Fantasy"],
        language: "en",
        coverUrl: "https://example.com/storm.jpg",
        series: [{ name: SERIES, position: 3 }],
      });
    });

    it("gives a part the main book's details and the next number", async () => {
      const one = await add({
        title: "Steel and Snow",
        partOf: { bookId: storm.id },
        authors: ["Ignored"],
      });
      const two = await add({
        title: "Blood and Gold",
        partOf: { bookId: storm.id },
      });
      expect(one).toMatchObject({
        authors: storm.authors,
        genres: ["Fantasy"],
        language: "en",
        coverUrl: null,
        partOf: { bookId: storm.id, number: 1, title: "A Storm of Swords" },
      });
      expect(one.series[0]).toMatchObject({
        position: 3,
        positionLabel: "3, Part 1",
        isPrimary: false,
      });
      expect(two.partOf!.number).toBe(2);
      expect(await chapter.count("authors")).toBe(1);
      const parts = await chapter.listParts(storm.id);
      expect(parts.map((p) => [p.title, p.partNumber, p.coverUrl])).toEqual([
        ["Steel and Snow", 1, "https://example.com/storm.jpg"],
        ["Blood and Gold", 2, "https://example.com/storm.jpg"],
      ]);
    });

    it("links a book already added, replacing its number, and unlinks it", async () => {
      const old = await add({
        title: "Steel and Snow",
        authors: ["George R. R. Martin"],
        series: [{ name: SERIES, position: 3.1, isPrimary: true }],
        editions: [{ isbn: ISBN }],
      });
      const id = storm.series[0]!.seriesId!;
      expect((await chapter.getSeries(id)).primaryCount).toBe(2);
      const linked = await chapter.upsertBook(ADMIN, old.id, {
        partOf: { bookId: storm.id, number: 2 },
      });
      expect(linked.editions[0]!.isbn13).toBe(ISBN);
      const page = await chapter.getSeries(id);
      expect(page.entries[1]!.editions).toEqual([
        expect.objectContaining({
          format: linked.editions[0]!.format,
          title: "Steel and Snow",
          isbn13: ISBN,
          asin: null,
        }),
      ]);
      expect(page.primaryCount).toBe(1);
      expect(page.entries.map((e) => e.positionLabel)).toEqual([
        "3",
        "3, Part 2",
      ]);
      const alone = await chapter.upsertBook(ADMIN, old.id, { partOf: null });
      expect(alone.partOf).toBeNull();
      expect(alone.series[0]!.positionLabel).toBe("3");
      expect(await chapter.listParts(storm.id)).toEqual([]);
    });

    it("keeps parts in step with the main book", async () => {
      const one = await add({
        title: "Steel and Snow",
        partOf: { bookId: storm.id },
      });
      await chapter.upsertBook(ADMIN, storm.id, {
        title: "Storm of Swords",
        genres: ["Epic fantasy"],
        series: [{ name: SERIES, position: 4 }],
      });
      expect(await chapter.getBook(one.id)).toMatchObject({
        title: "Steel and Snow",
        genres: ["Epic fantasy"],
        partOf: { title: "Storm of Swords" },
        series: [{ position: 4, positionLabel: "4, Part 1" }],
      });
      // An edit to the part itself keeps the link.
      const edited = await chapter.upsertBook(ADMIN, one.id, {
        title: "Steel",
      });
      expect(edited.partOf!.number).toBe(1);
    });

    it("refuses a link that makes no sense", async () => {
      const one = await add({
        title: "Steel and Snow",
        partOf: { bookId: storm.id },
      });
      const other = await add({ title: "Other" });
      const link = (id: string, bookId: string, number?: number) =>
        chapter.upsertBook(ADMIN, id, { partOf: { bookId, number } });
      await expect(link(storm.id, storm.id)).rejects.toThrow("part of itself");
      await expect(link(other.id, one.id)).rejects.toThrow("is itself a part");
      await expect(link(storm.id, other.id)).rejects.toThrow(
        "parts of its own",
      );
      await expect(link(other.id, storm.id, 1)).rejects.toThrow(
        "already part 1",
      );
      await expect(chapter.remove("books", storm.id)).rejects.toThrow(
        "has parts",
      );
    });
  });

  describe("a book that collects others", () => {
    const SERIES = "Shatter Me";
    let shadow: BookView;
    let reveal: BookView;
    let find: BookView;
    beforeEach(async () => {
      shadow = await add({
        title: "Shadow Me",
        series: [{ name: SERIES, position: 4.5 }],
      });
      reveal = await add({
        title: "Reveal Me",
        series: [{ name: SERIES, position: 5.5 }],
      });
      find = await add({
        title: "Find Me",
        series: [{ name: SERIES, position: null }],
        contains: [shadow.id, reveal.id, shadow.id],
      });
    });

    it("keeps each book once and lists them in order", async () => {
      expect(find.contains).toEqual([shadow.id, reveal.id]);
      expect(titles(await chapter.listContained(find.id))).toEqual([
        "Shadow Me",
        "Reveal Me",
      ]);
    });

    it("says on each series entry which books collect it", async () => {
      const page = await chapter.getSeries(shadow.series[0]!.seriesId!);
      expect(
        page.entries.map((e) => [
          e.book.title,
          e.collectedIn,
          e.collectedInTitles,
        ]),
      ).toEqual([
        ["Shadow Me", [find.id], ["Find Me"]],
        ["Reveal Me", [find.id], ["Find Me"]],
        ["Find Me", [], []],
      ]);
    });

    it("takes books off, and none with null", async () => {
      const fewer = await chapter.upsertBook(ADMIN, find.id, {
        contains: [reveal.id],
      });
      expect(fewer.contains).toEqual([reveal.id]);
      const none = await chapter.upsertBook(ADMIN, find.id, { contains: null });
      expect(none.contains).toEqual([]);
      expect(await chapter.listContained(find.id)).toEqual([]);
    });

    it("leaves the books it collects alone when other fields change", async () => {
      const renamed = await chapter.upsertBook(ADMIN, find.id, {
        title: "Find Me (collection)",
      });
      expect(renamed.contains).toEqual([shadow.id, reveal.id]);
    });

    it("skips a collected book that was deleted", async () => {
      await chapter.remove("books", reveal.id);
      expect(titles(await chapter.listContained(find.id))).toEqual([
        "Shadow Me",
      ]);
    });

    it("refuses what makes no sense", async () => {
      const other = await add({ title: "Other" });
      const set = (id: string, contains: string[]) =>
        chapter.upsertBook(ADMIN, id, { contains });
      await expect(set(other.id, [other.id])).rejects.toThrow("contain itself");
      await expect(set(other.id, [MISSING])).rejects.toThrow(
        "isn't in the catalogue",
      );
      await expect(set(other.id, [find.id])).rejects.toThrow(
        "collects other books itself",
      );
      await expect(set(shadow.id, [other.id])).rejects.toThrow(
        "is collected in “Find Me”",
      );
      const many = Array.from(
        { length: 21 },
        (_, i) =>
          `0193a000-0000-7000-8000-0000000001${String(i).padStart(2, "0")}`,
      );
      await expect(set(other.id, many)).rejects.toThrow("at most 20");
    });

    it("accepts a list of ids from the callable", () => {
      const ok = chapterSchemas.UpsertBookInput.safeParse({
        fields: { contains: [shadow.id] },
      });
      expect(ok.success).toBe(true);
      const bad = chapterSchemas.UpsertBookInput.safeParse({
        fields: { contains: ["not an id"] },
      });
      expect(bad.success).toBe(false);
    });
  });

  describe("adding a book", () => {
    it("saves every field, its first edition and who added it", async () => {
      const book = await add({
        title: "  The Deal ",
        subtitle: "A novel",
        authors: ["Elle Kennedy"],
        description: "Hockey.",
        firstPublishedDate: "2015-02-17",
        language: "en",
        genres: ["Romance", "romance", " New Adult "],
        tropes: ["Fake dating"],
        moods: ["Sports"],
        series: [{ name: "Off-Campus", position: 1 }],
        pageCount: 400,
        coverUrl: "https://example.com/c.jpg",
        edition: {
          isbn: ISBN10,
          format: "audiobook",
          publisher: "Piatkus",
          audioDurationSec: 36_000,
          language: "en",
        },
      });
      expect(book).toMatchObject({
        title: "The Deal",
        subtitle: "A novel",
        description: "Hockey.",
        genres: ["Romance", "New Adult"],
        tropes: ["Fake dating"],
        moods: ["Sports"],
        addedByAdmin: true,
        createdBy: ADMIN,
        createdAt: clock.toISOString(),
      });
      expect(book.provenance.title?.provider).toBe("chapter");
      expect(book.editions).toHaveLength(1);
      expect(book.editions[0]).toMatchObject({
        isbn13: ISBN,
        isbn10: ISBN10,
        format: "audiobook",
        publisher: "Piatkus",
        audioDurationSec: 36_000,
        // No cover of its own: it shows the book's, and follows it if it changes.
        coverUrl: null,
      });
      expect(book.coverUrl).toBe("https://example.com/c.jpg");
      expect(book.defaultEditionId).toBe(book.editions[0]!.id);
      expect(book).not.toHaveProperty("searchKeys");
      expect(await store.findByIsbn(ISBN)).toEqual({
        workId: book.id,
        editionId: book.editions[0]!.id,
      });
    });

    it("needs a title and a valid ISBN", async () => {
      await expect(add({ title: "  " })).rejects.toThrow(AdminError);
      await expect(
        add({ title: "X", edition: { isbn: "1234567890" } }),
      ).rejects.toMatchObject({ code: "invalid-argument" });
    });

    it("ignores the provider catalog: an ISBN Hardcover has is no conflict", async () => {
      const providerCatalog = new MemoryCatalogStore();
      providerCatalog.isbnIndex.set(ISBN, {
        workId: "hardcover-work",
        editionId: "hardcover-edition",
      });
      const before = structuredClone([...providerCatalog.isbnIndex]);

      const book = await add({ title: "Mine", edition: { isbn: ISBN } });

      expect(book.editions[0]!.isbn13).toBe(ISBN);
      expect([...providerCatalog.isbnIndex]).toEqual(before);
      expect(providerCatalog.works.size).toBe(0);
    });

    it("refuses an ISBN another book of the catalogue has, naming it", async () => {
      await add({ title: "First", edition: { isbn: ISBN } });
      await expect(
        add({ title: "Second", edition: { isbn: ISBN10 } }),
      ).rejects.toMatchObject({
        code: "already-exists",
        message: expect.stringContaining("“First” in your catalogue"),
      });
      expect(store.books.size).toBe(1);
    });

    it("turns an ISBN taken during the save into the same message", async () => {
      const first = await add({ title: "First" });
      store.saveBook = async () => {
        throw new ChapterIsbnTaken(ISBN, first.id);
      };
      await expect(
        add({ title: "Racing", edition: { isbn: ISBN } }),
      ).rejects.toMatchObject({
        code: "already-exists",
        message: expect.stringContaining("“First”"),
      });
    });
  });

  describe("authors and series typed on a book", () => {
    it("creates them once and links later books to the same record", async () => {
      const one = await add({
        title: "The Deal",
        authors: ["Elle Kennedy"],
        series: [{ name: "Off-Campus", position: 1 }],
      });
      const two = await add({
        title: "The Mistake",
        authors: ["elle  kennedy"],
        series: [{ name: "off-campus", position: 2 }],
      });
      expect(store.authors.size).toBe(1);
      expect(store.series.size).toBe(1);
      expect(two.authors).toEqual(one.authors);
      expect(two.authors[0]!.name).toBe("Elle Kennedy");
      expect(two.series[0]).toMatchObject({
        seriesId: one.series[0]!.seriesId,
        name: "Off-Campus",
        position: 2,
        positionLabel: "2",
        isPrimary: true,
      });
    });

    it("keeps several series, labels and extras", async () => {
      const book = await add({
        title: "A Novella",
        series: [
          { name: "Universe", position: 0.5 },
          { name: "Box set", position: 1, label: "1-3", isPrimary: false },
        ],
      });
      expect(book.series).toMatchObject([
        {
          name: "Universe",
          position: 0.5,
          positionLabel: "0.5",
          isPrimary: false,
        },
        { name: "Box set", positionLabel: "1-3", isPrimary: false },
      ]);
      expect(book.seriesIds).toHaveLength(2);
    });

    it("renaming an author or series updates their books", async () => {
      const book = await add({
        title: "The Deal",
        authors: ["Elle Kenedy"],
        series: [{ name: "Off Campus", position: 1 }],
      });
      await chapter.upsertAuthor(ADMIN, book.authors[0]!.id!, {
        name: "Elle Kennedy",
      });
      await chapter.upsertSeries(ADMIN, book.series[0]!.seriesId!, {
        name: "Off-Campus",
      });
      const after = await chapter.getBook(book.id);
      expect(after.authors[0]!.name).toBe("Elle Kennedy");
      expect(after.series[0]!.name).toBe("Off-Campus");
      expect(titles(await chapter.find("books", "kennedy"))).toEqual([
        "The Deal",
      ]);
      expect(await chapter.find("books", "kenedy")).toEqual([]);
    });
  });

  describe("editing a book", () => {
    it("changes only the fields sent and clears those set to null", async () => {
      const book = await add({
        title: "The Deal",
        subtitle: "A novel",
        authors: ["Elle Kennedy"],
        pageCount: 400,
      });
      tick();
      const edited = await chapter.upsertBook("other-admin", book.id, {
        subtitle: null,
        pageCount: 410,
      });
      expect(edited).toMatchObject({
        title: "The Deal",
        subtitle: null,
        pageCount: 410,
        authors: book.authors,
        createdBy: ADMIN,
        updatedBy: "other-admin",
        updatedAt: clock.toISOString(),
      });
    });

    it("chooses the default edition among its own", async () => {
      const book = await add({ title: "X", edition: { isbn: ISBN } });
      const withTwo = await chapter.saveEdition(ADMIN, book.id, undefined, {
        isbn: ISBN_B,
        format: "ebook",
      });
      const second = withTwo.editions[1]!.id;
      const chosen = await chapter.upsertBook(ADMIN, book.id, {
        defaultEditionId: second,
      });
      expect(chosen.defaultEditionId).toBe(second);
      await expect(
        chapter.upsertBook(ADMIN, book.id, { defaultEditionId: MISSING }),
      ).rejects.toMatchObject({ code: "invalid-argument" });
    });

    it("says when the book isn't in the catalogue", async () => {
      await expect(
        chapter.upsertBook(ADMIN, MISSING, { title: "X" }),
      ).rejects.toMatchObject({ code: "not-found" });
    });
  });

  describe("editions", () => {
    it("adds, edits and removes editions, keeping ISBNs in step", async () => {
      const book = await add({ title: "X", edition: { isbn: ISBN } });
      const first = book.editions[0]!.id;

      const two = await chapter.saveEdition(ADMIN, book.id, undefined, {
        isbn: ISBN_B,
        format: "hardcover",
        pageCount: 500,
      });
      expect(two.editions).toHaveLength(2);
      expect((await store.findByIsbn(ISBN_B))!.workId).toBe(book.id);

      // Changing an ISBN frees the old one.
      const second = two.editions[1]!.id;
      const edited = await chapter.saveEdition(ADMIN, book.id, second, {
        isbn: null,
        publisher: "Orbit",
      });
      expect(edited.editions[1]).toMatchObject({
        isbn13: null,
        publisher: "Orbit",
        pageCount: 500,
        format: "hardcover",
      });
      expect(await store.findByIsbn(ISBN_B)).toBeNull();

      // Removing the default edition makes the next one the default.
      const removed = await chapter.removeEdition(ADMIN, book.id, first);
      expect(removed.editions.map((e) => e.id)).toEqual([second]);
      expect(removed.defaultEditionId).toBe(second);
      expect(await store.findByIsbn(ISBN)).toBeNull();
    });

    it("Audible and Kindle editions have an ASIN: checked, unique, searchable, freed", async () => {
      const ASIN = "B002V1A0WE";
      const book = await add({
        title: "X",
        edition: { format: "kindle", asin: " b002v1a0we " },
      });
      const id = book.editions[0]!.id;
      expect(book.editions[0]).toMatchObject({ asin: ASIN, isbn13: null });
      const found = async (q: string) =>
        (await chapter.find("books", q)).map((b) => b.id);
      expect(await found(ASIN.toLowerCase())).toEqual([book.id]);

      await expect(
        chapter.saveEdition(ADMIN, book.id, undefined, {
          format: "kindle",
          asin: ASIN,
        }),
      ).rejects.toMatchObject({
        code: "already-exists",
        message: `Another edition of this book already has ASIN ${ASIN}.`,
      });
      await expect(
        add({ title: "Y", edition: { format: "kindle", asin: ASIN } }),
      ).rejects.toMatchObject({
        code: "already-exists",
        message: expect.stringContaining(`“X” in your catalogue`),
      });
      await expect(
        add({ title: "Y", edition: { format: "kindle", asin: "B00" } }),
      ).rejects.toMatchObject({ code: "invalid-argument" });

      // An edit that doesn't mention it keeps it; another format drops it.
      const kept = await chapter.saveEdition(ADMIN, book.id, id, {
        publisher: "Orbit",
      });
      expect(kept.editions[0]!.asin).toBe(ASIN);
      const print = await chapter.saveEdition(ADMIN, book.id, id, {
        format: "paperback",
      });
      expect(print.editions[0]).toMatchObject({ asin: null });
      expect(await store.findByIsbn(ASIN)).toBeNull();
    });

    it("Audible and Kindle editions have no ISBN, and becoming one frees it", async () => {
      const book = await add({
        title: "X",
        editions: [{ format: "audible", isbn: ISBN_B }, { isbn: ISBN }],
      });
      expect(book.editions[0]).toMatchObject({ isbn13: null, isbn10: null });
      const changed = await chapter.saveEdition(
        ADMIN,
        book.id,
        book.editions[1]!.id,
        { format: "kindle" },
      );
      expect(changed.editions[1]!.isbn13).toBeNull();
      expect(store.isbns.size).toBe(0);
    });

    it("an ASIN that is also a valid ISBN-10 finds its book", async () => {
      const book = await add({
        title: "X",
        edition: { format: "audible", asin: ISBN10 },
      });
      const found = await chapter.find("books", ISBN10);
      expect(found.map((b) => b.id)).toEqual([book.id]);
    });

    it("audio editions have no pages; the book's come from one that does", async () => {
      const book = await add({
        title: "X",
        editions: [
          { format: "audible", pageCount: 300 },
          { format: "paperback", pageCount: 412 },
        ],
      });
      expect(book.editions.map((e) => e.pageCount)).toEqual([null, 412]);
      expect(book.pageCount).toBe(412);
      const changed = await chapter.saveEdition(
        ADMIN,
        book.id,
        book.editions[1]!.id,
        { format: "audiobook" },
      );
      expect(changed.editions[1]!.pageCount).toBeNull();
    });

    it("refuses the same ISBN twice on one book, or another book's", async () => {
      const book = await add({ title: "X", edition: { isbn: ISBN } });
      await expect(
        chapter.saveEdition(ADMIN, book.id, undefined, { isbn: ISBN10 }),
      ).rejects.toMatchObject({
        code: "already-exists",
        message: expect.stringContaining("Another edition of this book"),
      });
      const other = await add({ title: "Other", edition: { isbn: ISBN_B } });
      await expect(
        chapter.saveEdition(ADMIN, book.id, undefined, { isbn: ISBN_B }),
      ).rejects.toMatchObject({ code: "already-exists" });
      expect(other.editions).toHaveLength(1);
    });

    it("says when an edition isn't on the book", async () => {
      const book = await add({ title: "X" });
      await expect(
        chapter.saveEdition(ADMIN, book.id, MISSING, { format: "ebook" }),
      ).rejects.toMatchObject({ code: "not-found" });
      await expect(
        chapter.removeEdition(ADMIN, book.id, MISSING),
      ).rejects.toMatchObject({ code: "not-found" });
    });
  });

  describe("author and series pages", () => {
    it("an author: bio and photo, their books oldest first", async () => {
      await add({
        title: "The Mistake",
        authors: ["Elle Kennedy"],
        series: [{ name: "Off-Campus", position: 2 }],
        firstPublishedDate: "2015-05",
      });
      const deal = await add({
        title: "The Deal",
        authors: ["Elle Kennedy", "Co Writer"],
        firstPublishedDate: "2015-02",
      });
      const id = deal.authors[0]!.id!;
      await chapter.upsertAuthor(ADMIN, id, {
        bio: " Writes romance. ",
        photoUrl: "https://example.com/elle.jpg",
        photoCredit: "Publisher",
        birthDate: "1980",
      });
      const page = await chapter.getAuthor(id);
      expect(page.author).toMatchObject({
        name: "Elle Kennedy",
        bio: "Writes romance.",
        photoUrl: "https://example.com/elle.jpg",
        photoCredit: "Publisher",
        birthDate: "1980",
        deathDate: null,
      });
      expect(page.author).not.toHaveProperty("nameKey");
      expect(page.books.map((b) => b.title)).toEqual([
        "The Deal",
        "The Mistake",
      ]);
      expect(page.books[1]).toMatchObject({
        seriesName: "Off-Campus",
        seriesPosition: 2,
      });
      expect(page.books[0]).toMatchObject({
        firstPublishedYear: 2015,
        authors: ["Elle Kennedy", "Co Writer"],
      });
    });

    it("a series: books in order, main entries counted, its main author", async () => {
      const three = await add({
        title: "Three",
        authors: ["A. Writer"],
        series: [{ name: "Saga", position: 3 }],
      });
      await add({
        title: "Novella",
        authors: ["Guest"],
        series: [{ name: "Saga", position: 1.5 }],
      });
      await add({
        title: "One",
        authors: ["A. Writer"],
        series: [{ name: "Saga", position: 1 }],
      });
      await add({
        title: "Companion",
        series: [{ name: "Saga", position: null }],
      });
      const id = three.series[0]!.seriesId!;
      await chapter.upsertSeries(ADMIN, id, {
        description: "An epic.",
        isCompleted: false,
        plannedCount: 5,
      });

      const page = await chapter.getSeries(id);
      expect(page.series).toMatchObject({
        name: "Saga",
        description: "An epic.",
        isCompleted: false,
        plannedCount: 5,
      });
      expect(page.entries.map((e) => e.book.title)).toEqual([
        "One",
        "Novella",
        "Three",
        "Companion",
      ]);
      expect(page.entries.map((e) => e.isPrimary)).toEqual([
        true,
        false,
        true,
        false,
      ]);
      expect(page.primaryCount).toBe(2);
      expect(page.author).toBe("A. Writer");
      expect(page.entries[1]!.book).toMatchObject({
        seriesName: "Saga",
        seriesPosition: 1.5,
      });
    });

    it("adds an author or series on its own, needing a name", async () => {
      const author = await chapter.upsertAuthor(ADMIN, undefined, {
        name: "New Author",
      });
      expect((await chapter.getAuthor(author.id)).books).toEqual([]);
      await expect(
        chapter.upsertSeries(ADMIN, undefined, { description: "x" }),
      ).rejects.toMatchObject({ code: "invalid-argument" });
      await expect(chapter.getSeries(MISSING)).rejects.toMatchObject({
        code: "not-found",
      });
    });
  });

  it("gives a new author or series name to every linked book, past one page", async () => {
    let authorId = "";
    let seriesId = "";
    for (let i = 0; i < 501; i++) {
      const book = await add({
        title: `Book ${i}`,
        authors: ["Prolific Writer"],
        series: [{ name: "Long Saga", position: i + 1 }],
      });
      authorId = book.authors[0]!.id!;
      seriesId = book.series[0]!.seriesId!;
    }
    await chapter.upsertAuthor(ADMIN, authorId, { name: "Renamed Writer" });
    await chapter.upsertSeries(ADMIN, seriesId, { name: "Renamed Saga" });
    const books = await store.booksLinkedTo("authorIds", authorId, 1000);
    expect(books).toHaveLength(501);
    expect(books.every((b) => b.authors[0]!.name === "Renamed Writer")).toBe(
      true,
    );
    expect(books.every((b) => b.series[0]!.name === "Renamed Saga")).toBe(true);
    expect(books.every((b) => b.searchKeys.includes("renamed"))).toBe(true);
  });

  describe("find", () => {
    beforeEach(async () => {
      await add({
        title: "The Deal",
        authors: ["Elle Kennedy"],
        series: [{ name: "Off-Campus", position: 1 }],
        edition: { isbn: ISBN },
      });
      tick();
      await add({
        title: "The Mistake",
        authors: ["Elle Kennedy"],
        series: [{ name: "Off-Campus", position: 2 }],
      });
      tick();
      await add({ title: "Café Amélie", authors: ["Jane Doe"] });
    });

    it("lists the newest first for empty text", async () => {
      expect(titles(await chapter.find("books", " "))).toEqual([
        "Café Amélie",
        "The Mistake",
        "The Deal",
      ]);
    });

    it("finds a book by ISBN-13, ISBN-10 or id", async () => {
      expect(titles(await chapter.find("books", ISBN))).toEqual(["The Deal"]);
      expect(titles(await chapter.find("books", ISBN10))).toEqual(["The Deal"]);
      expect(await chapter.find("books", "9781234567897")).toEqual([]);
      const [book] = (await chapter.find("books", "mistake")) as BookView[];
      expect(titles(await chapter.find("books", book!.id))).toEqual([
        "The Mistake",
      ]);
    });

    it("matches word starts in title, authors and series, every word", async () => {
      const t = async (q: string) => titles(await chapter.find("books", q));
      expect(await t("kenn")).toEqual(["The Deal", "The Mistake"]);
      expect(await t("off campus")).toEqual(["The Deal", "The Mistake"]);
      expect(await t("deal kennedy")).toEqual(["The Deal"]);
      expect(await t("cafe amel")).toEqual(["Café Amélie"]);
      expect(await t("eal")).toEqual([]);
      expect(await t("deal doe")).toEqual([]);
    });

    it("finds authors and series by name", async () => {
      const names = (list: unknown[]) =>
        (list as { name: string }[]).map((r) => r.name);
      expect(names(await chapter.find("authors", "ell"))).toEqual([
        "Elle Kennedy",
      ]);
      expect(names(await chapter.find("authors", ""))).toEqual([
        "Jane Doe",
        "Elle Kennedy",
      ]);
      expect(names(await chapter.find("series", "camp"))).toEqual([
        "Off-Campus",
      ]);
    });

    it("counts each kind", async () => {
      expect(await chapter.count("books")).toBe(3);
      expect(await chapter.count("authors")).toBe(2);
      expect(await chapter.count("series")).toBe(1);
    });
  });

  describe("two authors or series with the same name", () => {
    const ambiguity = async (run: Promise<unknown>) => {
      const e = await run.catch((x: unknown) => x);
      expect(e).toBeInstanceOf(AdminError);
      return e as AdminError;
    };

    it("asks which one when a typed name matches several, then links the pick", async () => {
      const first = await chapter.upsertAuthor(ADMIN, undefined, {
        name: "John Smith",
        disambiguation: "the historian",
      });
      tick();
      const second = await chapter.upsertAuthor(ADMIN, undefined, {
        name: "John Smith",
        birthDate: "1950",
      });
      expect(second.id).not.toBe(first.id);

      const e = await ambiguity(add({ title: "A", authors: ["john smith"] }));
      expect(e.code).toBe("failed-precondition");
      expect(e.message).toBe(
        "There are 2 authors called “John Smith”. Choose which one you mean.",
      );
      expect(e.details).toEqual({
        ambiguous: {
          field: "authors",
          name: "john smith",
          choices: [
            {
              id: first.id,
              name: "John Smith",
              detail: "the historian",
              bookCount: 0,
            },
            {
              id: second.id,
              name: "John Smith",
              detail: "1950–",
              bookCount: 0,
            },
          ],
        },
      });

      const book = await add({
        title: "A",
        authors: [{ name: "John Smith", id: second.id }],
      });
      expect(book.authors).toEqual([{ id: second.id, name: "John Smith" }]);
      // Editing keeps the link without asking again.
      const edited = await chapter.upsertBook(ADMIN, book.id, {
        authors: ["John Smith", "Co Writer"],
      });
      expect(edited.authors[0]).toEqual({ id: second.id, name: "John Smith" });
    });

    it("'new' adds another record of a taken name", async () => {
      const one = await add({ title: "A", authors: ["Jane Doe"] });
      const two = await add({
        title: "B",
        authors: [{ name: "Jane Doe", id: "new" }],
        series: [{ name: "Saga", position: 1 }],
      });
      expect(two.authors[0]!.id).not.toBe(one.authors[0]!.id);
      const three = await add({
        title: "C",
        series: [{ name: "Saga", position: 1, seriesId: "new" }],
      });
      expect(three.series[0]!.seriesId).not.toBe(two.series[0]!.seriesId);
      const e = await ambiguity(
        add({ title: "D", series: [{ name: "Saga", position: 2 }] }),
      );
      expect(e.details).toMatchObject({
        ambiguous: {
          field: "series",
          choices: [{ bookCount: 1 }, { bookCount: 1 }],
        },
      });
    });

    it("refuses a picked id that doesn't exist", async () => {
      await expect(
        add({ title: "A", authors: [{ name: "X", id: MISSING }] }),
      ).rejects.toMatchObject({ code: "not-found" });
    });
  });

  describe("deleting", () => {
    it("a book goes with its ISBNs, so another book can take them", async () => {
      const book = await add({ title: "A", edition: { isbn: ISBN } });
      await chapter.remove("books", book.id);
      expect(store.books.size).toBe(0);
      expect(store.isbns.size).toBe(0);
      await expect(
        add({ title: "B", edition: { isbn: ISBN } }),
      ).resolves.toMatchObject({ title: "B" });
      await expect(chapter.remove("books", book.id)).rejects.toMatchObject({
        code: "not-found",
      });
    });

    it("an author or series only once no book names it", async () => {
      const book = await add({
        title: "A",
        authors: ["Ann"],
        series: [{ name: "Saga", position: 1 }],
      });
      const authorId = book.authors[0]!.id!;
      const seriesId = book.series[0]!.seriesId!;
      await expect(chapter.remove("authors", authorId)).rejects.toMatchObject({
        code: "failed-precondition",
        message: "1 book names this author. Take this author off it first.",
      });
      await chapter.upsertBook(ADMIN, book.id, { authors: [], series: [] });
      await chapter.remove("authors", authorId);
      await chapter.remove("series", seriesId);
      expect(store.authors.size).toBe(0);
      expect(store.series.size).toBe(0);
    });
  });

  describe("several editions and rich text", () => {
    const rich = [
      { type: "heading2" as const, content: [{ text: "Hockey" }] },
      {
        type: "paragraph" as const,
        content: [{ text: "Funny", bold: true as const }],
      },
    ];

    it("adds a book with several editions, each with its own title and description", async () => {
      const book = await add({
        title: "Dune",
        descriptionRich: rich,
        editions: [
          { format: "hardcover", isbn: ISBN, title: "Dune (Deluxe)" },
          {
            format: "audiobook",
            subtitle: "Unabridged",
            description: "Read by a full cast.",
            language: "en",
          },
        ],
      });
      expect(book.description).toBe("Hockey\n\nFunny");
      expect(book.descriptionRich).toEqual(rich);
      expect(book.editions.map((e) => [e.format, e.title, e.subtitle])).toEqual(
        [
          ["hardcover", "Dune (Deluxe)", null],
          ["audiobook", null, "Unabridged"],
        ],
      );
      expect(book.editions[1]!.descriptionRich).toEqual([
        { type: "paragraph", content: [{ text: "Read by a full cast." }] },
      ]);
      expect(book.defaultEditionId).toBe(book.editions[0]!.id);
      expect(titles(await chapter.find("books", "deluxe"))).toEqual(["Dune"]);

      const edited = await chapter.saveEdition(
        ADMIN,
        book.id,
        book.editions[0]!.id,
        {
          title: null,
          descriptionRich: rich,
        },
      );
      expect(edited.editions[0]).toMatchObject({
        title: null,
        description: "Hockey\n\nFunny",
      });
    });

    it("needs a title on an edition in another language than the original", async () => {
      const needed = /needs its own title/;
      await expect(
        add({
          title: "Män som hatar kvinnor",
          language: "sv",
          editions: [{ language: "en" }],
        }),
      ).rejects.toThrow(needed);
      const book = await add({ title: "Männen", language: "sv" });
      const save = (title?: string) =>
        chapter.saveEdition(ADMIN, book.id, undefined, {
          language: "en",
          title,
        });
      await expect(save()).rejects.toThrow(needed);
      expect((await save("The Men")).editions).toHaveLength(1);
    });

    it("keeps an English edition's details when the book becomes Swedish", async () => {
      const book = await add({
        title: "The Girl",
        subtitle: "A novel",
        description: "A missing girl.",
        coverUrl: "https://example.com/en.jpg",
        editions: [{ language: "en" }, { language: "sv", title: "Flickan" }],
      });
      const now = await chapter.upsertBook(ADMIN, book.id, {
        title: "Män som hatar kvinnor",
        subtitle: null,
        description: "En flicka.",
        language: "sv",
      });
      expect(now).toMatchObject({
        title: "Män som hatar kvinnor",
        language: "sv",
      });
      expect(now.editions[0]).toMatchObject({
        title: "The Girl",
        subtitle: "A novel",
        description: "A missing girl.",
        coverUrl: "https://example.com/en.jpg",
      });
      expect(now.editions[1]).toMatchObject({
        title: "Flickan",
        description: null,
      });
    });

    it("takes a new book's pages, language and cover from its first edition", async () => {
      const book = await add({
        title: "Dune",
        editions: [
          {
            format: "paperback",
            pageCount: 412,
            language: "en",
            coverUrl: "https://example.com/dune.jpg",
          },
          { format: "ebook", pageCount: 600, language: "fr", title: "Dune" },
        ],
      });
      expect(book).toMatchObject({
        pageCount: 412,
        language: "en",
        coverUrl: "https://example.com/dune.jpg",
      });
      const own = await add({
        title: "Emma",
        pageCount: 300,
        editions: [{ format: "paperback", pageCount: 412 }],
      });
      expect(own.pageCount).toBe(300);
    });

    it("leaves a new edition's cover empty, so a new book cover reaches it", async () => {
      const book = await add({
        title: "Dune",
        coverUrl: "https://example.com/old.jpg",
        editions: [
          { format: "paperback" },
          { format: "ebook", coverUrl: "https://example.com/ebook.jpg" },
        ],
      });
      expect(book.editions.map((e) => e.coverUrl)).toEqual([
        null,
        "https://example.com/ebook.jpg",
      ]);
      const changed = await chapter.upsertBook(ADMIN, book.id, {
        coverUrl: "https://example.com/new.jpg",
      });
      expect(changed.coverUrl).toBe("https://example.com/new.jpg");
      expect(changed.editions[0]!.coverUrl).toBeNull();
    });

    it("refuses the same ISBN on two new editions", async () => {
      await expect(
        add({ title: "A", editions: [{ isbn: ISBN }, { isbn: ISBN10 }] }),
      ).rejects.toMatchObject({ code: "already-exists" });
    });

    it("keeps an author's bio and a series' description as rich text", async () => {
      const author = await chapter.upsertAuthor(ADMIN, undefined, {
        name: "Ann",
        bioRich: rich,
      });
      expect(author).toMatchObject({ bio: "Hockey\n\nFunny", bioRich: rich });
      const cleared = await chapter.upsertAuthor(ADMIN, author.id, {
        bioRich: null,
      });
      expect(cleared).toMatchObject({ bio: null, bioRich: null });
      const series = await chapter.upsertSeries(ADMIN, undefined, {
        name: "Saga",
        description: "Long.",
      });
      expect(series.descriptionRich).toEqual([
        { type: "paragraph", content: [{ text: "Long." }] },
      ]);
    });
  });

  describe("narrators, illustrators and translators", () => {
    it("are kept on each edition, once each, and found by search", async () => {
      const book = await add({
        title: "Dune",
        edition: {
          format: "audiobook",
          contributors: [
            { name: " Scott Brick ", role: "narrator" },
            { name: "scott brick", role: "narrator" },
            { name: "Scott Brick", role: "illustrator" },
          ],
        },
      });
      expect(book.editions[0]!.contributors).toEqual([
        { name: "Scott Brick", role: "narrator" },
        { name: "Scott Brick", role: "illustrator" },
      ]);
      expect(titles(await chapter.find("books", "brick"))).toEqual(["Dune"]);

      const cleared = await chapter.saveEdition(
        ADMIN,
        book.id,
        book.editions[0]!.id,
        { contributors: [] },
      );
      expect(cleared.editions[0]!.contributors).toEqual([]);
      expect(await chapter.find("books", "brick")).toEqual([]);

      const paper = await chapter.saveEdition(ADMIN, book.id, undefined, {});
      expect(paper.editions[1]!.contributors).toEqual([]);
    });
  });

  describe("Google Drive files", () => {
    const A = "1AbCdEfGhIjKlMnOpQrStUvWxYz012345";
    const B = "1ZyXwVuTsRqPoNmLkJiHgFeDcBa543210";

    it("are kept on an audio edition, in order, once each", async () => {
      const book = await add({
        title: "Dune",
        edition: { format: "audiobook", driveFileIds: [` ${A} `, B, A, ""] },
      });
      expect(book.editions[0]!.driveFileIds).toEqual([A, B]);

      const cleared = await chapter.saveEdition(
        ADMIN,
        book.id,
        book.editions[0]!.id,
        { driveFileIds: [] },
      );
      expect(cleared.editions[0]).not.toHaveProperty("driveFileIds");
    });

    it("are dropped when the edition isn't audio", async () => {
      const book = await add({
        title: "Dune",
        edition: { format: "audible", driveFileIds: [A] },
      });
      const paper = await chapter.saveEdition(
        ADMIN,
        book.id,
        book.editions[0]!.id,
        { format: "paperback" },
      );
      expect(paper.editions[0]).not.toHaveProperty("driveFileIds");
      const ebook = await chapter.saveEdition(ADMIN, book.id, undefined, {
        format: "ebook",
        driveFileIds: [B],
      });
      expect(ebook.editions[1]).not.toHaveProperty("driveFileIds");
    });

    it("refuses what isn't a Drive file id", async () => {
      await expect(
        add({
          title: "Dune",
          edition: {
            format: "audiobook",
            driveFileIds: ["https://drive.google.com/file/d/x/view"],
          },
        }),
      ).rejects.toThrow("Not an audio file link.");
    });

    it("refuses a file another book already has, naming it", async () => {
      const sky = await add({
        title: "House of Sky and Breath",
        edition: { format: "audible", driveFileIds: [A] },
      });
      expect(sky.driveFileIds).toEqual([A]);
      const flame = await add({
        title: "House of Flame and Shadow",
        edition: { format: "audible" },
      });
      await expect(
        chapter.saveEdition(ADMIN, flame.id, flame.editions[0]!.id, {
          driveFileIds: [B, A],
        }),
      ).rejects.toThrow(
        `“House of Sky and Breath” already has the audio file ${A}.`,
      );
      await expect(
        add({
          title: "House of Earth and Blood",
          edition: { format: "audiobook", driveFileIds: [A] },
        }),
      ).rejects.toThrow("already has the audio file");

      // Once the first book lets the file go, the other can have it.
      await chapter.saveEdition(ADMIN, sky.id, sky.editions[0]!.id, {
        driveFileIds: [],
      });
      const saved = await chapter.saveEdition(
        ADMIN,
        flame.id,
        flame.editions[0]!.id,
        { driveFileIds: [A] },
      );
      expect(saved.driveFileIds).toEqual([A]);
      // Saving a book again keeps its own files.
      await chapter.saveEdition(ADMIN, flame.id, flame.editions[0]!.id, {
        driveFileIds: [A, B],
      });
    });

    it("refuses one file on two editions of a book", async () => {
      const book = await add({
        title: "Dune",
        edition: { format: "audible", driveFileIds: [A] },
      });
      await expect(
        chapter.saveEdition(ADMIN, book.id, undefined, {
          format: "audiobook",
          driveFileIds: [A],
        }),
      ).rejects.toThrow("Another edition of this book already has");
    });
  });
});

describe("names and search keys", () => {
  it("splits accents and punctuation away", () => {
    expect(words("Café, Amélie's — Vol.2")).toEqual([
      "cafe",
      "amelie",
      "s",
      "vol",
      "2",
    ]);
    expect(nameKeyOf("  J.K.  Rowling ")).toBe("j k rowling");
  });

  it("holds word prefixes from 2 letters and one-letter words whole", () => {
    const keys = searchKeysOf(["A Dune", "Frank Herbert"]);
    expect(keys).toEqual(
      expect.arrayContaining(["a", "du", "dun", "dune", "fr", "herbert"]),
    );
    expect(keys).not.toContain("d");
  });
});

describe("chapter callable inputs", () => {
  it("accepts a book with series, tropes and a first edition", () => {
    expect(
      parseInput(chapterSchemas.UpsertBookInput, {
        fields: {
          title: "The Deal",
          tropes: ["Fake dating"],
          series: [{ name: "Off-Campus", position: 1, isPrimary: true }],
          edition: { isbn: ISBN, format: "audiobook", audioDurationSec: 3600 },
        },
      }),
    ).toMatchObject({ fields: { title: "The Deal" } });
    expect(() =>
      parseInput(chapterSchemas.UpsertBookInput, {
        workId: "not-a-uuid",
        fields: {},
      }),
    ).toThrow();
  });

  it("refuses an http photo link and an unknown kind", () => {
    expect(() =>
      parseInput(chapterSchemas.UpsertAuthorInput, {
        fields: { name: "A", photoUrl: "http://example.com/a.jpg" },
      }),
    ).toThrow();
    expect(() =>
      parseInput(chapterSchemas.FindInput, { kind: "users" }),
    ).toThrow();
  });

  it("takes authors as names or name + id, contributors with a role", () => {
    expect(
      parseInput(chapterSchemas.UpsertBookInput, {
        fields: {
          authors: ["A", { name: "B", id: "new" }, { name: "C", id: MISSING }],
          series: [{ name: "S", position: 1, seriesId: "new" }],
          edition: { contributors: [{ name: "N", role: "narrator" }] },
        },
      }),
    ).toBeTruthy();
    expect(() =>
      parseInput(chapterSchemas.UpsertBookInput, {
        fields: { authors: [{ name: "B", id: "someone" }] },
      }),
    ).toThrow();
    expect(() =>
      parseInput(chapterSchemas.SaveEditionInput, {
        workId: MISSING,
        fields: { contributors: [{ name: "N", role: "editor" }] },
      }),
    ).toThrow();
    expect(
      parseInput(chapterSchemas.DeleteInput, { kind: "series", id: MISSING }),
    ).toEqual({ kind: "series", id: MISSING });
  });

  it("checks rich text and takes several editions", () => {
    expect(
      parseInput(chapterSchemas.UpsertBookInput, {
        fields: {
          descriptionRich: [{ type: "paragraph", content: [{ text: "x" }] }],
          editions: [{ title: "Deluxe" }, { format: "ebook" }],
        },
      }),
    ).toBeTruthy();
    expect(() =>
      parseInput(chapterSchemas.UpsertBookInput, {
        fields: {
          descriptionRich: [
            {
              type: "paragraph",
              content: [{ text: "x", link: "javascript:x" }],
            },
          ],
        },
      }),
    ).toThrow();
  });

  it("defaults find to books and empty text", () => {
    expect(parseInput(chapterSchemas.FindInput, {})).toEqual({
      kind: "books",
      text: "",
    });
  });
});
