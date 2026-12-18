import { coverIsSquare, usesAsin } from "../chapterForms";
import { h, replace } from "../dom";
import { languageName, subtitleMatchesLanguage } from "../languages";
import { isEmptyDoc, plainText } from "../rich";
import type { RichDocument } from "../types";

/**
 * A phone-sized preview of the book's page, laid out like the app's
 * BookDetailScreen (app/lib/features/catalog/presentation/
 * book_detail_screen.dart) as a reader who hasn't added the book sees it:
 * app bar with back and the ⋮ menu, cover, title, subtitle (when it's in the book's
 * language), authors, "Book N of Series", pages and year, Buy and Add to library,
 * Add to wishlist, About this book, genre chips, In this series, About the author, then Details. Editions come last: the app
 * lists them after Add to library, for the reader to pick theirs. Sizes, type and
 * colours come from the app's design system (core/design_system), drawn at
 * the phone's real size and scaled down. Like the app, the page takes its
 * colours from the cover, and follows this page's light or dark mode.
 */

export interface PreviewEdition {
  title: string;
  subtitle: string;
  format: string;
  publisher: string;
  publishedDate: string;
  /** Audible and Kindle only. */
  asin: string;
  isbn: string;
  language: string;
  pageCount: string;
  /** Audiobook length in seconds; 0 when there's none. */
  audioSeconds: number;
  coverUrl: string;
  description: RichDocument;
  /** In another language than the book's original, with its own details. */
  translated: boolean;
  translators: string;
}

export interface PreviewData {
  title: string;
  subtitle: string;
  authors: string[];
  series: { name: string; position: string }[];
  /** The original language, which the title and description are in. */
  language: string;
  firstPublishedDate: string;
  coverUrl: string;
  description: RichDocument;
  genres: string[];
  tropes: string[];
  moods: string[];
  /** The edition the app shows first; null when there's none yet. */
  edition: PreviewEdition | null;
  /** Every edition, the one shown first at the front. */
  editions: PreviewEdition[];
  author: { name: string; photoUrl: string; bio: RichDocument } | null;
  /** The main series' books in order, this one included; shown from two. */
  seriesBooks: {
    title: string;
    coverUrl: string;
    /** "This book", "Book 2" or "Novella or extra", as the app writes it. */
    label: string;
    current: boolean;
  }[];
}

export interface PhonePreview {
  el: HTMLElement;
  update(data: PreviewData): void;
}

export function phonePreview(): PhonePreview {
  return phoneFrame<PreviewData>({
    label: "Preview of the book page in the app",
    caption:
      "As readers see it before adding the book. Updates as you type; colours come from the cover, as in the app.",
    render: (d, open, toggle) => page(d, inEdition(d), open, toggle),
    tint: (d) => coverOf(inEdition(d)),
  });
}

/** Which "Show more" texts are open, by name. */
export type Open = Record<string, boolean>;

/**
 * A phone drawn at its real size and scaled down, showing what [render]
 * makes from the latest data. [tint] gives the cover whose colours the page
 * takes, as the book page does; without it the app's own colours are used.
 */
export function phoneFrame<T>(opts: {
  label: string;
  caption: string;
  render: (data: T, open: Open, toggle: (key: string) => void) => Part[];
  tint?: (data: T) => string;
}): { el: HTMLElement; update(data: T): void } {
  const screen = h("div", { class: "phone-screen" });
  const phone = h(
    "div",
    { class: "phone", "aria-label": opts.label },
    h("div", { class: "phone-notch", "aria-hidden": "true" }),
    screen,
  );
  const el = h(
    "div",
    { class: "phone-wrap" },
    h("p", { class: "phone-caption" }, "On a phone"),
    phone,
    h("p", { class: "phone-caption small muted" }, opts.caption),
  );
  // Shown once there's something to show (not while loading, or on an error).
  el.hidden = true;
  let last: T | null = null;
  const open: Open = {};
  const draw = () => {
    if (last === null) return;
    const top = screen.scrollTop;
    replace(
      screen,
      ...opts.render(last, open, (key) => {
        open[key] = !open[key];
        draw();
      }),
    );
    screen.scrollTop = top;
    showBarTitle(screen);
  };
  screen.addEventListener("scroll", () => showBarTitle(screen));
  let tintFor = "";
  return {
    el,
    update(data) {
      el.hidden = false;
      last = data;
      draw();
      if (!opts.tint) return;
      const cover = opts.tint(data);
      if (cover === tintFor) return;
      tintFor = cover;
      void coverColours(cover).then((colours) => {
        if (cover === tintFor) paint(phone, colours);
      });
    },
  };
}

