import { bookIdFrom } from "./ids";
import type { ReportStatus } from "./types";

export type Route =
  | { name: "overview" }
  | { name: "add" }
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
  return route.name === "edit" ? "find" : route.name;
}
