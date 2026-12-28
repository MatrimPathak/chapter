import { h } from "../dom";
import { isEmptyDoc, plainText } from "../rich";
import type { EditionSummary, RichDocument } from "../types";
import { editionChips } from "./editionChips";
import {
  ICONS,
  type Part,
  expandable,
  heading,
  icon,
  monogram,
  pagesLabel,
  phoneFrame,
  phoneTop,
} from "./phonePreview";

/**
 * Phone previews of an author's and a series' pages, laid out like the
 * app's AuthorScreen and SeriesScreen (app/lib/features/catalog/
 * presentation/author_screen.dart and series_screen.dart) as a reader with
 * none of the books sees them, in this page's light or dark mode. The
 * author page takes its colours from the author's photo and the series
 * page from book 1's cover, as in the app.
 */

/** A book as these pages list it. */
export interface PreviewBook {
  title: string;
  coverUrl: string;
  author: string;
  year: number | null;
  pages: number | null;
}

export interface AuthorPreviewData {
  name: string;
  birthDate: string;
  deathDate: string;
  photoUrl: string;
  photoCredit: string;
  bio: RichDocument;
  books: PreviewBook[];
}

export interface SeriesPreviewEntry extends PreviewBook {
  /** "1", "2.5" or a label such as "0.5"; empty for none. */
  label: string;
  /** Its number in the series, for the reading order; null for none. */
  position?: number | null;
  /** On a part: which. */
  partNumber?: number | null;
  isPrimary: boolean;
  /** When it's also published in parts: those, in order. */
  parts?: SeriesPreviewEntry[];
  /** The parts are shown, as the single volume has no editions. */
  inParts?: boolean;
  /** Either version can be had. */
  both?: boolean;
  /** The titles of the books that hold this one, for "In Find Me". */
  collectedIn?: string[];
  /** Its editions: chips under it, as in the app. */
  editions?: EditionSummary[];
}

/** The book's pages, else its parts' when all are known. */
function pagesIn(e: SeriesPreviewEntry): number | null {
  if (e.pages) return e.pages;
  const parts = e.parts ?? [];
  return parts.length > 0 && parts.every((p) => p.pages)
    ? parts.reduce((sum, p) => sum + p.pages!, 0)
    : null;
}

export interface SeriesPreviewData {
  name: string;
  /** The catalogue's author for the series, if it names one. */
  author: string | null;
  isCompleted: boolean | null;
  description: RichDocument;
  entries: SeriesPreviewEntry[];
  primaryCount: number;
}

export function authorPreview(): {
  el: HTMLElement;
  update(d: AuthorPreviewData): void;
} {
  return phoneFrame<AuthorPreviewData>({
    label: "Preview of the author page in the app",
    caption:
      "As readers see it in the app. Updates as you type. Colours come from the photo, as in the app, when its host lets this page read it (Hardcover's photos don't; the app isn't affected).",
    render: (d) => authorPage(d),
    // Like the app, the photo sets the page's colours.
    tint: (d) => https(d.photoUrl),
  });
}

export function seriesPreview(year = new Date().getFullYear()): {
  el: HTMLElement;
  update(d: SeriesPreviewData): void;
} {
  return phoneFrame<SeriesPreviewData>({
    label: "Preview of the series page in the app",
    caption:
      "As readers see it before starting the series. Updates as you type. Colours come from book 1's cover, as in the app, when its host lets this page read it.",
    render: (d, open, toggle) =>
      seriesPage(d, year, !!open.about, () => toggle("about")),
    // Like the app, book 1's cover (on top of the header) sets the colours.
    tint: (d) => https(seriesFacts(d, year).main[0]?.coverUrl ?? ""),
  });
}

// ─── Author ───

function authorPage(d: AuthorPreviewData): Part[] {
  const name = d.name.trim();
  const photo = https(d.photoUrl);
  const born = d.birthDate.trim();
  const died = d.deathDate.trim();
  const dates = lifeDates(born, died);
  const initial = name ? name[0]!.toUpperCase() : "?";
  const credit = d.photoCredit.trim();
  const bio = plainText(d.bio).trim();
  return [
    phoneTop(),
    h(
      "div",
      { class: "pp-body" },
      h(
        "div",
        { class: "pp-avatar" },
        photo
          ? h("img", { src: photo, alt: "", referrerpolicy: "no-referrer" })
          : h("span", {}, initial),
      ),
      h("h1", { class: "pp-title pp-title-tight" }, name || "Unnamed"),
      dates && h("p", { class: "pp-small pp-center" }, dates),
      photo &&
        credit &&
        h("p", { class: "pp-credit pp-center" }, `Photo: ${credit}`),
      h(
        "div",
        { class: "pp-card pp-gap-lg" },
        isEmptyDoc(d.bio) || !bio
          ? h(
              "p",
              { class: "pp-text-medium pp-muted" },
              "No biography available.",
            )
          : h("p", { class: "pp-text" }, bio),
      ),
      d.books.length > 0 && [
        heading("Books"),
        h(
          "div",
          { class: "pp-list" },
          d.books.map((b) =>
            h(
              "div",
              { class: "pp-card pp-tile" },
              bookCover(b, 52),
              h(
                "div",
                { class: "pp-tile-text" },
                h("span", { class: "pp-tile-title" }, b.title),
                b.year && h("span", { class: "pp-small" }, String(b.year)),
              ),
            ),
          ),
        ),
      ],
    ),
  ];
}

