import { HttpsError } from "firebase-functions/v2/https";
import { beforeEach, describe, expect, it } from "vitest";

import type { CatalogWork } from "../catalog/types";
import { adminSchemas, requireAdmin } from "./callables";
import { parseInput } from "../catalog/callables";
import { MemoryAdminStore } from "./memoryStore";
import { AdminError, AdminService, REPORTS_PER_MINUTE } from "./service";

const KEEP = "0193a000-0000-7000-8000-000000000001";
const DUP = "0193a000-0000-7000-8000-000000000002";

function work(id: string, over: Partial<CatalogWork> = {}): CatalogWork {
  return {
    id,
    title: "The Deal",
    subtitle: null,
    authors: [{ id: null, name: "Elle Kennedy" }],
    description: null,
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
    refreshedAt: "2026-12-01T00:00:00.000Z",
    ...over,
  };
}

function edition(id: string, workId: string, isbn13: string) {
  return {
    id,
    workId,
    format: "paperback" as const,
    isbn10: null,
    isbn13,
    publisher: null,
    publishedDate: null,
    pageCount: null,
    audioDurationSec: null,
    language: null,
    coverUrl: null,
    providerIds: {},
  };
}

describe("AdminService", () => {
  let store: MemoryAdminStore;
  let clock: Date;
  let admin: AdminService;
  beforeEach(() => {
    store = new MemoryAdminStore();
    clock = new Date("2026-12-04T10:00:00Z");
    admin = new AdminService(store, () => clock);
  });

  describe("createWork", () => {
    it("adds Chapter's own book, findable by its ISBN", async () => {
      const w = await admin.createWork("boss", {
        title: "  Ikigai ",
        authors: ["Héctor García", " "],
        series: { name: "Wisdom", position: 2 },
        pageCount: 208,
        isbn: "978-0-14-313072-7",
        publisher: "Penguin",
      });
      expect(w.title).toBe("Ikigai");
      expect(w.authors).toEqual([{ id: null, name: "Héctor García" }]);
      expect(w.series[0]).toMatchObject({ name: "Wisdom", position: 2 });
      expect(w.addedByAdmin).toBe(true);
      expect(w.providerIds).toEqual({});
      expect(w.provenance.title?.provider).toBe("chapter");
      expect(w.editions[0]).toMatchObject({
        isbn13: "9780143130727",
        isbn10: "0143130722",
        publisher: "Penguin",
      });
      expect(w.defaultEditionId).toBe(w.editions[0]!.id);
      expect(await store.findByIsbn(["9780143130727"])).toEqual({
        workId: w.id,
        editionId: w.editions[0]!.id,
      });
      // The override is stored, so later saves keep the fields.
      expect(store.overrides.get(w.id)?.title).toBe("Ikigai");
    });

    it("needs a title and refuses an ISBN another book has", async () => {
      await expect(admin.createWork("boss", { title: " " })).rejects.toThrow(
        AdminError,
      );
      store.isbnIndex.set("9780143130727", { workId: "other", editionId: "e" });
      await expect(
        admin.createWork("boss", { title: "X", isbn: "9780143130727" }),
      ).rejects.toMatchObject({ code: "already-exists" });
      await expect(
        admin.createWork("boss", { title: "X", isbn: "123" }),
      ).rejects.toMatchObject({ code: "invalid-argument" });
    });
  });

  describe("updateWork", () => {
    it("layers corrections, field by field", async () => {
      await store.saveWork(work(KEEP, { pageCount: 300, description: "d" }), {
        authors: [],
        series: [],
      });
      await admin.updateWork("boss", KEEP, { pageCount: 320 });
      clock = new Date("2026-12-05T10:00:00Z");
      const w = await admin.updateWork("boss2", KEEP, {
        title: "The Deal (Off-Campus #1)",
        description: null,
      });
      expect(w.pageCount).toBe(320);
      expect(w.title).toBe("The Deal (Off-Campus #1)");
      expect(w.description).toBeNull();
      expect(store.overrides.get(KEEP)).toMatchObject({
        pageCount: 320,
        title: "The Deal (Off-Campus #1)",
        updatedBy: "boss2",
      });
      expect((await store.getWork(KEEP))?.pageCount).toBe(320);
    });

    it("adds an edition for a new ISBN, once", async () => {
      await store.saveWork(work(KEEP), { authors: [], series: [] });
      const first = await admin.updateWork("boss", KEEP, {
        isbn: "9780349440842",
      });
      const again = await admin.updateWork("boss", KEEP, {
        isbn: "9780349440842",
      });
      expect(first.editions).toHaveLength(1);
      expect(again.editions).toHaveLength(1);
    });

    it("refuses unknown and merged books", async () => {
      await expect(admin.updateWork("boss", KEEP, {})).rejects.toMatchObject({
        code: "not-found",
      });
      await store.saveWork(work(DUP, { mergedInto: KEEP }), {
        authors: [],
        series: [],
      });
      await expect(admin.updateWork("boss", DUP, {})).rejects.toMatchObject({
        code: "failed-precondition",
      });
    });
  });

  describe("mergeWorks", () => {
    it("moves editions, ISBNs and provider ids to the kept book", async () => {
      await store.saveWork(
        work(KEEP, {
          editions: [edition("e1", KEEP, "9780000000001")],
          providerIds: { hardcover: "1" },
        }),
        { authors: [], series: [] },
      );
      await store.saveWork(
        work(DUP, {
          description: "Only the duplicate has this",
          genres: ["Romance"],
          editions: [
            edition("e2", DUP, "9780000000001"),
            edition("e3", DUP, "9780000000002"),
          ],
          providerIds: { hardcover: "2", openLibrary: "OL1W" },
        }),
        { authors: [], series: [] },
      );
      const merged = await admin.mergeWorks(KEEP, DUP);
      expect(merged.editions.map((e) => e.id)).toEqual(["e1", "e3"]);
      expect(merged.editions[1]?.workId).toBe(KEEP);
      expect(merged.providerIds).toEqual({
        hardcover: "1",
        openLibrary: "OL1W",
      });
      expect(merged.description).toBe("Only the duplicate has this");
      expect(merged.genres).toEqual(["Romance"]);
      expect(await store.findByIsbn(["9780000000002"])).toEqual({
        workId: KEEP,
        editionId: "e3",
      });
      const ids = await store.findIdsByRefKeys([
        "hardcover:2",
        "openLibrary:OL1W",
      ]);
      expect([...ids.values()]).toEqual([KEEP, KEEP]);
      // Readers who added the duplicate can still open it.
      expect((await store.getWork(DUP))?.mergedInto).toBe(KEEP);
    });

    it("carries the duplicate's corrections that filled gaps", async () => {
      await store.saveWork(work(KEEP, { pageCount: 300 }), {
        authors: [],
        series: [],
      });
      await store.saveWork(
        work(DUP, { description: "Fixed blurb", pageCount: 999 }),
        { authors: [], series: [] },
      );
      await store.putOverride(DUP, {
        description: "Fixed blurb",
        pageCount: 999,
        updatedAt: "2026-12-01T00:00:00.000Z",
        updatedBy: "boss",
      });
      await store.putOverride(KEEP, {
        language: "en",
        updatedAt: "2026-12-02T00:00:00.000Z",
        updatedBy: "boss",
      });
      await admin.mergeWorks(KEEP, DUP);
      const kept = await store.getOverride(KEEP);
      // The blurb filled a gap; the kept book's own page count stays.
      expect(kept?.description).toBe("Fixed blurb");
      expect(kept?.pageCount).toBeUndefined();
      expect(kept?.language).toBe("en");
    });

    it("refuses the same book twice, unknown or already merged books", async () => {
      await expect(admin.mergeWorks(KEEP, KEEP)).rejects.toMatchObject({
        code: "invalid-argument",
      });
      await expect(admin.mergeWorks(KEEP, DUP)).rejects.toMatchObject({
        code: "not-found",
      });
      await store.saveWork(work(KEEP), { authors: [], series: [] });
      await store.saveWork(work(DUP, { mergedInto: "x" }), {
        authors: [],
        series: [],
      });
      await expect(admin.mergeWorks(KEEP, DUP)).rejects.toMatchObject({
        code: "failed-precondition",
      });
    });
  });

  describe("reports", () => {
    beforeEach(async () => {
      await store.saveWork(work(KEEP), { authors: [], series: [] });
    });

    it("files, lists and resolves a reader's report", async () => {
      const { id } = await admin.report("alice", {
        workId: KEEP,
        kind: "wrongSeries",
        message: "  It's book 2, not 1 ",
      });
      const open = await admin.listReports("open");
      expect(open).toEqual([
        expect.objectContaining({
          id,
          workTitle: "The Deal",
          kind: "wrongSeries",
          message: "It's book 2, not 1",
          uid: "alice",
          status: "open",
        }),
      ]);
      await admin.resolveReport("boss", id, "resolved");
      expect(await admin.listReports("open")).toEqual([]);
      expect((await admin.listReports("resolved"))[0]).toMatchObject({
        resolvedBy: "boss",
        resolvedAt: clock.toISOString(),
      });
      await expect(
        admin.resolveReport("boss", "nope", "dismissed"),
      ).rejects.toMatchObject({ code: "not-found" });
    });

    it("limits how often a reader can report", async () => {
      for (let i = 0; i < REPORTS_PER_MINUTE; i++)
        await admin.report("alice", {
          workId: KEEP,
          kind: "other",
          message: "",
        });
      await expect(
        admin.report("alice", { workId: KEEP, kind: "other", message: "" }),
      ).rejects.toMatchObject({ code: "resource-exhausted" });
      // Someone else isn't affected.
      await admin.report("bob", { workId: KEEP, kind: "other", message: "" });
    });

    it("refuses a report about an unknown book", async () => {
      await expect(
        admin.report("alice", { workId: DUP, kind: "other", message: "" }),
      ).rejects.toMatchObject({ code: "not-found" });
    });
  });

  it("stats count live books, Chapter's own and open reports", async () => {
    store.users = 3;
    await store.saveWork(work(KEEP, { addedByAdmin: true }), {
      authors: [],
      series: [],
    });
    await store.saveWork(work(DUP, { mergedInto: KEEP }), {
      authors: [],
      series: [],
    });
    await admin.report("alice", { workId: KEEP, kind: "other", message: "" });
    expect(await admin.stats()).toMatchObject({
      users: 3,
      catalogWorks: 1,
      addedByAdmin: 1,
      openReports: 1,
    });
  });
});

