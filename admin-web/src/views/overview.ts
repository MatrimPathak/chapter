import { describeError } from "../api";
import { errorBox, h, replace, spinner } from "../dom";
import { hrefFor } from "../routes";
import type { AdminStats } from "../types";
import type { ViewContext } from "./context";

const TILES: { key: keyof AdminStats; label: string; week?: boolean }[] = [
  { key: "users", label: "Readers" },
  { key: "catalogWorks", label: "Books in the catalog" },
  { key: "addedByAdmin", label: "Added by Chapter" },
  { key: "openReports", label: "Open reports" },
  { key: "isbnLookups", label: "ISBN lookups", week: true },
  { key: "searches", label: "Searches", week: true },
  { key: "providerFailures", label: "Provider failures", week: true },
];

const nf = new Intl.NumberFormat();

export function overviewView(ctx: ViewContext): HTMLElement {
  const stats = h("div", { class: "stats" }, spinner());
  const load = async () => {
    replace(stats, spinner());
    try {
      const s = await ctx.api.stats();
      replace(
        stats,
        TILES.map((t) =>
          h(
            "div",
            {
              class:
                t.key === "openReports" && s.openReports > 0
                  ? "stat stat-alert"
                  : "stat",
            },
            h("span", { class: "stat-value" }, nf.format(s[t.key] ?? 0)),
            h(
              "span",
              { class: "stat-label" },
              t.label,
              t.week && h("small", {}, " · 7 days"),
            ),
          ),
        ),
      );
    } catch (e) {
      replace(
        stats,
        errorBox(describeError(e), () => void load()),
      );
    }
  };
  void load();

  const action = (href: string, title: string, body: string) =>
    h(
      "a",
      { class: "action", href },
      h("strong", {}, title),
      h("span", {}, body),
    );

  return h(
    "section",
    {},
    h(
      "header",
      { class: "page-head" },
      h("h1", {}, "At a glance"),
      h(
        "button",
        { class: "btn btn-quiet", type: "button", onclick: () => void load() },
        "Refresh",
      ),
    ),
    stats,
    h(
      "p",
      { class: "hint" },
      "ISBN lookups, searches and provider failures cover the last 7 days.",
    ),
    h("h2", { class: "section-title" }, "Catalog"),
    h(
      "div",
      { class: "actions" },
      action(
        hrefFor({ name: "add" }),
        "Add a book",
        "Put a book in Chapter's own catalog, for every reader.",
      ),
      action(
        hrefFor({ name: "find", query: "" }),
        "Find and edit a book",
        "Search the catalog, then correct any book.",
      ),
      action(
        hrefFor({ name: "reports", status: "open" }),
        "Reported issues",
        "What readers say is wrong with a book.",
      ),
      action(
        hrefFor({ name: "merge", keep: "", duplicate: "" }),
        "Merge duplicates",
        "Fold two records of the same book into one.",
      ),
    ),
  );
}
