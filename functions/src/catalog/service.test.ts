import { beforeEach, describe, expect, it } from "vitest";

import { fixtureFetch } from "../../test/helpers/fixtures";
import { MetadataOrchestrator } from "./orchestrator";
import { GoogleBooksProvider } from "./providers/googleBooks";
import { HardcoverProvider } from "./providers/hardcover";
import { OpenLibraryProvider } from "./providers/openLibrary";
import { TokenBucket } from "./rateLimiter";
import {
  CatalogError,
  CatalogService,
  RATE_LIMITS,
  rankedForQuery,
} from "./service";
import { MemoryCatalogStore } from "./store";
import type { BookMetadataProvider } from "./providers/BookMetadataProvider";
import type { ProviderResult } from "./types";

const OL_ROUTES = [
  [/author_key%3AOL6761347A/, "openlibrary_author_search.json"],
  [/search\.json/, "openlibrary_search.json"],
  [/\/isbn\/9780349440842\.json/, "openlibrary_isbn.json"],
  [/\/works\/OL42430111W\/editions\.json/, "openlibrary_editions.json"],
  [/\/works\/OL42430111W\.json/, "openlibrary_work.json"],
  [/\/authors\/OL6761347A\.json/, "openlibrary_author.json"],
  [/trending\/weekly\.json/, "openlibrary_trending.json"],
] as const;

function build({ hardcover = false, google = false } = {}) {
  let clock = new Date("2026-11-04T10:00:00Z");
  const fetch = fixtureFetch([
    ...OL_ROUTES.map(([re, f]) => [re, f] as [RegExp, string]),
    [/googleapis.*isbn:9780349440842/, "googlebooks_isbn.json"],
    [/api\.hardcover\.app/, "hardcover_isbn.json"],
  ]);
  const store = new MemoryCatalogStore();
  let hardcoverOn = hardcover;
  const orchestrator = new MetadataOrchestrator([
    new HardcoverProvider(
      fetch,
      () => (hardcoverOn ? "tok" : ""),
      TokenBucket.perMinute(60),
    ),
    new OpenLibraryProvider(fetch),
    new GoogleBooksProvider(fetch, () => (google ? "key" : "")),
  ]);
  const service = new CatalogService(orchestrator, store, () => clock);
  return {
    service,
    store,
    fetch,
    enableHardcover: () => (hardcoverOn = true),
    advance: (ms: number) => (clock = new Date(clock.getTime() + ms)),
  };
}