describe("admin callables", () => {
  it("requireAdmin needs a signed-in caller with the admin claim", () => {
    const code = (ctx: Parameters<typeof requireAdmin>[0]) => {
      try {
        requireAdmin(ctx);
        return "ok";
      } catch (e) {
        return (e as HttpsError).code;
      }
    };
    expect(code({ auth: null })).toBe("unauthenticated");
    expect(code({ auth: { uid: "alice", token: {} } })).toBe(
      "permission-denied",
    );
    expect(code({ auth: { uid: "alice", token: { admin: "true" } } })).toBe(
      "permission-denied",
    );
    expect(code({ auth: { uid: "boss", token: { admin: true } } })).toBe("ok");
  });

  it("validates admin input", () => {
    const bad = (schema: Parameters<typeof parseInput>[0], data: unknown) => {
      try {
        parseInput(schema, data);
        return false;
      } catch {
        return true;
      }
    };
    expect(
      bad(adminSchemas.UpsertInput, {
        fields: { coverUrl: "http://insecure/cover.jpg" },
      }),
    ).toBe(true);
    expect(
      bad(adminSchemas.UpsertInput, { fields: { firstPublishedDate: "May" } }),
    ).toBe(true);
    expect(bad(adminSchemas.UpsertInput, { workId: "x", fields: {} })).toBe(
      true,
    );
    expect(
      bad(adminSchemas.UpsertInput, {
        fields: { title: "Ok", series: { name: "S", position: 1.5 } },
      }),
    ).toBe(false);
    expect(
      bad(adminSchemas.MergeInput, { keepId: KEEP, duplicateId: DUP }),
    ).toBe(false);
    expect(
      bad(adminSchemas.ReportInput, {
        workId: KEEP,
        kind: "spam",
        message: "",
      }),
    ).toBe(true);
    expect(
      bad(adminSchemas.ReportInput, {
        workId: KEEP,
        kind: "other",
        message: "x".repeat(1001),
      }),
    ).toBe(true);
  });
});
