import { bookIdFrom } from "./ids";
import type { ReportStatus } from "./types";

export type Route =
  | { name: "overview" }
  | { name: "add" }
  | { name: "catalogue"; query: string }
  | { name: "book"; id: string }
  | { name: "authors"; query: string }
  /** id "" adds a new author. */
  | { name: "author"; id: string }
  | { name: "seriesList"; query: string }
  /** id "" adds a new series. */
  | { name: "series"; id: string }
  | { name: "edit"; id: string }
  | { name: "find"; query: string }
  | { name: "merge"; keep: string; duplicate: string }
  | { name: "reports"; status: ReportStatus };

const STATUSES: ReadonlySet<string> = new Set<ReportStatus>([
  "open",
  "resolved",
  "dismissed",
]);

/** Reads a location hash such as `#/edit/<id>` or `#/find?q=dune`. */
export function parseRoute(hash: string): Route {
  const raw = hash.replace(/^#\/?/, "");
  const [path = "", query = ""] = raw.split("?", 2);
  const params = new URLSearchParams(query);
  const [head, arg] = path.split("/");
  switch (head) {
    case "add":
      return { name: "add" };
    case "catalogue":
      return { name: "catalogue", query: params.get("q") ?? "" };
    case "book": {
      const id = bookIdFrom(decodeURIComponent(arg ?? ""));
      return id ? { name: "book", id } : { name: "catalogue", query: "" };
    }
    case "authors":
      return { name: "authors", query: params.get("q") ?? "" };
    case "author":
    case "series": {
      if (arg === "new") return { name: head, id: "" };
      const id = bookIdFrom(decodeURIComponent(arg ?? ""));
      if (id) return { name: head, id };
      return head === "author"
        ? { name: "authors", query: "" }
        : { name: "seriesList", query: "" };
    }
    case "series-list":
      return { name: "seriesList", query: params.get("q") ?? "" };
    case "edit": {
      const id = bookIdFrom(decodeURIComponent(arg ?? ""));
      return id ? { name: "edit", id } : { name: "find", query: "" };
    }
    case "find":
      return { name: "find", query: params.get("q") ?? "" };
    case "merge":
      return {
        name: "merge",
        keep: params.get("keep") ?? "",
        duplicate: params.get("dup") ?? "",
      };
    case "reports": {
      const s = params.get("status") as ReportStatus | null;
      return {
        name: "reports",
        status: s && STATUSES.has(s) ? s : "open",
      };
    }
    default:
      return { name: "overview" };
  }
}

/** The hash for [route]; `parseRoute(hrefFor(r))` gives `r` back. */
export function hrefFor(route: Route): string {
  switch (route.name) {
    case "overview":
      return "#/";
    case "add":
      return "#/add";
    case "catalogue":
      return route.query
        ? `#/catalogue?q=${encodeURIComponent(route.query)}`
        : "#/catalogue";
    case "book":
      return `#/book/${route.id}`;
    case "authors":
      return route.query
        ? `#/authors?q=${encodeURIComponent(route.query)}`
        : "#/authors";
    case "author":
      return `#/author/${route.id || "new"}`;
    case "seriesList":
      return route.query
        ? `#/series-list?q=${encodeURIComponent(route.query)}`
        : "#/series-list";
    case "series":
      return `#/series/${route.id || "new"}`;
    case "edit":
      return `#/edit/${route.id}`;
    case "find":
      return route.query
        ? `#/find?q=${encodeURIComponent(route.query)}`
        : "#/find";
    case "merge": {
      const p = new URLSearchParams();
      if (route.keep) p.set("keep", route.keep);
      if (route.duplicate) p.set("dup", route.duplicate);
      const q = p.toString();
      return q ? `#/merge?${q}` : "#/merge";
    }
    case "reports":
      return route.status === "open"
        ? "#/reports"
        : `#/reports?status=${route.status}`;
  }
}

/** Which sidebar item a route belongs to. */
export function navKey(route: Route): string {
  if (route.name === "edit") return "find";
  if (route.name === "book") return "catalogue";
  if (route.name === "author") return "authors";
  if (route.name === "series") return "seriesList";
  return route.name;
}