/** Like the app, the bar has the title once the big one is under it. */
function showBarTitle(screen: HTMLElement) {
  const inBar = screen.querySelector<HTMLElement>(".pp-appbar-title");
  const top = screen.querySelector(".pp-top");
  const title = screen.querySelector(".pp-title");
  if (!inBar || !top || !title) return;
  inBar.hidden =
    screen.scrollTop === 0 ||
    title.getBoundingClientRect().bottom > top.getBoundingClientRect().bottom;
}

/**
 * The phone's status bar and the app bar with its back arrow, which stay put
 * while the page scrolls. The book page's bar also has a ⋮ menu and, once
 * scrolled, [title].
 */
export function phoneTop(title?: string): HTMLElement {
  return h(
    "div",
    { class: "pp-top", "aria-hidden": "true" },
    h(
      "div",
      { class: "pp-status" },
      h("span", {}, "9:41"),
      h("span", { class: "pp-status-icons" }, "▴▴ ▮"),
    ),
    h(
      "div",
      { class: "pp-appbar" },
      icon(ICONS.back),
      title !== undefined && [
        h("span", { class: "pp-appbar-title", hidden: true }, title),
        icon(ICONS.more),
      ],
    ),
  );
}

/** The page's content with the phone preview beside it on wide screens. */
export function withPreview(
  main: HTMLElement | HTMLElement[],
  preview: { el: HTMLElement },
): HTMLElement {
  const side = h("aside", { class: "with-preview-side" }, preview.el);
  fitPhone(side);
  return h(
    "div",
    { class: "with-preview" },
    h("div", { class: "with-preview-main" }, main),
    side,
  );
}

/** The phone's drawn size with its frame (see .phone), and its captions'. */
const PHONE_WIDTH = 414;
const PHONE_HEIGHT = 868;
const CAPTIONS = 90;

/**
 * Scales the phone in [side] to fill the room beside the form, kept whole:
 * the most it can be scaled by width and by height, from half size to
 * 1.2. Only while the side column is beside the form (it's sticky then);
 * stacked under it, the stylesheet's sizes stand.
 */
export function phoneZoomFor(width: number, height: number): number {
  const zoom = Math.min(
    width / (PHONE_WIDTH + 24),
    (height - CAPTIONS) / PHONE_HEIGHT,
  );
  return Math.round(Math.max(0.5, Math.min(1.2, zoom)) * 1000) / 1000;
}

function fitPhone(side: HTMLElement): void {
  if (typeof ResizeObserver === "undefined") return;
  const fit = () => {
    const style = getComputedStyle(side);
    if (style.position !== "sticky") {
      side.style.removeProperty("--phone-zoom");
      return;
    }
    const padding =
      parseFloat(style.paddingTop) + parseFloat(style.paddingBottom);
    side.style.setProperty(
      "--phone-zoom",
      String(phoneZoomFor(side.clientWidth, side.clientHeight - padding)),
    );
  };
  new ResizeObserver(fit).observe(side);
}

// ─── The page ───

/** [d] with the shown edition's own details when it's a translation. */
function inEdition(d: PreviewData): PreviewData {
  const e = d.edition;
  if (!e?.translated) return d;
  return {
    ...d,
    title: e.title.trim() || d.title,
    subtitle: e.subtitle,
    description: e.description,
    coverUrl: e.coverUrl.trim() || d.coverUrl,
  };
}

/** The app shows the book's cover, else the first edition's (as saved). */
function coverOf(d: PreviewData): string {
  const url = d.coverUrl.trim() || d.edition?.coverUrl.trim() || "";
  return url.startsWith("https://") ? url : "";
}

export type Part = HTMLElement | SVGElement | false | "" | null | undefined;

