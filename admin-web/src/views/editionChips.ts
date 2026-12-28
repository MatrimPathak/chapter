import { formatLabel } from "../chapterForms";
import { cover, h } from "../dom";
import type { EditionSummary } from "../types";
import { formatDate } from "./phonePreview";

/**
 * A chip per edition; hovering or focusing one shows its cover, title,
 * ISBN or ASIN and format.
 */
export function editionChips(
  editions: EditionSummary[],
  look: "page" | "phone" = "page",
): HTMLElement | null {
  const phone = look === "phone";
  if (editions.length === 0)
    return phone
      ? null
      : h("span", { class: "muted small" }, "No editions yet");
  return h(
    "ul",
    {
      class: phone ? "edition-chips pp-edition-chips" : "edition-chips",
      "aria-label": "Editions",
    },
    editions.map((e) => {
      const card = `edition-card-${look}-${e.id}`;
      return h(
        "li",
        { class: "edition-chip-item" },
        h(
          "span",
          {
            class: phone
              ? "pp-pill pp-pill-neutral edition-chip-phone"
              : "edition-chip",
            tabindex: "0",
            "aria-describedby": card,
          },
          editionChipLabel(e),
        ),
        h(
          "div",
          {
            class: phone ? "edition-card pp-edition-card" : "edition-card",
            id: card,
            role: "tooltip",
          },
          cover(e.coverUrl, e.title, "md", isAudioFormat(e.format)),
          h(
            "div",
            { class: "edition-card-meta" },
            h("strong", {}, e.title),
            h("span", { class: "muted small" }, formatLabel(e.format)),
            editionCodes(e).map(([label, code]) =>
              h("span", { class: "small" }, `${label} `, h("code", {}, code)),
            ),
            e.publishedDate &&
              h("span", { class: "muted small" }, formatDate(e.publishedDate)),
          ),
        ),
      );
    }),
  );
}

/** "Hardcover", or "Hardcover · 2011" when the book has several. */
export function editionChipLabel(e: EditionSummary): string {
  const year = e.publishedDate?.slice(0, 4);
  return [formatLabel(e.format), year].filter(Boolean).join(" · ");
}

/** ISBN-13, else ISBN-10, then ASIN: what the card names the edition by. */
export function editionCodes(e: EditionSummary): [string, string][] {
  const codes: [string, string][] = [];
  if (e.isbn13) codes.push(["ISBN", e.isbn13]);
  else if (e.isbn10) codes.push(["ISBN", e.isbn10]);
  if (e.asin) codes.push(["ASIN", e.asin]);
  return codes;
}

function isAudioFormat(format: string): boolean {
  return format === "audiobook" || format === "audible";
}
