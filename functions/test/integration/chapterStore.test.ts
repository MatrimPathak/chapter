/**
 * Chapter's own catalogue (FirestoreChapterStore through its service) against
 * the Firestore emulator:
 *   npm run test:emulator
 */
import { deleteApp, initializeApp, type App } from "firebase-admin/app";
import { getFirestore, type Firestore } from "firebase-admin/firestore";
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest";

import { FirestoreChapterStore } from "../../src/chapterCatalog/firestoreStore";
import {
  ChapterCatalogService,
  type BookView,
} from "../../src/chapterCatalog/service";
import { ChapterIsbnTaken } from "../../src/chapterCatalog/store";

const ISBN = "9780306406157";
const ISBN_B = "9781861972712";

let app: App;
let db: Firestore;
let store: FirestoreChapterStore;
let chapter: ChapterCatalogService;

beforeAll(() => {
  if (!process.env.FIRESTORE_EMULATOR_HOST)
    throw new Error("Run under the Firestore emulator");
  app = initializeApp({ projectId: "demo-chapter" }, "chapter-integration");
  db = getFirestore(app);
  store = new FirestoreChapterStore(db);
  chapter = new ChapterCatalogService(store);
});

beforeEach(async () => {
  await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-chapter/databases/(default)/documents`,
    { method: "DELETE" },
  );
});

afterAll(async () => {
  await deleteApp(app);
});

const add = (input: Parameters<ChapterCatalogService["upsertBook"]>[2]) =>
  chapter.upsertBook("admin", undefined, input);

describe("Chapter's own catalogue in Firestore", () => {
  it("keeps rich text with lists, and several editions", async () => {
    const rich = [
      { type: "heading2" as const, content: [{ text: "Hockey" }] },
      {
        type: "paragraph" as const,
        align: "center" as const,
        content: [
          { text: "Funny", bold: true as const },
          { br: true as const },
          { text: "site", link: "https://example.com" },
        ],
      },
      {
        type: "bulletList" as const,
        items: [{ content: [{ text: "One" }] }, { content: [{ text: "Two" }] }],
      },
      {
        type: "orderedList" as const,
        items: [{ content: [{ text: "First" }] }],
      },
      { type: "rule" as const },
    ];
    const book = await add({
      title: "The Deal",
      descriptionRich: rich,
      tropes: ["Fake dating"],
      moods: ["Funny"],
      editions: [
        { isbn: ISBN, format: "paperback", pageCount: 400 },
        {
          format: "audiobook",
          title: "The Deal (Audio)",
          descriptionRich: rich,
        },
      ],
    });
    const again = await chapter.getBook(book.id);
    expect(again).toMatchObject({
      descriptionRich: rich,
      tropes: ["Fake dating"],
      moods: ["Funny"],
      pageCount: 400,
    });
    expect((again as BookView).editions.map((e) => e.title)).toEqual([
      null,
      "The Deal (Audio)",
    ]);
    expect((again as BookView).editions[1]!.descriptionRich).toEqual(rich);

    const author = await chapter.upsertAuthor("admin", undefined, {
      name: "Ann",
      bioRich: rich,
    });
    expect(author.bioRich).toEqual(rich);
  });

  it("saves to its own collections, leaving the provider catalog alone", async () => {
    // Hardcover's copy of the same ISBN, cached in the provider catalog.
    await db.doc(`catalog_isbn/${ISBN}`).set({
      workId: "hardcover-work",
      editionId: "hardcover-edition",
    });

    const book = await add({
      title: "The Deal",
      authors: ["Elle Kennedy"],
      series: [{ name: "Off-Campus", position: 1 }],
      edition: { isbn: ISBN },
    });

    const saved = (await db.doc(`chapter_works/${book.id}`).get()).data()!;
    expect(saved).toMatchObject({ title: "The Deal", addedByAdmin: true });
    expect(saved.searchKeys).toContain("kenn");
    expect(saved.authorIds).toEqual([book.authors[0]!.id]);
    expect(
      (await db.doc(`chapter_authors/${book.authors[0]!.id}`).get()).data(),
    ).toMatchObject({ name: "Elle Kennedy", nameKey: "elle kennedy" });
    expect(
      (await db.doc(`chapter_series/${book.series[0]!.seriesId}`).get()).data(),
    ).toMatchObject({ name: "Off-Campus" });
    expect((await db.doc(`chapter_isbn/${ISBN}`).get()).data()).toEqual({
      workId: book.id,
      editionId: book.editions[0]!.id,
    });
    expect((await db.doc(`catalog_isbn/${ISBN}`).get()).data()).toEqual({
      workId: "hardcover-work",
      editionId: "hardcover-edition",
    });
    expect((await db.collection("catalog_works").get()).size).toBe(0);
    expect((await db.collection("catalog_authors").get()).size).toBe(0);
  });

  it("refuses, in the transaction, an ISBN another of its books has", async () => {
    const first = await add({ title: "First", edition: { isbn: ISBN } });
    const second = await add({ title: "Second" });
    const raced = structuredClone(await store.get("books", second.id))!;
    raced.editions.push({ ...first.editions[0]!, id: "e2", workId: second.id });

    await expect(store.saveBook(raced)).rejects.toBeInstanceOf(
      ChapterIsbnTaken,
    );
    expect((await store.get("books", second.id))!.editions).toHaveLength(0);
    expect((await store.findByIsbn(ISBN))!.workId).toBe(first.id);
  });

  it("frees an ISBN when its edition changes or goes", async () => {
    const book = await add({ title: "X", edition: { isbn: ISBN } });
    const two = await chapter.saveEdition("admin", book.id, undefined, {
      isbn: ISBN_B,
    });
    expect((await db.doc(`chapter_isbn/${ISBN_B}`).get()).exists).toBe(true);

    await chapter.saveEdition("admin", book.id, two.editions[1]!.id, {
      isbn: null,
    });
    expect((await db.doc(`chapter_isbn/${ISBN_B}`).get()).exists).toBe(false);

    await chapter.removeEdition("admin", book.id, book.editions[0]!.id);
    expect((await db.doc(`chapter_isbn/${ISBN}`).get()).exists).toBe(false);
    // Free again: another book can take it.
    await add({ title: "Y", edition: { isbn: ISBN } });
  });

  it("links by name, lists linked books, finds, lists newest and counts", async () => {
    let t = Date.parse("2026-12-05T10:00:00Z");
    const timed = new ChapterCatalogService(store, () => new Date((t += 1000)));
    const deal = await timed.upsertBook("admin", undefined, {
      title: "The Deal",
      authors: ["Elle Kennedy"],
      series: [{ name: "Off-Campus", position: 1 }],
      edition: { isbn: ISBN },
    });
    await timed.upsertBook("admin", undefined, {
      title: "The Mistake",
      authors: ["elle kennedy"],
      series: [{ name: "Off-Campus", position: 2 }],
    });

    const author = await timed.getAuthor(deal.authors[0]!.id!);
    expect(author.books.map((b) => b.title).sort()).toEqual([
      "The Deal",
      "The Mistake",
    ]);
    const series = await timed.getSeries(deal.series[0]!.seriesId!);
    expect(series.entries.map((e) => e.book.title)).toEqual([
      "The Deal",
      "The Mistake",
    ]);

    const titles = (l: unknown[]) => (l as BookView[]).map((b) => b.title);
    expect(titles(await timed.find("books", "mist"))).toEqual(["The Mistake"]);
    expect(titles(await timed.find("books", ISBN))).toEqual(["The Deal"]);
    expect(titles(await timed.find("books", ""))).toEqual([
      "The Mistake",
      "The Deal",
    ]);
    expect(await timed.count("books")).toBe(2);
    expect(await timed.count("authors")).toBe(1);
    expect(await timed.count("series")).toBe(1);
  });
  it("deletes a book with its ISBNs, and an author no book names", async () => {
    const book = await add({
      title: "Gone",
      authors: ["Ann"],
      edition: { isbn: ISBN },
    });
    await chapter.saveEdition("admin", book.id, undefined, { isbn: ISBN_B });
    // Hardcover's index is never touched.
    await db.doc(`catalog_isbn/${ISBN}`).set({ workId: "hc", editionId: "e" });

    await expect(
      chapter.remove("authors", book.authors[0]!.id!),
    ).rejects.toMatchObject({ code: "failed-precondition" });
    await chapter.remove("books", book.id);

    expect((await db.doc(`chapter_works/${book.id}`).get()).exists).toBe(false);
    expect((await db.doc(`chapter_isbn/${ISBN}`).get()).exists).toBe(false);
    expect((await db.doc(`chapter_isbn/${ISBN_B}`).get()).exists).toBe(false);
    expect((await db.doc(`catalog_isbn/${ISBN}`).get()).exists).toBe(true);
    await chapter.remove("authors", book.authors[0]!.id!);
    expect(await chapter.count("authors")).toBe(0);
  });
  it("finds the books that collect a series' books", async () => {
    const shadow = await add({
      title: "Shadow Me",
      series: [{ name: "Shatter Me", position: 4.5 }],
    });
    const reveal = await add({
      title: "Reveal Me",
      series: [{ name: "Shatter Me", position: 5.5 }],
    });
    const find = await add({
      title: "Find Me",
      contains: [shadow.id, reveal.id],
    });
    expect(
      (await store.booksContaining([reveal.id, "missing"], 10)).map(
        (b) => b.id,
      ),
    ).toEqual([find.id]);
    const page = await chapter.getSeries(shadow.series[0]!.seriesId!);
    expect(page.entries.map((e) => e.collectedIn)).toEqual([
      [find.id],
      [find.id],
    ]);
  });
});
