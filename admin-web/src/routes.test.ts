import { describe, expect, it } from "vitest";

import { bookIdFrom } from "./ids";
import { hrefFor, navKey, parseRoute, type Route } from "./routes";

const ID = "0b5c3c0e-1111-4222-8333-944445555666";

describe("routes", () => {
  it.each<Route>([
    { name: "overview" },
    { name: "add" },
    { name: "edit", id: ID },
    { name: "find", query: "" },
    { name: "find", query: "the hobbit & more" },
    { name: "merge", keep: ID, duplicate: "" },
    { name: "merge", keep: "", duplicate: ID },
    { name: "reports", status: "open" },
    { name: "reports", status: "dismissed" },
  ])("round-trips %o", (route) => {
    expect(parseRoute(hrefFor(route))).toEqual(route);
  });

  it("falls back safely", () => {
    expect(parseRoute("")).toEqual({ name: "overview" });
    expect(parseRoute("#/nope")).toEqual({ name: "overview" });
    expect(parseRoute("#/edit/not-an-id")).toEqual({ name: "find", query: "" });
    expect(parseRoute("#/reports?status=hacked")).toEqual({
      name: "reports",
      status: "open",
    });
  });

  it("puts Edit under Find in the sidebar", () => {
    expect(navKey({ name: "edit", id: ID })).toBe("find");
    expect(navKey({ name: "add" })).toBe("add");
  });
});

describe("bookIdFrom", () => {
  it("finds an id in pasted text, lower-cased", () => {
    expect(bookIdFrom(`Book id: ${ID.toUpperCase()} (copied)`)).toBe(ID);
    expect(bookIdFrom("dune")).toBeNull();
  });
});