describe("CatalogService", () => {
  let env: ReturnType<typeof build>;
  beforeEach(() => {
    env = build();
  });

  it("searches with Hardcover disabled and caches the response", async () => {
    const first = await env.service.search(
      "u1",
      { text: "the deal elle kennedy", field: "all" },
      { page: 1, pageSize: 20 },
    );
    expect(first.provider).toBe("openLibrary");
    expect(first.results[0]?.title).toBe("The Deal");
    const calls = env.fetch.calls.length;
    await env.service.search(
      "u2",
      { text: "The Deal  Elle Kennedy", field: "all" },
      { page: 1, pageSize: 20 },
    );
    expect(env.fetch.calls.length).toBe(calls); // normalized query hit the cache
  });

  it("treats an ISBN typed into search as an exact lookup", async () => {
    const res = await env.service.search(
      "u1",
      { text: "0-349-44084-0", field: "all" },
      { page: 1, pageSize: 20 },
    );
    expect(res.results).toHaveLength(1);
    expect(res.results[0]?.id).toBeTruthy();
  });

  it("looks up an ISBN, persists the work and reuses it on the next lookup", async () => {
    const a = await env.service.lookupIsbn("u1", "9780349440842");
    expect(a.work.title).toBe("The Deal");
    expect(a.editionId).toBeTruthy();
    expect(a.work.pageCount).toBe(374); // ISBN-matched edition
    expect(env.store.isbnIndex.get("9780349440842")?.workId).toBe(a.work.id);
    const calls = env.fetch.calls.length;
    const b = await env.service.lookupIsbn("u1", "0349440840");
    expect(b.work.id).toBe(a.work.id);
    expect(env.fetch.calls.length).toBe(calls); // fresh catalog hit, no provider calls
  });

  it("merges Hardcover series data with Open Library fields when Hardcover is enabled", async () => {
    env = build({ hardcover: true, google: true });
    const { work } = await env.service.lookupIsbn("u1", "9780349440842");
    expect(work.series[0]).toMatchObject({
      name: "Off-Campus",
      position: 1,
      isPrimary: true,
    });
    expect(work.series[0]?.seriesId).toBeTruthy();
    expect(work.provenance.series?.provider).toBe("hardcover");
    expect(Object.keys(work.providerIds).sort()).toEqual([
      "googleBooks",
      "hardcover",
      "openLibrary",
    ]);
    // Author and series stubs were created for later detail screens.
    expect(env.store.series.get(work.series[0]!.seriesId!)?.name).toBe(
      "Off-Campus",
    );
  });

  it("keeps an admin's corrections through a provider refresh", async () => {
    const { work } = await env.service.lookupIsbn("u1", "9780349440842");
    env.store.overrides.set(work.id, {
      title: "The Deal (corrected)",
      series: { name: "Off-Campus", position: 1 },
      updatedAt: "2026-11-05T00:00:00.000Z",
      updatedBy: "admin",
    });
    env.advance(31 * 24 * 60 * 60 * 1000);
    const calls = env.fetch.calls.length;
    const refreshed = await env.service.getWork("u1", { workId: work.id });
    expect(env.fetch.calls.length).toBeGreaterThan(calls); // really refreshed
    expect(refreshed.work.title).toBe("The Deal (corrected)");
    expect(refreshed.work.series[0]).toMatchObject({
      name: "Off-Campus",
      position: 1,
    });
    expect(refreshed.work.provenance.title?.provider).toBe("chapter");
    expect((await env.store.getWork(work.id))?.title).toBe(
      "The Deal (corrected)",
    );
  });

  it("serves a merged duplicate as it is, without refreshing it", async () => {
    const { work } = await env.service.lookupIsbn("u1", "9780349440842");
    env.store.works.get(work.id)!.mergedInto = "kept";
    env.advance(31 * 24 * 60 * 60 * 1000);
    const calls = env.fetch.calls.length;
    const served = await env.service.getWork("u1", { workId: work.id });
    expect(env.fetch.calls).toHaveLength(calls);
    expect(served.work.mergedInto).toBe("kept");
  });

  it("resolves the same work from a search ref and an ISBN (hard identifiers only)", async () => {
    const fromIsbn = await env.service.lookupIsbn("u1", "9780349440842");
    const fromRef = await env.service.getWork("u1", {
      ref: { provider: "openLibrary", externalId: "OL42430111W" },
    });
    expect(fromRef.work.id).toBe(fromIsbn.work.id);
    expect(env.store.works.size).toBe(1);
  });

  it("never merges works by fuzzy title match", async () => {
    await env.service.lookupIsbn("u1", "9780349440842");
    // A different work with the same title but no shared identifiers.
    env.store.refIndex.delete("openLibrary:OL42430111W");
    env.store.isbnIndex.clear();
    const other = await env.service.getWork("u1", {
      ref: { provider: "openLibrary", externalId: "OL42430111W" },
    });
    expect(env.store.works.size).toBe(2);
    expect(other.work.title).toBe("The Deal");
  });

  describe("a series known only by name", () => {
    async function savedWithNameOnlySeries() {
      const ref = {
        provider: "openLibrary",
        externalId: "OL42430111W",
      } as const;
      const { work } = await env.service.getWork("u1", { ref });
      env.store.works.set(work.id, {
        ...work,
        series: [
          {
            seriesId: null,
            name: "Off-Campus",
            position: null,
            positionLabel: null,
            isPrimary: false,
          },
        ],
      });
      return work.id;
    }

    it("gains its id from Hardcover on the next refresh", async () => {
      const workId = await savedWithNameOnlySeries();
      env.enableHardcover();
      env.advance(2 * 86_400_000);
      const { work } = await env.service.getWork("u1", { workId });
      expect(work.id).toBe(workId);
      expect(work.series[0]?.seriesId).toBeTruthy();
      expect(work.providerIds.hardcover).toBeTruthy();
    });

    it("is retried at most daily", async () => {
      const workId = await savedWithNameOnlySeries();
      env.enableHardcover();
      env.fetch.calls.length = 0;
      await env.service.getWork("u1", { workId });
      expect(env.fetch.calls).toHaveLength(0);
    });

    it("waits a day after a retry that failed in an outage", async () => {
      const workId = await savedWithNameOnlySeries();
      const threeDaysOn = new Date("2026-11-07T10:00:00Z");
      const down = new CatalogService(
        new MetadataOrchestrator([]),
        env.store,
        () => threeDaysOn,
      );
      const served = await down.getWork("u1", { workId });
      expect(served.work.id).toBe(workId); // the stale copy is still served

      env.advance(3 * 86_400_000); // providers are back, at the same moment
      env.enableHardcover();
      env.fetch.calls.length = 0;
      await env.service.getWork("u1", { workId });
      expect(env.fetch.calls).toHaveLength(0);
    });

    it("doesn't overwrite a refresh that lands during a failed retry", async () => {
      const workId = await savedWithNameOnlySeries();
      const stored = env.store.works.get(workId)!;
      const linked = {
        ...stored,
        refreshedAt: "2026-11-07T09:59:00Z",
        series: [{ ...stored.series[0]!, seriesId: "series-1" }],
      };
      const racing = new CatalogService(
        {
          getWork: async () => {
            env.store.works.set(workId, linked); // another request finishes first
            return { ok: false };
          },
        } as unknown as MetadataOrchestrator,
        env.store,
        () => new Date("2026-11-07T10:00:00Z"),
      );
      await racing.getWork("u1", { workId });
      expect(env.store.works.get(workId)).toEqual(linked);
    });

    it("leaves a linked work on its normal refresh schedule", async () => {
      env = build({ hardcover: true });
      const { work } = await env.service.lookupIsbn("u1", "9780349440842");
      env.advance(2 * 86_400_000);
      env.fetch.calls.length = 0;
      await env.service.getWork("u1", { workId: work.id });
      expect(env.fetch.calls).toHaveLength(0);
    });
  });

  describe("title ranking", () => {
    const hit = (title: string, id: string) => ({
      ref: { provider: "hardcover" as const, externalId: id },
      title,
      authors: [],
    });
    const titles = (hits: Array<{ title: string }>) => hits.map((h) => h.title);
    const dune = [
      hit("Chapterhouse: Dune", "1"),
      hit("The Road to Dune", "2"),
      hit("Dune Messiah", "3"),
      hit("Dune", "4"),
    ];

    it("puts the exact title first, then titles starting with the query", () => {
      expect(titles(rankedForQuery(dune, "all", "dune"))).toEqual([
        "Dune",
        "Dune Messiah",
        "Chapterhouse: Dune",
        "The Road to Dune",
      ]);
    });

    it("ignores case, accents, punctuation and a leading article", () => {
      const hits = [hit("Other", "1"), hit("The Café!", "2")];
      expect(titles(rankedForQuery(hits, "title", "cafe"))[0]).toBe(
        "The Café!",
      );
    });

    it("keeps the provider's order when nothing matches", () => {
      const hits = rankedForQuery(dune, "all", "frank herbert");
      expect(titles(hits)).toEqual(titles(dune));
    });

    it("doesn't reorder author or series searches", () => {
      expect(titles(rankedForQuery(dune, "author", "dune"))).toEqual(
        titles(dune),
      );
      expect(titles(rankedForQuery(dune, "series", "dune"))).toEqual(
        titles(dune),
      );
    });

    it("doesn't treat a longer word as a prefix match", () => {
      const hits = [hit("Other", "1"), hit("Dunes of Mars", "2")];
      expect(titles(rankedForQuery(hits, "all", "dune"))).toEqual(titles(hits));
    });

    it("applies to search responses", async () => {
      const service = new CatalogService(
        {
          search: async () => ({
            hits: dune,
            provider: "hardcover",
            degraded: false,
          }),
        } as unknown as MetadataOrchestrator,
        env.store,
      );
      const res = await service.search(
        "u1",
        { text: "dune", field: "all" },
        { page: 1, pageSize: 20 },
      );
      expect(res.results[0]?.title).toBe("Dune");
    });
  });

  it("refreshes a series saved by an older query once, then reuses it", async () => {
    let calls = 0;
    const service = new CatalogService(
      {
        getSeries: async () => {
          calls++;
          return {
            ok: true,
            fetchedAt: new Date(),
            data: {
              ref: { provider: "hardcover", externalId: "9001" },
              name: "Off-Campus",
              entries: [],
            },
          };
        },
      } as unknown as MetadataOrchestrator,
      env.store,
      () => new Date("2026-11-04T10:00:00Z"),
    );
    env.store.series.set("s1", {
      id: "s1",
      name: "Off-Campus",
      description: null,
      entries: [],
      primaryCount: 0,
      providerIds: { hardcover: "9001" },
      refreshedAt: "2026-11-04T09:00:00.000Z",
    });
    await service.getSeries("u1", { seriesId: "s1" });
    await service.getSeries("u1", { seriesId: "s1" });
    expect(calls).toBe(1);
  });

  it("serves stale catalog data when every provider is down", async () => {
    const { work } = await env.service.lookupIsbn("u1", "9780349440842");
    env.advance(31 * 86_400_000);
    env.fetch.calls.length = 0;
    const broken = new CatalogService(
      new MetadataOrchestrator([]),
      env.store,
      () => new Date("2027-01-01"),
    );
    const again = await broken.getWork("u1", { workId: work.id });
    expect(again.work.id).toBe(work.id);
  });

  it("rejects invalid input and unknown ISBNs with typed errors", async () => {
    await expect(env.service.lookupIsbn("u1", "123")).rejects.toMatchObject({
      code: "invalid-argument",
    });
    await expect(
      env.service.lookupIsbn("u1", "9780000000002"),
    ).rejects.toBeInstanceOf(CatalogError);
    await expect(
      env.service.search(
        "u1",
        { text: "a", field: "all" },
        { page: 1, pageSize: 10 },
      ),
    ).rejects.toMatchObject({
      code: "invalid-argument",
    });
  });

  it("rate-limits per user and action", async () => {
    for (let i = 0; i < RATE_LIMITS.isbn; i++)
      await env.service.lookupIsbn("u1", "9780349440842");
    await expect(
      env.service.lookupIsbn("u1", "9780349440842"),
    ).rejects.toMatchObject({ code: "resource-exhausted" });
    await expect(
      env.service.lookupIsbn("u2", "9780349440842"),
    ).resolves.toBeTruthy();
    env.advance(60_000);
    await expect(
      env.service.lookupIsbn("u1", "9780349440842"),
    ).resolves.toBeTruthy();
  });

  it("loads an author with works and caches it", async () => {
    const author = await env.service.getAuthor("u1", {
      ref: { provider: "openLibrary", externalId: "OL6761347A" },
    });
    expect(author.name).toBe("Elle Kennedy");
    expect(author.works.length).toBeGreaterThan(0);
    const again = await env.service.getAuthor("u1", { authorId: author.id });
    expect(again.id).toBe(author.id);
  });

  it("returns not-found for series when no provider supports series (Hardcover off)", async () => {
    await expect(
      env.service.getSeries("u1", {
        ref: { provider: "openLibrary", externalId: "x" },
      }),
    ).rejects.toMatchObject({
      code: "not-found",
    });
  });

  it("returns trending works from Open Library", async () => {
    const res = await env.service.trending("u1", 5);
    expect(res.provider).toBe("openLibrary");
    expect(res.results.length).toBeGreaterThan(0);
  });
});