function page(
  original: PreviewData,
  d: PreviewData,
  open: Open,
  toggle: (key: string) => void,
): Part[] {
  const e = d.edition;
  const title = d.title.trim() || "Untitled";
  const cover = coverOf(d);
  const { published, pages, facts } = bookFacts(d);
  const main = d.series[0];
  const about = plainText(d.description).trim();
  const subtitle = shownSubtitle(d);

  return [
    phoneTop(title),
    h(
      "div",
      { class: "pp-body" },
      h(
        "div",
        {
          class: coverIsSquare(d.editions, d.coverUrl, e?.format, cover)
            ? "pp-cover pp-cover-square"
            : "pp-cover",
        },
        cover
          ? h("img", { src: cover, alt: "", referrerpolicy: "no-referrer" })
          : monogram(title, d.authors[0]),
      ),
      h("h1", { class: "pp-title" }, title),
      subtitle && h("p", { class: "pp-subtitle" }, subtitle),
      d.authors.length > 0 &&
        h(
          "div",
          { class: "pp-authors" },
          d.authors.map((a) => h("span", { class: "pp-link" }, a)),
        ),
      main &&
        h(
          "div",
          { class: "pp-series" },
          h("span", { class: "pp-link pp-link-muted" }, seriesLine(main)),
        ),
      h("p", { class: "pp-facts" }, facts.join(" · ")),
      h(
        "div",
        { class: "pp-row pp-actions" },
        h(
          "span",
          { class: "pp-btn pp-btn-secondary" },
          icon(ICONS.store),
          "Buy",
        ),
        h(
          "span",
          { class: "pp-btn pp-btn-primary" },
          icon(ICONS.add),
          "Add to library",
        ),
      ),
      h(
        "div",
        { class: "pp-row" },
        h(
          "span",
          { class: "pp-btn pp-btn-text" },
          icon(ICONS.bag),
          "Add to wishlist",
        ),
      ),
      about && [
        heading("About this book"),
        h(
          "div",
          { class: "pp-card" },
          expandable(about, !!open.about, () => toggle("about")),
        ),
      ],
      d.genres.length > 0 &&
        h(
          "div",
          { class: "pp-chips" },
          d.genres.map((g) => h("span", { class: "pp-chip" }, g)),
        ),
      d.seriesBooks.length >= 2 && [
        heading("In this series"),
        h("div", { class: "pp-shelf" }, d.seriesBooks.map(shelfBook)),
      ],
      d.author && [
        heading("About the author"),
        authorCard(d.author, !!open.bio, () => toggle("bio")),
      ],
      heading("Details"),
      h(
        "div",
        { class: "pp-card" },
        fact("Publisher", e?.publisher.trim()),
        fact("Published", published ? formatDate(published) : ""),
        fact("Pages", pages > 0 ? String(pages) : ""),
        fact("Length", e?.audioSeconds ? clockLength(e.audioSeconds) : ""),
        fact("ASIN", e?.asin.trim().toUpperCase()),
        fact("ISBN", e?.isbn.replace(/[\s-]/g, "")),
        fact("Format", e ? formatName(e.format) : ""),
        fact("Language", languageName(e?.language.trim() ?? "")),
        e?.translated && [
          fact("Translated by", e.translators.trim()),
          fact("Original title", original.title.trim()),
          fact("Original language", languageName(original.language)),
        ],
      ),
      d.editions.length > 0 && [
        heading("Editions"),
        h(
          "p",
          { class: "pp-text-medium pp-editions-note" },
          "Readers pick theirs after tapping Add to library.",
        ),
        h(
          "div",
          { class: "pp-shelf pp-editions" },
          d.editions.map((x) => editionCard(x, title, cover, d)),
        ),
      ],
    ),
  ];
}

/** When it came out, and the line of facts under the title. */
function bookFacts(d: PreviewData): {
  published: string | undefined;
  pages: number;
  facts: string[];
} {
  const e = d.edition;
  const published = [e?.publishedDate, d.firstPublishedDate]
    .map((x) => x?.trim() ?? "")
    .find(usableDate);
  const year = [d.firstPublishedDate, published]
    .map((x) => startYear(x ?? ""))
    .find((y) => y !== null);
  const pages = Number.parseInt(e?.pageCount ?? "", 10);
  const facts = [
    pages > 0 ? pagesLabel(pages) : "",
    year ? String(year) : "",
  ].filter(Boolean);
  return { published, pages, facts };
}

