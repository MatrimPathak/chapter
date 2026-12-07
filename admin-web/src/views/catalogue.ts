import { cover, h } from "../dom";
import { formatSeriesNumber } from "../ids";
import type { ChapterBook } from "../types";
import type { ViewContext } from "./context";
import { rowOpener, searchList } from "./kit";

/**
 * Chapter's own books: the newest, or those matching a search (an ISBN, an ASIN, a
 * book id, or the start of words in the title, authors or series).
 */
export function catalogueView(ctx: ViewContext, query: string): HTMLElement {
  return searchList({
    title: "Your books",
    lead: "The books in Chapter's own catalogue, kept apart from the Hardcover catalog. Readers don't see them yet.",
    query,
    placeholder: "Title, author, series, ISBN, ASIN or book id",
    add: { label: "Add a book", route: { name: "add" } },
    route: (q) => ({ name: "catalogue", query: q }),
    find: (text) => ctx.api.findChapter("books", text),
    row,
    empty: "Your catalogue is empty. Add your first book.",
  });
}

function row(book: ChapterBook): HTMLElement {
  const series = book.series.find((s) => s.isPrimary) ?? book.series[0];
  const number = series?.positionLabel ?? formatSeriesNumber(series?.position);
  const isbn = book.editions.map((e) => e.isbn13 ?? e.isbn10).find(Boolean);
  const asin = book.editions.map((e) => e.asin).find(Boolean);
  const editions = book.editions.length;
  return h(
    "li",
    { class: "result" },
    cover(book.coverUrl, book.title, "sm"),
    h(
      "div",
      { class: "result-meta" },
      h("strong", {}, book.title),
      book.subtitle && h("span", { class: "muted" }, book.subtitle),
      h(
        "span",
        { class: "muted small" },
        [
          book.authors.map((a) => a.name).join(", "),
          book.firstPublishedDate?.slice(0, 4),
          series && (number ? `${series.name} #${number}` : series.name),
          isbn ? `ISBN ${isbn}` : asin && `ASIN ${asin}`,
          editions > 1 && `${editions} editions`,
        ]
          .filter(Boolean)
          .join(" · "),
      ),
    ),
    h(
      "div",
      { class: "result-actions" },
      rowOpener(`Edit ${book.title}`, { name: "book", id: book.id }),
    ),
  );
}
