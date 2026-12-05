import { describeError } from "../api";
import { cover, errorBox, h, replace, spinner, toast } from "../dom";
import { bookIdFrom } from "../ids";
import { hrefFor } from "../routes";
import type { SearchField, WorkSummary } from "../types";
import type { ViewContext } from "./context";

const FIELDS: { value: SearchField; label: string }[] = [
  { value: "all", label: "Anything" },
  { value: "title", label: "Title" },
  { value: "author", label: "Author" },
  { value: "isbn", label: "ISBN" },
  { value: "series", label: "Series" },
  { value: "publisher", label: "Publisher" },
];

/** Search the catalog (or paste a book id) and open a book to edit or merge. */
export function findView(ctx: ViewContext, query: string): HTMLElement {
  const input = h("input", {
    type: "search",
    name: "q",
    placeholder: "Title, author, ISBN, or a book id",
    "aria-label": "Search the catalog",
    autocomplete: "off",
  });
  input.value = query;
  const field = h(
    "select",
    { "aria-label": "Search in" },
    FIELDS.map((f) => h("option", { value: f.value }, f.label)),
  );
  const results = h("div", { class: "results" });

  /** Opens a result: provider-only hits are added to the catalog first. */
  const open = async (
    hit: WorkSummary,
    button: HTMLButtonElement,
    target: "edit" | "keep" | "dup",
  ) => {
    button.disabled = true;
    try {
      const id = hit.id ?? (await ctx.api.getWork(hit.ref)).id;
      if (target === "edit") ctx.go({ name: "edit", id });
      else
        ctx.go({
          name: "merge",
          keep: target === "keep" ? id : "",
          duplicate: target === "dup" ? id : "",
        });
    } catch (e) {
      button.disabled = false;
      toast(describeError(e));
    }
  };

  const row = (hit: WorkSummary) => {
    const editBtn = h(
      "button",
      { class: "btn btn-small btn-primary", type: "button" },
      "Edit",
    );
    const keepBtn = h(
      "button",
      {
        class: "btn btn-small btn-quiet",
        type: "button",
        title: "Use as the book to keep in a merge",
      },
      "Keep in merge",
    );
    const dupBtn = h(
      "button",
      {
        class: "btn btn-small btn-quiet",
        type: "button",
        title: "Use as the duplicate in a merge",
      },
      "Duplicate",
    );
    editBtn.addEventListener("click", () => void open(hit, editBtn, "edit"));
    keepBtn.addEventListener("click", () => void open(hit, keepBtn, "keep"));
    dupBtn.addEventListener("click", () => void open(hit, dupBtn, "dup"));
    let series: string | null = null;
    if (hit.seriesName) {
      const number =
        hit.seriesPosition == null ? "" : " #" + hit.seriesPosition;
      series = hit.seriesName + number;
    }
    return h(
      "li",
      { class: "result" },
      cover(hit.coverUrl, hit.title, "sm"),
      h(
        "div",
        { class: "result-meta" },
        h("strong", {}, hit.title),
        hit.subtitle && h("span", { class: "muted" }, hit.subtitle),
        h(
          "span",
          { class: "muted small" },
          [hit.authors.join(", "), hit.firstPublishedYear, series]
            .filter(Boolean)
            .join(" · "),
        ),
        h(
          "span",
          { class: hit.id ? "tag" : "tag tag-quiet" },
          hit.id
            ? "In Chapter's catalog"
            : `From ${providerName(hit.ref.provider)}`,
        ),
      ),
      h("div", { class: "result-actions" }, editBtn, keepBtn, dupBtn),
    );
  };

  let page = 1;
  const run = async (more = false) => {
    const text = input.value.trim();
    const id = bookIdFrom(text);
    if (id) {
      ctx.go({ name: "edit", id });
      return;
    }
    if (text.length < 2) {
      replace(
        results,
        h(
          "p",
          { class: "hint" },
          "Type at least 2 letters, or paste a book id.",
        ),
      );
      return;
    }
    page = more ? page + 1 : 1;
    if (!more) {
      history.replaceState(null, "", hrefFor({ name: "find", query: text }));
      replace(results, spinner("Searching"));
    }
    try {
      const res = await ctx.api.search(text, field.value as SearchField, page);
      const list = more
        ? (results.querySelector("ul") ?? h("ul", { class: "result-list" }))
        : h("ul", { class: "result-list" });
      for (const hit of res.results) list.appendChild(row(hit));
      results.querySelector(".more")?.remove();
      if (!more) {
        replace(
          results,
          res.degraded &&
            h(
              "p",
              { class: "notice notice-warn" },
              "The book services aren't answering well right now; results may be missing.",
            ),
          res.results.length === 0
            ? h("p", { class: "hint" }, "No books found.")
            : list,
        );
      }
      if (res.hasMore) {
        const moreBtn = h(
          "button",
          { class: "btn btn-quiet more", type: "button" },
          "More results",
        );
        moreBtn.addEventListener("click", () => {
          moreBtn.disabled = true;
          void run(true);
        });
        results.appendChild(moreBtn);
      }
    } catch (e) {
      replace(
        results,
        errorBox(describeError(e), () => void run()),
      );
    }
  };

  const form = h(
    "form",
    { class: "search", role: "search" },
    input,
    field,
    h("button", { class: "btn btn-primary", type: "submit" }, "Search"),
  );
  form.addEventListener("submit", (e) => {
    e.preventDefault();
    void run();
  });
  if (query) void run();
  else
    replace(
      results,
      h(
        "p",
        { class: "hint" },
        "Results already in Chapter's catalog open straight away. Others are added to the catalog when you open them.",
      ),
    );
  window.setTimeout(() => input.focus());

  return h(
    "section",
    {},
    h("header", { class: "page-head" }, h("h1", {}, "Find a book")),
    form,
    results,
  );
}

const PROVIDER_NAMES: Record<string, string> = {
  hardcover: "Hardcover",
  openLibrary: "Open Library",
  googleBooks: "Google Books",
};

function providerName(p: string): string {
  return PROVIDER_NAMES[p] ?? "Hardcover";
}
