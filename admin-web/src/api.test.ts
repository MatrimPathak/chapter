import { describe, expect, it } from "vitest";

import { AdminApi, ApiError, describeError, type Caller } from "./api";
import { toApiError } from "./firebase";

function recorder(reply: unknown = {}) {
  const calls: { name: string; data: unknown }[] = [];
  const call: Caller = async (name, data) => {
    calls.push({ name, data });
    return reply;
  };
  return { calls, api: new AdminApi(call) };
}

const ID_A = "11111111-1111-4111-8111-111111111111";
const ID_B = "22222222-2222-4222-8222-222222222222";

describe("AdminApi calls the functions the server exports, with their inputs", () => {
  it("adminStats", async () => {
    const { calls, api } = recorder({ users: 3 });
    expect(await api.stats()).toEqual({ users: 3 });
    expect(calls).toEqual([{ name: "adminStats", data: {} }]);
  });

  it("adminListReports, defaulting to an empty list", async () => {
    const { calls, api } = recorder({});
    expect(await api.reports("dismissed")).toEqual([]);
    expect(calls).toEqual([
      { name: "adminListReports", data: { status: "dismissed" } },
    ]);
  });

  it("adminResolveReport", async () => {
    const { calls, api } = recorder({ ok: true });
    await api.resolveReport("r1", "resolved");
    expect(calls).toEqual([
      { name: "adminResolveReport", data: { id: "r1", status: "resolved" } },
    ]);
  });

  it("adminUpsertWork without a workId to add, with one to edit", async () => {
    const { calls, api } = recorder({ work: { id: ID_A } });
    expect((await api.saveBook({ title: "T" })).id).toBe(ID_A);
    await api.saveBook({ subtitle: null }, ID_A);
    expect(calls).toEqual([
      { name: "adminUpsertWork", data: { fields: { title: "T" } } },
      {
        name: "adminUpsertWork",
        data: { workId: ID_A, fields: { subtitle: null } },
      },
    ]);
  });

  it("Chapter's catalogue: books, editions, authors and series", async () => {
    const { calls, api } = recorder({
      work: { id: ID_A },
      author: { id: ID_B },
      series: { id: ID_B },
    });
    await api.saveChapterBook({ title: "T" });
    await api.saveChapterBook({ subtitle: null }, ID_A);
    await api.saveEdition(ID_A, { format: "ebook" });
    await api.saveEdition(ID_A, { isbn: null }, ID_B);
    await api.removeEdition(ID_A, ID_B);
    await api.saveAuthor({ name: "A" });
    await api.saveAuthor({ bio: null }, ID_B);
    await api.saveSeries({ name: "S" });
    await api.saveSeries({ isCompleted: true }, ID_B);
    expect(calls).toEqual([
      { name: "chapterUpsertBook", data: { fields: { title: "T" } } },
      {
        name: "chapterUpsertBook",
        data: { workId: ID_A, fields: { subtitle: null } },
      },
      {
        name: "chapterSaveEdition",
        data: { workId: ID_A, fields: { format: "ebook" } },
      },
      {
        name: "chapterSaveEdition",
        data: { workId: ID_A, editionId: ID_B, fields: { isbn: null } },
      },
      {
        name: "chapterRemoveEdition",
        data: { workId: ID_A, editionId: ID_B },
      },
      { name: "chapterUpsertAuthor", data: { fields: { name: "A" } } },
      {
        name: "chapterUpsertAuthor",
        data: { id: ID_B, fields: { bio: null } },
      },
      { name: "chapterUpsertSeries", data: { fields: { name: "S" } } },
      {
        name: "chapterUpsertSeries",
        data: { id: ID_B, fields: { isCompleted: true } },
      },
    ]);
  });

  it("chapterGet and chapterFind, defaulting to an empty list", async () => {
    const { calls, api } = recorder({ work: { id: ID_A } });
    expect((await api.getChapterBook(ID_A)).id).toBe(ID_A);
    await api.getAuthorPage(ID_B);
    await api.getSeriesPage(ID_B);
    expect(await api.findChapter("authors", "elle")).toEqual([]);
    expect(calls).toEqual([
      { name: "chapterGet", data: { kind: "books", id: ID_A } },
      { name: "chapterGet", data: { kind: "authors", id: ID_B } },
      { name: "chapterGet", data: { kind: "series", id: ID_B } },
      { name: "chapterFind", data: { kind: "authors", text: "elle" } },
    ]);
  });

  it("chapterDelete", async () => {
    const { calls, api } = recorder({ deleted: ID_A });
    await api.deleteChapter("authors", ID_A);
    expect(calls).toEqual([
      { name: "chapterDelete", data: { kind: "authors", id: ID_A } },
    ]);
  });

  it("adminMergeWorks, refusing the same book twice without calling", async () => {
    const { calls, api } = recorder({ work: { id: ID_A } });
    await api.mergeBooks(ID_A, ID_B);
    await expect(api.mergeBooks(ID_A, ID_A)).rejects.toBeInstanceOf(ApiError);
    expect(calls).toEqual([
      { name: "adminMergeWorks", data: { keepId: ID_A, duplicateId: ID_B } },
    ]);
  });

  it("catalogSearch and catalogGetWork by id or provider ref", async () => {
    const { calls, api } = recorder({ work: { id: ID_A }, results: [] });
    await api.search("dune", "title", 2);
    await api.getWork(ID_A);
    await api.getWork({ provider: "hardcover", externalId: "123" });
    expect(calls).toEqual([
      {
        name: "catalogSearch",
        data: { text: "dune", field: "title", page: 2, pageSize: 20 },
      },
      { name: "catalogGetWork", data: { workId: ID_A, existing: true } },
      {
        name: "catalogGetWork",
        data: {
          ref: { provider: "hardcover", externalId: "123" },
          existing: true,
        },
      },
    ]);
  });
});

describe("errors", () => {
  it("strips the functions/ prefix from Firebase codes", () => {
    const e = toApiError({
      code: "functions/permission-denied",
      message: "Admins only.",
    });
    expect(e.code).toBe("permission-denied");
    expect(e.message).toBe("Admins only.");
    expect(toApiError(new Error("x")).code).toBe("unknown");
  });

  it("drops the HTTP status the SDK appends to the message", () => {
    expect(
      toApiError({
        code: "functions/already-exists",
        message: "“A” already has ISBN 1. [409]",
      }).message,
    ).toBe("“A” already has ISBN 1.");
  });

  it("keeps the details the server sent", () => {
    const details = { ambiguous: { field: "authors", name: "X", choices: [] } };
    expect(
      toApiError({
        code: "functions/failed-precondition",
        message: "m",
        details,
      }).details,
    ).toEqual(details);
  });

  it("describes the codes an admin can act on", () => {
    expect(describeError(new ApiError("permission-denied", ""))).toMatch(
      /isn't a Chapter admin/,
    );
    expect(describeError(new ApiError("already-exists", ""))).toBe(
      "Another book already has this ISBN.",
    );
    // The server says which catalogue and which book.
    expect(
      describeError(
        new ApiError(
          "already-exists",
          "“The Deal” in your catalogue already has ISBN 9780306406157.",
        ),
      ),
    ).toMatch(/“The Deal” in your catalogue/);
    expect(describeError(new ApiError("invalid-argument", "Bad ISBN"))).toBe(
      "Bad ISBN",
    );
    expect(describeError(new ApiError("internal", "stack trace"))).toBe(
      "Something went wrong. Try again.",
    );
    expect(describeError(new Error("boom"))).toBe(
      "Something went wrong. Try again.",
    );
  });
});