describe("CatalogService ISBN lookups with Hardcover only", () => {
  function only(result: ProviderResult<never>) {
    const provider = {
      id: "hardcover",
      capabilities: new Set(["lookupIsbn"]),
      searchFields: new Set(),
      isEnabled: () => true,
      lookupIsbn: async () => result,
    } as unknown as BookMetadataProvider;
    return new CatalogService(
      new MetadataOrchestrator([provider]),
      new MemoryCatalogStore(),
    );
  }

  it("says not found only when Hardcover answered not found", async () => {
    await expect(
      only({ ok: false, error: "notFound" }).lookupIsbn("u1", "9780349440842"),
    ).rejects.toMatchObject({ code: "not-found" });
  });

  it("marks an ISBN typed into search as degraded, not empty, when Hardcover fails", async () => {
    const response = await only({ ok: false, error: "unavailable" }).search(
      "u1",
      { text: "9780349440842", field: "all" },
      { page: 1, pageSize: 20 },
    );
    expect(response).toMatchObject({ results: [], degraded: true });
  });

  it("says unavailable when Hardcover failed, timed out or was rate-limited", async () => {
    for (const error of ["unavailable", "rateLimited", "invalid"] as const) {
      await expect(
        only({ ok: false, error }).lookupIsbn("u1", "9780349440842"),
      ).rejects.toMatchObject({ code: "unavailable" });
    }
  });
});