/** Like the app: the subtitle only in the book's language. */
function shownSubtitle(d: PreviewData): string {
  const e = d.edition;
  const text = d.subtitle.trim() || e?.subtitle.trim() || "";
  return text && subtitleMatchesLanguage(text, e?.language) ? text : "";
}

function seriesLine(main: { name: string; position: string }): string {
  const position = main.position.trim();
  return position ? `Book ${position} of ${main.name}` : `Part of ${main.name}`;
}

function shelfBook(b: PreviewData["seriesBooks"][number]): HTMLElement {
  const url = b.coverUrl.trim();
  return h(
    "div",
    { class: `pp-book${b.current ? " pp-book-current" : ""}` },
    h(
      "div",
      { class: "pp-book-cover" },
      url.startsWith("https://")
        ? h("img", { src: url, alt: "", referrerpolicy: "no-referrer" })
        : monogram(b.title, b.label),
    ),
    h("span", { class: "pp-book-title" }, b.title),
    h("span", { class: "pp-book-label" }, b.label),
  );
}

/** An edition as the app's Add to library sheet shows it. */
function editionCard(
  e: PreviewEdition,
  bookTitle: string,
  bookCover: string,
  d: PreviewData,
): HTMLElement {
  const own = e.coverUrl.trim();
  const url = own.startsWith("https://") ? own : bookCover;
  const square = coverIsSquare(d.editions, d.coverUrl, e.format, url);
  const name = [formatName(e.format) || "Edition", e.publisher.trim()]
    .filter(Boolean)
    .join(" · ");
  const pages = Number.parseInt(e.pageCount, 10);
  const length = [
    pages > 0 ? pagesLabel(pages) : "",
    e.audioSeconds > 0 ? clockLength(e.audioSeconds) : "",
  ]
    .filter(Boolean)
    .join(" · ");
  return h(
    "div",
    { class: "pp-edition" },
    h(
      "div",
      { class: square ? "pp-book-cover pp-cover-square" : "pp-book-cover" },
      url
        ? h("img", { src: url, alt: "", referrerpolicy: "no-referrer" })
        : monogram(bookTitle, undefined),
    ),
    h("span", { class: "pp-book-title" }, name),
    length && h("span", { class: "pp-book-label" }, length),
    h(
      "span",
      { class: "pp-edition-isbn" },
      e.asin.trim().toUpperCase() ||
        e.isbn.replace(/[\s-]/g, "") ||
        (usesAsin(e.format) ? "No ASIN" : "No ISBN"),
    ),
  );
}

function authorCard(
  author: NonNullable<PreviewData["author"]>,
  bioOpen: boolean,
  toggle: () => void,
): HTMLElement {
  const photo = author.photoUrl.startsWith("https://") ? author.photoUrl : "";
  return h(
    "div",
    { class: "pp-card" },
    h(
      "div",
      { class: "pp-author-head" },
      h(
        "div",
        { class: "pp-avatar pp-avatar-sm" },
        photo
          ? h("img", { src: photo, alt: "", referrerpolicy: "no-referrer" })
          : h("span", {}, author.name.trim().charAt(0).toUpperCase() || "?"),
      ),
      h("p", { class: "pp-author-name" }, author.name),
      h("span", { class: "pp-btn pp-btn-text pp-btn-inline" }, "View author"),
    ),
    isEmptyDoc(author.bio)
      ? h("p", { class: "pp-text-medium" }, "No biography available.")
      : expandable(plainText(author.bio).trim(), bioOpen, toggle),
  );
}

export function heading(text: string): HTMLElement {
  return h("h2", { class: "pp-heading" }, text);
}

function fact(label: string, value: string | null | undefined): Part {
  if (!value) return null;
  return h(
    "div",
    { class: "pp-fact" },
    h("span", { class: "pp-fact-label" }, label),
    h("span", { class: "pp-fact-value" }, value),
  );
}

/**
 * Long text shows six lines (or [lines]: 5) and Show more, like the app's.
 */
