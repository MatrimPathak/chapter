import { describeError } from "../api";
import { errorBox, h, replace, spinner, toast } from "../dom";
import { hrefFor } from "../routes";
import type { CatalogReport, ReportKind, ReportStatus } from "../types";
import type { ViewContext } from "./context";

const KIND_LABELS: Record<ReportKind, string> = {
  wrongDetails: "Wrong details",
  wrongSeries: "Wrong series",
  wrongCover: "Wrong cover",
  duplicate: "Duplicate",
  other: "Other",
};

const TABS: { status: ReportStatus; label: string }[] = [
  { status: "open", label: "Open" },
  { status: "resolved", label: "Fixed" },
  { status: "dismissed", label: "Dismissed" },
];

const when = new Intl.DateTimeFormat(undefined, {
  dateStyle: "medium",
  timeStyle: "short",
});

function formatDate(iso: string | null): string {
  if (!iso) return "";
  const d = new Date(iso);
  return Number.isNaN(d.getTime()) ? "" : when.format(d);
}

/** What readers say is wrong, with Mark fixed / Dismiss for open reports. */
export function reportsView(
  ctx: ViewContext,
  status: ReportStatus,
): HTMLElement {
  const list = h("div", { class: "reports" }, spinner());

  const close = async (
    r: CatalogReport,
    to: "resolved" | "dismissed",
    row: HTMLElement,
  ) => {
    row.querySelectorAll("button").forEach((b) => (b.disabled = true));
    try {
      await ctx.api.resolveReport(r.id, to);
      row.remove();
      toast(to === "resolved" ? "Marked fixed" : "Dismissed");
      if (!list.querySelector("tr[data-report]")) replace(list, empty());
    } catch (e) {
      row.querySelectorAll("button").forEach((b) => (b.disabled = false));
      toast(describeError(e));
    }
  };

  const empty = () => h("p", { class: "hint empty" }, "Nothing here.");

  const rowFor = (r: CatalogReport): HTMLElement => {
    const row = h(
      "tr",
      { "data-report": r.id },
      h(
        "td",
        { "data-label": "Book" },
        h(
          "a",
          { href: hrefFor({ name: "edit", id: r.workId }) },
          r.workTitle || "Untitled book",
        ),
      ),
      h(
        "td",
        { "data-label": "Problem" },
        h(
          "span",
          { class: `tag tag-${r.kind}` },
          KIND_LABELS[r.kind] ?? r.kind,
        ),
      ),
      h(
        "td",
        { "data-label": "What the reader said", class: "report-message" },
        r.message || h("span", { class: "muted" }, "No message"),
      ),
      h(
        "td",
        { "data-label": status === "open" ? "Reported" : "Closed" },
        h(
          "span",
          { class: "small" },
          formatDate(
            status === "open" ? r.createdAt : (r.resolvedAt ?? r.createdAt),
          ),
        ),
      ),
      h("td", { class: "report-actions" }),
    );
    const actions = row.lastElementChild!;
    if (status === "open") {
      if (r.kind === "duplicate") {
        actions.appendChild(
          h(
            "a",
            {
              class: "btn btn-small btn-quiet",
              href: hrefFor({ name: "merge", keep: "", duplicate: r.workId }),
            },
            "Merge…",
          ),
        );
      }
      const fixed = h(
        "button",
        { class: "btn btn-small btn-primary", type: "button" },
        "Mark fixed",
      );
      const dismiss = h(
        "button",
        { class: "btn btn-small btn-quiet", type: "button" },
        "Dismiss",
      );
      fixed.addEventListener("click", () => void close(r, "resolved", row));
      dismiss.addEventListener("click", () => void close(r, "dismissed", row));
      actions.append(fixed, dismiss);
    }
    return row;
  };

  const load = async () => {
    replace(list, spinner());
    try {
      const reports = await ctx.api.reports(status);
      if (reports.length === 0) {
        replace(list, empty());
        return;
      }
      replace(
        list,
        h(
          "table",
          { class: "table" },
          h(
            "thead",
            {},
            h(
              "tr",
              {},
              h("th", {}, "Book"),
              h("th", {}, "Problem"),
              h("th", {}, "What the reader said"),
              h("th", {}, status === "open" ? "Reported" : "Closed"),
              h("th", {}, h("span", { class: "sr-only" }, "Actions")),
            ),
          ),
          h("tbody", {}, reports.map(rowFor)),
        ),
        reports.length >= 100 &&
          h("p", { class: "hint" }, "Showing the latest 100."),
      );
    } catch (e) {
      replace(
        list,
        errorBox(describeError(e), () => void load()),
      );
    }
  };
  void load();

  return h(
    "section",
    {},
    h(
      "header",
      { class: "page-head" },
      h("h1", {}, "Reported issues"),
      h(
        "button",
        { class: "btn btn-quiet", type: "button", onclick: () => void load() },
        "Refresh",
      ),
    ),
    h(
      "nav",
      { class: "tabs", "aria-label": "Report status" },
      TABS.map((t) =>
        h(
          "a",
          {
            href: hrefFor({ name: "reports", status: t.status }),
            class: t.status === status ? "tab active" : "tab",
            "aria-current": t.status === status ? "page" : null,
          },
          t.label,
        ),
      ),
    ),
    list,
  );
}