describe("CatalogService covers", () => {
  const UK = "9780241636015";
  const US = "9781416995562";
  const edition = (id: string, isbn13: string | undefined, cover?: string) => ({
    ref: { provider: "hardcover" as const, externalId: id },
    isbn13,
    format: "paperback" as const,
    coverUrl: cover,
  });
  const work = {
    ref: { provider: "hardcover" as const, externalId: "96575" },
    title: "It's Not Summer Without You",
    authors: [],
    editions: [edition("1", UK, "https://c/uk")],
  };

  function setup({
    workFails = false,
    editionsFail = false,
  }: { workFails?: boolean; editionsFail?: boolean } = {}) {
    let clock = new Date("2026-12-01T10:00:00Z");
    const calls = { lookup: 0, work: 0, editions: 0 };
    const provider = {
      id: "hardcover",
      capabilities: new Set(["lookupIsbn", "work", "editions"]),
      searchFields: new Set(),
      isEnabled: () => true,
      lookupIsbn: async () => {
        calls.lookup++;
        return {
          ok: true,
          data: { ...work.editions[0], work },
          fetchedAt: clock,
        };
      },
      getWork: async () => {
        calls.work++;
        return workFails
          ? { ok: false, error: "unavailable" }
          : { ok: true, data: work, fetchedAt: clock };
      },
      getEditions: async () => {
        calls.editions++;
        return editionsFail
          ? { ok: false, error: "unavailable" }
          : {
              ok: true,
              data: [
                edition("2", US, "https://c/us"),
                edition("1", UK, "https://c/uk"),
                edition("3", undefined, "https://c/us"),
                edition("4", undefined, "https://c/audio"),
              ],
              fetchedAt: clock,
            };
      },
    } as unknown as BookMetadataProvider;
    const service = new CatalogService(
      new MetadataOrchestrator([provider]),
      new MemoryCatalogStore(),
      () => clock,
    );
    return {
      service,
      calls,
      advance: (ms: number) => (clock = new Date(clock.getTime() + ms)),
    };
  }

  it("offers every cover Hardcover has, once each, with the saved edition's id", async () => {
    const env = setup();
    const { work: saved } = await env.service.lookupIsbn("u1", UK);
    const { covers, partial } = await env.service.getCovers("u1", saved.id);
    expect(partial).toBe(false);
    expect(covers.map((c) => c.coverUrl)).toEqual([
      "https://c/us",
      "https://c/uk",
      "https://c/audio",
    ]);
    expect(covers[1]).toMatchObject({
      isbn13: UK,
      editionId: saved.editions[0]!.id,
    });
    expect(covers[0]!.editionId).toBeNull();
  });

  it("caches the list for a day", async () => {
    const env = setup();
    const { work: saved } = await env.service.lookupIsbn("u1", UK);
    await env.service.getCovers("u1", saved.id);
    await env.service.getCovers("u1", saved.id);
    expect(env.calls.editions).toBe(1);
    env.advance(86_400_001);
    await env.service.getCovers("u1", saved.id);
    expect(env.calls.editions).toBe(2);
  });

  it("falls back to the saved covers, marked partial and not cached, when Hardcover fails", async () => {
    const env = setup({ editionsFail: true });
    const { work: saved } = await env.service.lookupIsbn("u1", UK);
    const response = await env.service.getCovers("u1", saved.id);
    expect(response).toEqual({
      partial: true,
      covers: [expect.objectContaining({ coverUrl: "https://c/uk" })],
    });
    await env.service.getCovers("u1", saved.id);
    expect(env.calls.editions).toBe(2);
  });

  it("saves a lookup whose full edition list failed as due for refresh", async () => {
    const env = setup({ workFails: true });
    await env.service.lookupIsbn("u1", UK);
    // The next lookup goes back to Hardcover instead of trusting the copy.
    await env.service.lookupIsbn("u1", UK);
    expect(env.calls.lookup).toBe(2);
  });

  it("keeps a complete lookup fresh", async () => {
    const env = setup();
    await env.service.lookupIsbn("u1", UK);
    await env.service.lookupIsbn("u1", UK);
    expect(env.calls.lookup).toBe(1);
  });

  it("rejects covers for an unknown work", async () => {
    await expect(
      setup().service.getCovers("u1", "01a1a6e7-0000-7000-8000-00000000dead"),
    ).rejects.toMatchObject({ code: "not-found" });
  });
});