export function expandable(
  text: string,
  open: boolean,
  toggle: () => void,
  lines: 5 | 6 = 6,
): HTMLElement {
  const long = text.length > lines * 60;
  const clamp = lines === 6 ? " pp-clamp" : " pp-clamp pp-clamp-5";
  return h(
    "div",
    {},
    h("p", { class: `pp-text${long && !open ? clamp : ""}` }, text),
    long &&
      h(
        "button",
        {
          class: "pp-btn pp-btn-text pp-btn-inline",
          type: "button",
          onclick: toggle,
        },
        open ? "Show less" : "Show more",
      ),
  );
}

/** The app's cover when there's no picture: the title on a quiet colour. */
export function monogram(
  title: string,
  author: string | undefined,
): HTMLElement {
  let hash = 0;
  // Math.imul keeps the hash within 32 bits.
  for (const c of title) hash = Math.imul(hash, 31) + c.codePointAt(0)!;
  return h(
    "div",
    { class: `pp-monogram pp-monogram-${Math.abs(hash) % 5}` },
    h("span", { class: "pp-monogram-title" }, title),
    author && h("span", { class: "pp-monogram-author" }, author),
  );
}

// ─── Formatting, as the app does it ───

/** "1 page" or "330 pages". */
export function pagesLabel(n: number): string {
  return `${n} ${n === 1 ? "page" : "pages"}`;
}

/** "10:05:00", as the app writes an audiobook's length. */
function clockLength(seconds: number): string {
  const two = (n: number) => String(n).padStart(2, "0");
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  const rest = two(Math.floor(seconds % 60));
  return hours > 0 ? `${hours}:${two(minutes)}:${rest}` : `${minutes}:${rest}`;
}

const FORMATS: Record<string, string> = {
  paperback: "Paperback",
  hardcover: "Hardcover",
  massMarket: "Mass market paperback",
  ebook: "Ebook",
  kindle: "Kindle",
  epub: "EPUB",
  audiobook: "Audiobook",
  audible: "Audible",
};

function formatName(format: string): string {
  if (!format || format === "other") return "";
  return FORMATS[format] ?? "Edition";
}

