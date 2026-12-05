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
      { name: "catalogGetWork", data: { workId: ID_A } },
      {
        name: "catalogGetWork",
        data: { ref: { provider: "hardcover", externalId: "123" } },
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

  it("describes the codes an admin can act on", () => {
    expect(describeError(new ApiError("permission-denied", ""))).toMatch(
      /isn't a Chapter admin/,
    );
    expect(describeError(new ApiError("already-exists", ""))).toMatch(
      /Merge the two/,
    );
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
