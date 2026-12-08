import { describe, expect, it } from "vitest";

import { bookIdFrom } from "./ids";
import { hrefFor, navKey, parseRoute, type Route } from "./routes";

const ID = "0b5c3c0e-1111-4222-8333-944445555666";

describe("routes", () => {
  it.each<Route>([
    { name: "overview" },
    { name: "add" },
    { name: "add", partOf: "0193a000-0000-7000-8000-0000000000c1" },
    { name: "catalogue", query: "" },
    { name: "catalogue", query: "off campus & more" },
    { name: "book", id: ID },
    { name: "authors", query: "" },
    { name: "authors", query: "elle k" },
    { name: "author", id: ID },
    { name: "author", id: "" },
    { name: "seriesList", query: "" },
    { name: "seriesList", query: "off-campus" },
    { name: "series", id: ID },
    { name: "series", id: "" },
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
    expect(parseRoute("#/book/not-an-id")).toEqual({
      name: "catalogue",
      query: "",
    });
    expect(parseRoute("#/reports?status=hacked")).toEqual({
      name: "reports",
      status: "open",
    });
  });

  it("puts Edit under Find in the sidebar", () => {
    expect(navKey({ name: "edit", id: ID })).toBe("find");
    expect(navKey({ name: "add" })).toBe("add");
    expect(navKey({ name: "book", id: ID })).toBe("catalogue");
    expect(navKey({ name: "author", id: ID })).toBe("authors");
    expect(navKey({ name: "series", id: "" })).toBe("seriesList");
    expect(parseRoute("#/author/nope")).toEqual({ name: "authors", query: "" });
  });
});

describe("bookIdFrom", () => {
  it("finds an id in pasted text, lower-cased", () => {
    expect(bookIdFrom(`Book id: ${ID.toUpperCase()} (copied)`)).toBe(ID);
    expect(bookIdFrom("dune")).toBeNull();
  });
});