const DATE = /^(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?/;
const MONTHS = [
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "May",
  "Jun",
  "Jul",
  "Aug",
  "Sep",
  "Oct",
  "Nov",
  "Dec",
];

function usableDate(raw: string): boolean {
  if (!raw) return false;
  const year = /^\d{4}/.exec(raw);
  return !year || Number(year[0]) >= 1450;
}

export function startYear(raw: string): number | null {
  const m = DATE.exec(raw.trim());
  return m && Number(m[1]) >= 1450 ? Number(m[1]) : null;
}

/** "12 Mar 2016", "Mar 2016" or "2016"; other text as given. */
export function formatDate(raw: string): string {
  const m = /^(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?$/.exec(raw.trim());
  if (!m) return raw.trim();
  const [, y, mo, d] = m;
  const month = mo ? MONTHS[Number(mo) - 1] : undefined;
  if (mo && !month) return raw.trim();
  if (!month) return y!;
  return d ? `${Number(d)} ${month} ${y}` : `${month} ${y}`;
}

// ─── Icons (Material Symbols' paths, as the app uses) ───

export const ICONS = {
  back: "M20 11H7.83l5.59-5.59L12 4l-8 8 8 8 1.41-1.41L7.83 13H20v-2z",
  add: "M19 13h-6v6h-2v-6H5v-2h6V5h2v6h6v2z",
  store:
    "M21.9 8.89l-1.05-4.37c-.22-.9-1-1.52-1.91-1.52H5.05c-.9 0-1.69.63-1.9 1.52L2.1 8.89c-.24 1.02-.02 2.06.62 2.88.08.11.19.19.28.29V19c0 1.1.9 2 2 2h14c1.1 0 2-.9 2-2v-6.94c.09-.09.2-.18.28-.28.64-.82.87-1.87.62-2.89zM18.91 4.99l1.05 4.37c.1.42.01.84-.25 1.17-.14.18-.44.47-.94.47-.61 0-1.14-.49-1.21-1.14L16.98 5l1.93-.01zM13 5h1.96l.54 4.52c.05.39-.07.78-.33 1.07-.22.26-.54.41-.95.41-.67 0-1.22-.59-1.22-1.31V5zM8.49 9.52L9.04 5H11v4.69c0 .72-.55 1.31-1.29 1.31-.34 0-.65-.15-.89-.41-.25-.29-.37-.68-.33-1.07zm-4.45-.16L5.05 5h1.97l-.58 4.86c-.08.65-.6 1.14-1.21 1.14-.49 0-.8-.29-.93-.47-.27-.32-.36-.75-.26-1.17zM5 19v-6.03c.08.01.15.03.23.03.87 0 1.66-.36 2.24-.95.6.6 1.4.95 2.31.95.87 0 1.65-.36 2.23-.93.59.57 1.39.93 2.29.93.84 0 1.64-.35 2.24-.95.58.59 1.37.95 2.24.95.08 0 .15-.02.23-.03V19H5z",
  bag: "M18 6h-2c0-2.21-1.79-4-4-4S8 3.79 8 6H6c-1.1 0-2 .9-2 2v12c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V8c0-1.1-.9-2-2-2zm-6-2c1.1 0 2 .9 2 2h-4c0-1.1.9-2 2-2zm6 16H6V8h2v2c0 .55.45 1 1 1s1-.45 1-1V8h4v2c0 .55.45 1 1 1s1-.45 1-1V8h2v12z",
  more: "M12 8c1.1 0 2-.9 2-2s-.9-2-2-2-2 .9-2 2 .9 2 2 2zm0 2c-1.1 0-2 .9-2 2s.9 2 2 2 2-.9 2-2-.9-2-2-2zm0 6c-1.1 0-2 .9-2 2s.9 2 2 2 2-.9 2-2-.9-2-2-2z",
  chevron: "M10 6 8.59 7.41 13.17 12l-4.58 4.59L10 18l6-6z",
  books:
    "M4 6H2v14c0 1.1.9 2 2 2h14v-2H4V6zm16-4H8c-1.1 0-2 .9-2 2v12c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V4c0-1.1-.9-2-2-2zm0 14H8V4h4v8l2.5-1.5L17 12V4h3v12z",
  done: "M16.59 7.58 10 14.17l-3.59-3.58L5 12l5 5 8-8zM12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm0 18c-4.42 0-8-3.58-8-8s3.58-8 8-8 8 3.58 8 8-3.58 8-8 8z",
  ongoing:
    "M12 6v3l4-4-4-4v3c-4.42 0-8 3.58-8 8 0 1.57.46 3.03 1.24 4.26L6.7 14.8c-.45-.83-.7-1.79-.7-2.8 0-3.31 2.69-6 6-6zm6.76 1.74L17.3 9.2c.44.84.7 1.79.7 2.8 0 3.31-2.69 6-6 6v-3l-4 4 4 4v-3c4.42 0 8-3.58 8-8 0-1.57-.46-3.03-1.24-4.26z",
  calendar:
    "M20 3h-1V1h-2v2H7V1H5v2H4c-1.1 0-2 .9-2 2v16c0 1.1.9 2 2 2h16c1.1 0 2-.9 2-2V5c0-1.1-.9-2-2-2zm0 18H4V10h16v11zm0-13H4V5h16v3z",
  pages:
    "M21 5c-1.11-.35-2.33-.5-3.5-.5-1.95 0-4.05.4-5.5 1.5-1.45-1.1-3.55-1.5-5.5-1.5S2.45 4.9 1 6v14.65c0 .25.25.5.5.5.1 0 .15-.05.25-.05C3.1 20.45 5.05 20 6.5 20c1.95 0 4.05.4 5.5 1.5 1.35-.85 3.8-1.5 5.5-1.5 1.65 0 3.35.3 4.75 1.05.1.05.15.05.25.05.25 0 .5-.25.5-.5V6c-.6-.45-1.25-.75-2-1zm0 13.5c-1.1-.35-2.3-.5-3.5-.5-1.7 0-4.15.65-5.5 1.5V8c1.35-.85 3.8-1.5 5.5-1.5 1.2 0 2.4.15 3.5.5v11.5z",
  read: "M19 1l-5 5v11l5-4.5V1zM1 6v14.65c0 .25.25.5.5.5.1 0 .15-.05.25-.05C3.1 20.45 5.05 20 6.5 20c1.95 0 4.05.4 5.5 1.5V6c-1.45-1.1-3.55-1.5-5.5-1.5S2.45 4.9 1 6zm22 13.5V6c-.6-.45-1.25-.75-2-1v13.5c-1.1-.35-2.3-.5-3.5-.5-1.7 0-4.15.65-5.5 1.5v2c1.35-.85 3.8-1.5 5.5-1.5 1.65 0 3.35.3 4.75 1.05.1.05.15.05.25.05.25 0 .5-.25.5-.5v-1.1z",
  clock:
    "M11.99 2C6.47 2 2 6.48 2 12s4.47 10 9.99 10C17.52 22 22 17.52 22 12S17.52 2 11.99 2zM12 20c-4.42 0-8-3.58-8-8s3.58-8 8-8 8 3.58 8 8-3.58 8-8 8zm.5-13H11v6l5.25 3.15.75-1.23-4.5-2.67z",
};

export function icon(path: string): SVGElement {
  const ns = "http://www.w3.org/2000/svg";
  const svg = document.createElementNS(ns, "svg");
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("aria-hidden", "true");
  svg.setAttribute("class", "pp-icon");
  const p = document.createElementNS(ns, "path");
  p.setAttribute("d", path);
  svg.appendChild(p);
  return svg;
}

// ─── Colours from the cover ───

/** The page's colours for light and dark mode, as CSS values. */
type Colours = { light: Record<string, string>; dark: Record<string, string> };

const KEYS = [
  "paper",
  "card",
  "ink",
  "muted",
  "line",
  "accent",
  "on-accent",
  "fill",
  "chip",
  "accent-soft",
  "highlight",
  "highlight-soft",
  "on-highlight-soft",
];

/** Sets (or clears, for no colours) the cover's colours on the phone. */
function paint(phone: HTMLElement, colours: Colours | null): void {
  for (const mode of ["light", "dark"] as const)
    for (const key of KEYS) {
      const name = `--pp${mode[0]}-${key}`;
      const value = colours?.[mode][key];
      if (value) phone.style.setProperty(name, value);
      else phone.style.removeProperty(name);
    }
}

const coverCache = new Map<string, Promise<Colours | null>>();

/**
 * The app asks Material for a colour scheme close to the cover's main
 * colour (ColorScheme.fromImageProvider, fidelity). This picks the cover's
 * main colour the same way, roughly: the most common strong hue, and builds
 * the same roles from it at the tones Material uses. Null when the cover
 * can't be read (no picture, or its server doesn't allow reading it): the
 * app's own colours then, as in the app until a cover's colours are ready.
 */
function coverColours(url: string): Promise<Colours | null> {
  if (!url) return Promise.resolve(null);
  let found = coverCache.get(url);
  if (!found) {
    found = mainColour(url).then((rgb) => (rgb ? coloursFrom(rgb) : null));
    coverCache.set(url, found);
  }
  return found;
}

/**
 * Reads the cover. The browser may answer from the copy the page's own
 * <img> loaded, which can't be read, so a failure is tried once more at a
 * separate address.
 */
async function mainColour(
  url: string,
): Promise<[number, number, number] | null> {
  const first = await readCover(url);
  if (first !== undefined) return first;
  const again = new URL(url);
  again.searchParams.set("chapter-colours", "1");
  return (await readCover(again.toString())) ?? null;
}

/** The main colour, null if there's none, undefined if unreadable. */
function readCover(
  url: string,
): Promise<[number, number, number] | null | undefined> {
  return new Promise((resolve) => {
    if (typeof Image === "undefined") return resolve(null);
    const img = new Image();
    img.crossOrigin = "anonymous";
    img.referrerPolicy = "no-referrer";
    const timer = setTimeout(() => resolve(null), 8000);
    img.onerror = () => {
      clearTimeout(timer);
      resolve(undefined);
    };
    img.onload = () => {
      clearTimeout(timer);
      try {
        const canvas = document.createElement("canvas");
        canvas.width = 40;
        canvas.height = 60;
        const g = canvas.getContext("2d");
        if (!g) return resolve(null);
        g.drawImage(img, 0, 0, 40, 60);
        resolve(dominant(g.getImageData(0, 0, 40, 60).data));
      } catch {
        // The cover's server doesn't allow reading the picture.
        resolve(undefined);
      }
    };
    img.src = url;
  });
}

/** The most common strong hue, averaged; else the average colour. */
export function dominant(
  px: ArrayLike<number>,
): [number, number, number] | null {
  const bins = Array.from({ length: 24 }, () => ({ w: 0, r: 0, g: 0, b: 0 }));
  const all = { n: 0, r: 0, g: 0, b: 0 };
  for (let i = 0; i + 3 < px.length; i += 4) {
    if (px[i + 3]! < 128) continue;
    const [r, g, b] = [px[i]!, px[i + 1]!, px[i + 2]!];
    all.n++;
    all.r += r;
    all.g += g;
    all.b += b;
    const [hue, s, l] = hsl(r, g, b);
    if (s < 0.25 || l < 0.12 || l > 0.9) continue;
    const bin = bins[Math.floor(hue / 15) % 24]!;
    const w = s * (1 - Math.abs(l - 0.5));
    bin.w += w;
    bin.r += r * w;
    bin.g += g * w;
    bin.b += b * w;
  }
  if (all.n === 0) return null;
  const best = bins.reduce((a, b) => (b.w > a.w ? b : a), bins[0]!);
  // A cover with hardly any colour keeps its overall tone.
  if (best.w < all.n * 0.03)
    return [all.r / all.n, all.g / all.n, all.b / all.n];
  return [best.r / best.w, best.g / best.w, best.b / best.w];
}

function hsl(r: number, g: number, b: number): [number, number, number] {
  r /= 255;
  g /= 255;
  b /= 255;
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const l = (max + min) / 2;
  if (max === min) return [0, 0, l];
  const d = max - min;
  const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
  let hue = (r - g) / d + 4;
  if (max === r) hue = (g - b) / d + (g < b ? 6 : 0);
  else if (max === g) hue = (b - r) / d + 2;
  return [hue * 60, s, l];
}

const css = (hue: number, s: number, l: number) =>
  `hsl(${hue.toFixed(0)} ${(s * 100).toFixed(0)}% ${(l * 100).toFixed(0)}%)`;

/** Material's roles at their tones, from one colour (see ChapterColors.fromScheme). */
export function coloursFrom([r, g, b]: [number, number, number]): Colours {
  const [hue, s] = hsl(r, g, b);
  const strong = Math.min(s, 0.6);
  const neutral = Math.min(s * 0.25, 0.1);
  // Material's tertiary (the app's highlight) sits about a sixth of the way
  // round the colour wheel from the main colour.
  const third = (hue + 60) % 360;
  const soft = Math.min(s, 0.45);
  return {
    light: {
      paper: css(hue, neutral, 0.98),
      card: css(hue, neutral, 1),
      ink: css(hue, neutral, 0.11),
      muted: css(hue, neutral * 1.5, 0.3),
      line: css(hue, neutral * 1.5, 0.8),
      accent: css(hue, strong, 0.32),
      "on-accent": "#ffffff",
      fill: css(hue, neutral, 0.9),
      chip: css(hue, neutral, 1),
      "accent-soft": css(hue, strong * 0.6, 0.85),
      highlight: css(third, soft, 0.4),
      "highlight-soft": css(third, soft, 0.9),
      "on-highlight-soft": css(third, soft, 0.25),
    },
    dark: {
      paper: css(hue, neutral, 0.06),
      card: css(hue, neutral, 0.1),
      ink: css(hue, neutral, 0.9),
      muted: css(hue, neutral * 1.5, 0.8),
      line: css(hue, neutral * 1.5, 0.3),
      accent: css(hue, strong, 0.8),
      "on-accent": css(hue, strong, 0.2),
      fill: css(hue, neutral, 0.22),
      chip: css(hue, neutral, 0.04),
      "accent-soft": css(hue, strong * 0.5, 0.25),
      highlight: css(third, soft, 0.8),
      "highlight-soft": css(third, soft, 0.3),
      "on-highlight-soft": css(third, soft, 0.9),
    },
  };
}