describe("CatalogService similar books", () => {
  const ISBN = "9780241636015";
  const work = {
    ref: { provider: "hardcover" as const, externalId: "96575" },
    title: "Seed",
    authors: [],
    editions: [
      {
        ref: { provider: "hardcover" as const, externalId: "1" },
        isbn13: ISBN,
        format: "paperback" as const,
      },
    ],
  };

  function setup(similar: "ok" | "down" = "ok") {
    const clock = new Date("2026-12-01T10:00:00Z");
    let calls = 0;
    const provider = {
      id: "hardcover",
      capabilities: new Set(["lookupIsbn", "work", "similar"]),
      searchFields: new Set(),
      isEnabled: () => true,
      lookupIsbn: async () => ({
        ok: true,
        data: { ...work.editions[0], work },
        fetchedAt: clock,
      }),
      getWork: async () => ({ ok: true, data: work, fetchedAt: clock }),
      similar: async (externalId: string, limit: number) => {
        calls++;
        expect(externalId).toBe("96575");
        expect(limit).toBe(8);
        return similar === "down"
          ? { ok: false, error: "unavailable" }
          : {
              ok: true,
              data: {
                hits: [
                  {
                    ref: { provider: "hardcover", externalId: "5" },
                    title: "Alike",
                    authors: [{ name: "A" }],
                  },
                ],
                themes: ["Found Family", "Fantasy"],
              },
              fetchedAt: clock,
            };
      },
    } as unknown as BookMetadataProvider;
    const service = new CatalogService(
      new MetadataOrchestrator([provider]),
      new MemoryCatalogStore(),
      () => clock,
    );
    return { service, calls: () => calls };
  }

  it("returns Hardcover's similar books and themes, cached", async () => {
    const env = setup();
    const { work: saved } = await env.service.lookupIsbn("u1", ISBN);
    const res = await env.service.similar("u1", saved.id, 8);
    expect(res.degraded).toBe(false);
    expect(res.themes).toEqual(["Found Family", "Fantasy"]);
    expect(res.results.map((r) => r.title)).toEqual(["Alike"]);
    await env.service.similar("u1", saved.id, 8);
    expect(env.calls()).toBe(1);
  });

  it("says degraded, and caches nothing, when Hardcover is down", async () => {
    const env = setup("down");
    const { work: saved } = await env.service.lookupIsbn("u1", ISBN);
    const res = await env.service.similar("u1", saved.id, 8);
    expect(res).toMatchObject({ results: [], degraded: true });
    await env.service.similar("u1", saved.id, 8);
    expect(env.calls()).toBe(2);
  });

  it("rejects an unknown book", async () => {
    const env = setup();
    await expect(
      env.service.similar("u1", "0190e0a0-0000-7000-8000-000000000000", 8),
    ).rejects.toMatchObject({ code: "not-found" });
  });
});