// ─── Series ───

/** The header's facts, worked out from the main books as the app does. */
export function seriesFacts(d: SeriesPreviewData, year: number) {
  const main = d.entries.filter((e) => e.isPrimary);
  const books = main.length > 0 ? main : d.entries;
  const tally = new Map<string, number>();
  for (const b of books)
    if (b.author) tally.set(b.author, (tally.get(b.author) ?? 0) + 1);
  const author =
    d.author?.trim() ||
    [...tally.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] ||
    null;
  const years = books
    .map((b) => b.year)
    .filter((y): y is number => y !== null && y <= year)
    .sort((a, b) => a - b);
  const pages = books.map(pagesIn);
  const allPages = pages.length > 0 && pages.every((p) => p !== null);
  // As in the app: novellas and extras with a number go in the reading
  // order at it (a 1.5 between 1 and 2) and count as books of the series.
  const numbered = (e: SeriesPreviewEntry) => (e.position ?? -1) >= 0;
  const extras = main.length > 0 ? d.entries.filter((e) => !e.isPrimary) : [];
  const placed = extras.filter(numbered);
  const order = [...books, ...placed];
  if (placed.length > 0) {
    const at = new Map(order.map((e, i) => [e, i]));
    order.sort((a, b) => {
      const pa = a.position ?? null;
      const pb = b.position ?? null;
      const c = pa !== null && pb !== null ? pa - pb : 0;
      return c !== 0 ? c : at.get(a)! - at.get(b)!;
    });
  }
  return {
    main: books,
    order,
    extras: extras.filter((e) => !numbered(e)),
    count: (d.primaryCount > 0 ? d.primaryCount : books.length) + placed.length,
    author,
    years: yearSpan(years),
    totalPages: allPages
      ? pages.reduce<number>((sum, p) => sum + (p ?? 0), 0)
      : null,
  };
}

function seriesPage(
  d: SeriesPreviewData,
  year: number,
  aboutOpen: boolean,
  toggle: () => void,
): Part[] {
  const f = seriesFacts(d, year);
  const fanned = f.main.slice(0, 4);
  const about = plainText(d.description).trim();
  const booksLabel = `${f.count} ${f.count === 1 ? "book" : "books"}`;
  return [
    phoneTop(),
    h(
      "div",
      { class: "pp-body pp-sections" },
      h(
        "div",
        { class: "pp-card pp-series-head" },
        fanned.length > 0 && fan(fanned),
        h(
          "h1",
          { class: "pp-series-name" },
          d.name.trim() || "Untitled series",
        ),
        f.author && h("p", { class: "pp-series-by" }, `by ${f.author}`),
        h(
          "div",
          { class: "pp-pills" },
          pill(booksLabel, ICONS.books),
          d.isCompleted !== null &&
            pill(
              d.isCompleted ? "Complete" : "Ongoing",
              d.isCompleted ? ICONS.done : ICONS.ongoing,
            ),
          f.years && pill(f.years, ICONS.calendar),
          f.totalPages !== null &&
            pill(`${f.totalPages} pages in all`, ICONS.pages),
        ),
      ),
      f.main.length > 0 &&
        h(
          "div",
          { class: "pp-card" },
          h(
            "p",
            { class: "pp-text-medium" },
            "Book 1 is where the story begins.",
          ),
          h(
            "span",
            { class: "pp-btn pp-btn-primary pp-btn-wide" },
            icon(ICONS.read),
            `Start with ${(f.main[0]!.inParts ? f.main[0]!.parts![0]! : f.main[0]!).title}`,
          ),
        ),
      about &&
        h(
          "div",
          {},
          h("h2", { class: "pp-heading pp-heading-flush" }, "About the series"),
          expandable(about, aboutOpen, toggle, 5),
        ),
      h(
        "div",
        { class: "pp-section-head" },
        h("h2", { class: "pp-heading pp-heading-flush" }, "Reading order"),
        h("p", { class: "pp-small" }, booksLabel),
      ),
      f.order.flatMap((e) => versions(e, year)),
      f.extras.length > 0 && [
        h(
          "h2",
          { class: "pp-heading pp-heading-flush" },
          "Novellas and extras",
        ),
        ...f.extras.flatMap((e) => versions(e, year)),
      ],
    ),
  ];
}

