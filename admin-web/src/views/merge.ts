import { describeError } from "../api";
import { confirmDialog, cover, h, replace, spinner, toast } from "../dom";
import { bookIdFrom } from "../ids";
import { hrefFor } from "../routes";
import type { CatalogWork } from "../types";
import type { ViewContext } from "./context";

/** Fold a duplicate into the book to keep, after showing both. */
export function mergeView(
  ctx: ViewContext,
  keep: string,
  duplicate: string,
): HTMLElement {
  const loaded: Record<"keep" | "dup", CatalogWork | null> = {
    keep: null,
    dup: null,
  };
  const go = h(
    "button",
    { class: "btn btn-danger", type: "button", disabled: true },
    "Merge",
  );
  const problem = h("p", { class: "form-error", role: "alert", hidden: true });

  const refresh = () => {
    const k = loaded.keep;
    const d = loaded.dup;
    let msg = "";
    if (k && k.id === d?.id) msg = "Pick two different books.";
    else if (d?.mergedInto)
      msg = "The duplicate was already merged into another book.";
    else if (k?.mergedInto)
      msg =
        "The book to keep was itself merged away. Keep the book it was merged into.";
    problem.textContent = msg;
    problem.hidden = msg === "";
    go.disabled = !k || !d || msg !== "";
  };

  const side = (key: "keep" | "dup", label: string, initial: string) => {
    const input = h("input", {
      type: "text",
      placeholder: "Paste a book id",
      autocomplete: "off",
      "aria-label": label,
    });
    input.value = initial;
    const preview = h("div", { class: "merge-preview" });
    let seq = 0;
    const load = async () => {
      const id = bookIdFrom(input.value);
      loaded[key] = null;
      refresh();
      if (!id) {
        replace(
          preview,
          input.value.trim()
            ? h("p", { class: "hint" }, "That isn't a book id.")
            : h(
                "p",
                { class: "hint" },
                "No book yet. Paste an id, or use Find a book.",
              ),
        );
        return;
      }
      const mine = ++seq;
      replace(preview, spinner());
      try {
        const work = await ctx.api.getWork(id);
        if (mine !== seq) return;
        loaded[key] = work;
        replace(preview, workCard(work));
      } catch (e) {
        if (mine !== seq) return;
        replace(preview, h("p", { class: "form-error" }, describeError(e)));
      }
      refresh();
    };
    input.addEventListener("change", () => void load());
    input.addEventListener("paste", () => window.setTimeout(() => void load()));
    void load();
    return h(
      "div",
      { class: `merge-side merge-${key}` },
      h("h2", {}, label),
      input,
      preview,
      h(
        "a",
        { class: "small", href: hrefFor({ name: "find", query: "" }) },
        "Find a book",
      ),
    );
  };

  go.addEventListener("click", async () => {
    const k = loaded.keep;
    const d = loaded.dup;
    if (!k || !d || k.id === d.id) return;
    const ok = await confirmDialog({
      title: "Merge these books?",
      body: `“${d.title}” will be folded into “${k.title}”. Its editions and ISBNs move to the kept book, and scans and searches will find the kept book from now on. Readers who added the duplicate keep their copy. This can't be undone from here.`,
      confirm: "Merge",
      danger: true,
    });
    if (!ok) return;
    go.disabled = true;
    go.textContent = "Merging…";
    try {
      const kept = await ctx.api.mergeBooks(k.id, d.id);
      toast("Merged");
      ctx.go({ name: "edit", id: kept.id });
    } catch (e) {
      problem.textContent = describeError(e);
      problem.hidden = false;
      go.textContent = "Merge";
      refresh();
    }
  });

  return h(
    "section",
    {},
    h("header", { class: "page-head" }, h("h1", {}, "Merge duplicates")),
    h(
      "p",
      { class: "lead" },
      "Paste the id of the book to keep and of its duplicate. The duplicate's editions and ISBNs move to the kept book; readers who added the duplicate keep their copy.",
    ),
    h(
      "div",
      { class: "merge" },
      side("keep", "Book to keep", keep),
      h("div", { class: "merge-arrow", "aria-hidden": "true" }, "←"),
      side("dup", "Duplicate", duplicate),
    ),
    problem,
    h("div", { class: "form-actions" }, go),
  );
}

function editionsLine(count: number, isbns: unknown[]): string {
  const editions = `${count} ${count === 1 ? "edition" : "editions"}`;
  return isbns.length > 0
    ? editions + " · " + isbns.slice(0, 2).join(", ")
    : editions;
}

function workCard(w: CatalogWork): HTMLElement {
  const isbns = w.editions.map((e) => e.isbn13 ?? e.isbn10).filter(Boolean);
  return h(
    "div",
    { class: "work-card" },
    cover(w.coverUrl, w.title, "md"),
    h(
      "div",
      {},
      h(
        "strong",
        {},
        h("a", { href: hrefFor({ name: "edit", id: w.id }) }, w.title),
      ),
      w.authors.length > 0 &&
        h("p", { class: "muted" }, w.authors.map((a) => a.name).join(", ")),
      h("p", { class: "muted small" }, editionsLine(w.editions.length, isbns)),
      h("code", { class: "small" }, w.id),
    ),
  );
}