/** Up to four covers fanned across the card, book 1 on top. */
function fan(books: PreviewBook[]): HTMLElement {
  const width = 318; // The card's inside: 390 less gutters and padding.
  const cover = 120;
  const shrink = 14;
  const last = books.length - 1;
  const step =
    last === 0
      ? 0
      : Math.min(
          Math.max((width - (cover - shrink * last)) / last, 0),
          cover - shrink * last,
        );
  const inset = Math.max((width - (cover + step * last)) / 2, 0);
  return h(
    "div",
    { class: "pp-fan" },
    books
      .map((b, i) => {
        const el = bookCover(b, cover - shrink * i);
        el.style.left = `${inset + step * i}px`;
        el.style.top = `${8 * i}px`;
        return el;
      })
      .reverse(),
  );
}

/** The single volume, or its parts; the link switches between them in the app. */
function versions(e: SeriesPreviewEntry, year: number): HTMLElement[] {
  if (e.inParts) return e.parts!.map((p) => seriesBook(p, year));
  const book = seriesBook(e, year);
  const n = e.parts?.length ?? 0;
  if (n === 0 || !e.both) return [book];
  return [
    book,
    h(
      "p",
      { class: "pp-link" },
      `Also published in ${n} ${n === 1 ? "part" : "parts"}`,
    ),
  ];
}

/** "In Find Me", for a book another holds; null for none. */
export function inLine(titles: string[] | undefined): string | null {
  return titles && titles.length > 0 ? `In ${titles.join(", ")}` : null;
}

function seriesBook(e: SeriesPreviewEntry, year: number): HTMLElement {
  const coming = e.year !== null && e.year > year;
  const facts = [
    e.year !== null && !coming ? String(e.year) : "",
    e.pages ? pagesLabel(e.pages) : "",
  ].filter(Boolean);
  return h(
    "div",
    { class: "pp-card pp-tile pp-tile-series" },
    bookCover(e, 76),
    h(
      "div",
      { class: "pp-tile-text" },
      e.label &&
        h(
          "span",
          { class: "pp-book-number" },
          // A novella says so beside its number, as in the app.
          e.isPrimary || e.partNumber
            ? `Book ${e.label}`
            : `Book ${e.label} · Novella or extra`,
        ),
      h("span", { class: "pp-tile-title pp-tile-title-sans" }, e.title),
      facts.length > 0 && h("span", { class: "pp-small" }, facts.join(" · ")),
      inLine(e.collectedIn) &&
        h("span", { class: "pp-small" }, inLine(e.collectedIn)),
      editionChips(e.editions ?? [], "phone"),
      coming &&
        h(
          "div",
          { class: "pp-pills" },
          pill(`Coming ${e.year}`, ICONS.clock, "highlight"),
        ),
    ),
    h("span", { class: "pp-chevron" }, icon(ICONS.chevron)),
  );
}

// ─── Pieces ───

/** As the app: both dates, or born only; a death date alone isn't shown. */
function lifeDates(born: string, died: string): string {
  if (born && died) return `${born} – ${died}`;
  return born ? `Born ${born}` : "";
}

/** "2011", or "2011–2018" for books out over several years; null for none. */
function yearSpan(sorted: number[]): string | null {
  const first = sorted[0];
  const last = sorted.at(-1);
  if (first === undefined || last === undefined) return null;
  return first === last ? String(first) : `${first}–${last}`;
}

function pill(
  label: string,
  path?: string,
  tone: "neutral" | "highlight" = "neutral",
): HTMLElement {
  return h(
    "span",
    { class: `pp-pill pp-pill-${tone}` },
    path && icon(path),
    label,
  );
}

/** The app's BookCover at [width] (2:3), or its monogram without a picture. */
function bookCover(b: PreviewBook, width: number): HTMLElement {
  const url = https(b.coverUrl);
  const el = h(
    "div",
    { class: "pp-book-cover pp-mini-cover" },
    url
      ? h("img", { src: url, alt: "", referrerpolicy: "no-referrer" })
      : monogram(b.title, b.author || undefined),
  );
  el.style.width = `${width}px`;
  el.style.height = `${width * 1.5}px`;
  el.style.setProperty("--pp-mono", `${(23.5 * width) / 176}px`);
  return el;
}

function https(url: string): string {
  const u = url.trim();
  return u.startsWith("https://") ? u : "";
}
