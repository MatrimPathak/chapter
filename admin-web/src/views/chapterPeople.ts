import {
  AUTHOR_FIELDS,
  SERIES_FIELDS,
  authorValues,
  buildFields,
  buildSeriesFields,
  completedFrom,
  richField,
  seriesValues,
} from "../chapterForms";
import { storedDoc } from "../rich";
import { cover, h, toast } from "../dom";
import { formatSeriesNumber } from "../ids";
import { partsIn, shownEntries } from "../parts";
import { hrefFor } from "../routes";
import type {
  ChapterAuthor,
  ChapterAuthorPage,
  ChapterBookSummary,
  ChapterSeries,
  ChapterSeriesPage,
  EditionSummary,
  RichDocument,
} from "../types";
import type { ViewContext } from "./context";
import {
  copyIdButton,
  deleteSection,
  fieldsFor,
  formError,
  loadingPage,
  readValues,
  saving,
  searchList,
  showError,
  stampLine,
  rowOpener,
} from "./kit";
import { coverPreview, richEditor } from "./widgets";
import {
  authorPreview,
  inLine,
  seriesPreview,
  type PreviewBook,
  type SeriesPreviewEntry,
} from "./peoplePreview";
import { withPreview } from "./phonePreview";
import { editionChips } from "./editionChips";

// ─── Lists ───

export function authorsView(ctx: ViewContext, query: string): HTMLElement {
  return searchList({
    title: "Authors",
    lead: "Everyone who wrote a book in your catalogue. Authors are added when you name them on a book; give them a bio and photo here.",
    query,
    placeholder: "Author name or id",
    add: { label: "Add an author", route: { name: "author", id: "" } },
    route: (q) => ({ name: "authors", query: q }),
    find: (text) => ctx.api.findChapter("authors", text),
    row: (a) =>
      h(
        "li",
        { class: "result" },
        cover(a.photoUrl, a.name, "sm"),
        h(
          "div",
          { class: "result-meta" },
          h("strong", {}, a.name),
          h(
            "span",
            { class: "muted small" },
            [a.disambiguation, lifespan(a), a.bio ? "Has a bio" : "No bio yet"]
              .filter(Boolean)
              .join(" · "),
          ),
        ),
        h(
          "div",
          { class: "result-actions" },
          rowOpener(`Edit ${a.name}`, { name: "author", id: a.id }),
        ),
      ),
    empty: "No authors yet. They're added when you name them on a book.",
  });
}

export function seriesListView(ctx: ViewContext, query: string): HTMLElement {
  return searchList({
    title: "Series",
    lead: "The series in your catalogue. Series are added when you name them on a book; describe them and say whether they're complete here.",
    query,
    placeholder: "Series name or id",
    add: { label: "Add a series", route: { name: "series", id: "" } },
    route: (q) => ({ name: "seriesList", query: q }),
    find: (text) => ctx.api.findChapter("series", text),
    row: (s) =>
      h(
        "li",
        { class: "result" },
        h(
          "div",
          { class: "result-meta" },
          h("strong", {}, s.name),
          h("span", { class: "muted small" }, seriesFacts(s)),
        ),
        h(
          "div",
          { class: "result-actions" },
          rowOpener(`Edit ${s.name}`, { name: "series", id: s.id }),
        ),
      ),
    empty: "No series yet. They're added when you name them on a book.",
  });
}

// ─── Pages ───

/** An author: their details and books. [id] "" adds a new author. */
export function authorView(ctx: ViewContext, id: string): HTMLElement {
  const preview = authorPreview();
  const show = (books: PreviewBook[]) => (v: Values, bio: RichDocument) =>
    preview.update({
      name: v.name ?? "",
      birthDate: v.birthDate ?? "",
      deathDate: v.deathDate ?? "",
      photoUrl: v.photoUrl ?? "",
      photoCredit: v.photoCredit ?? "",
      bio,
      books,
    });
  if (!id)
    return withPreview(
      h(
        "section",
        {},
        h("header", { class: "page-head" }, h("h1", {}, "Add an author")),
        authorForm(ctx, null, () => undefined, undefined, show([])),
      ),
      preview,
    );
  return withPreview(
    loadingPage(
      "Author",
      () => ctx.api.getAuthorPage(id),
      (page, reload) => [
        h(
          "div",
          { class: "work-head" },
          cover(page.author.photoUrl, page.author.name, "lg"),
          h(
            "div",
            { class: "work-meta" },
            h("h2", {}, page.author.name),
            page.author.disambiguation &&
              h("p", { class: "muted" }, page.author.disambiguation),
            lifespan(page.author) &&
              h("p", { class: "muted" }, lifespan(page.author)),
            page.author.photoCredit &&
              h(
                "p",
                { class: "muted small" },
                `Photo: ${page.author.photoCredit}`,
              ),
            h(
              "p",
              { class: "id-line" },
              h("code", {}, page.author.id),
              copyIdButton(page.author.id),
            ),
            h("p", { class: "muted small" }, stampLine(page.author)),
          ),
        ),
        authorForm(
          ctx,
          page.author,
          reload,
          undefined,
          show(authorBooks(page)),
        ),
        h(
          "section",
          {},
          h("h2", { class: "section-title" }, `Books (${page.books.length})`),
          page.books.length === 0
            ? h(
                "p",
                { class: "hint" },
                "No books in your catalogue name this author yet.",
              )
            : h(
                "ul",
                { class: "result-list" },
                page.books.map((b) => bookRow(b)),
              ),
        ),
        deleteSection(ctx, {
          kind: "authors",
          id: page.author.id,
          label: "Delete this author",
          title: `Delete ${page.author.name}?`,
          body:
            page.books.length > 0
              ? "Take them off their books first: an author a book names can't be deleted."
              : "They go from your catalogue for good.",
          after: { name: "authors", query: "" },
        }),
      ],
    ),
    preview,
  );
}

/** A series: its details and books in order. [id] "" adds a new series. */
export function seriesView(ctx: ViewContext, id: string): HTMLElement {
  const preview = seriesPreview();
  const show =
    (page: ChapterSeriesPage | null) =>
    (v: Values, description: RichDocument) =>
      preview.update({
        name: v.name ?? "",
        author: page?.author ?? null,
        isCompleted: completedFrom(v.isCompleted),
        description,
        entries: page ? seriesEntries(page) : [],
        primaryCount: page?.primaryCount ?? 0,
      });
  if (!id)
    return withPreview(
      h(
        "section",
        {},
        h("header", { class: "page-head" }, h("h1", {}, "Add a series")),
        seriesForm(ctx, null, () => undefined, undefined, show(null)),
      ),
      preview,
    );
  return withPreview(
    loadingPage(
      "Series",
      () => ctx.api.getSeriesPage(id),
      (page, reload) => [
        h(
          "div",
          { class: "work-head" },
          h(
            "div",
            { class: "work-meta" },
            h("h2", {}, page.series.name),
            h("p", { class: "muted" }, seriesSummary(page)),
            h(
              "p",
              { class: "id-line" },
              h("code", {}, page.series.id),
              copyIdButton(page.series.id),
            ),
            h("p", { class: "muted small" }, stampLine(page.series)),
          ),
        ),
        seriesForm(ctx, page.series, reload, undefined, show(page)),
        h(
          "section",
          {},
          h("h2", { class: "section-title" }, "Books in order"),
          page.entries.length === 0
            ? h(
                "p",
                { class: "hint" },
                "No books in your catalogue are in this series yet.",
              )
            : h(
                "ul",
                { class: "result-list" },
                page.entries.map((e) =>
                  bookRow(
                    e.book,
                    // A part says which beside its title.
                    e.book.partOf
                      ? formatSeriesNumber(e.position)
                      : (e.positionLabel ?? formatSeriesNumber(e.position)),
                    e.isPrimary,
                    e.collectedInTitles,
                    e.editions,
                  ),
                ),
              ),
        ),
        deleteSection(ctx, {
          kind: "series",
          id: page.series.id,
          label: "Delete this series",
          title: `Delete ${page.series.name}?`,
          body:
            page.entries.length > 0
              ? "Take it off its books first: a series a book names can't be deleted."
              : "It goes from your catalogue for good.",
          after: { name: "seriesList", query: "" },
        }),
      ],
    ),
    preview,
  );
}

// ─── Forms ───

/** How a form behaves inside the book form's "add a new one" dialog. */
export interface InDialog<T> {
  /** The name typed in the picker. */
  name: string;
  /** Gets the record once it's added, instead of going to its page. */
  added: (record: T) => void;
}

export function authorForm(
  ctx: ViewContext,
  author: ChapterAuthor | null,
  saved: () => void,
  dialog?: InDialog<ChapterAuthor>,
  draft?: Draft,
): HTMLFormElement {
  const isNew = author === null;
  const initial = authorValues(author);
  const prefix = dialog ? "da" : "a";
  const { els, controls } = fieldsFor(
    AUTHOR_FIELDS,
    dialog ? { ...initial, name: dialog.name } : initial,
    prefix,
  );
  const bio = richEditor({
    id: `${prefix}-bio`,
    label: "Bio",
    initial: storedDoc(author?.bioRich, author?.bio),
  });
  const bioBefore = bio.read();
  const photo = coverPreview(
    controls.photoUrl as HTMLInputElement,
    () => "",
    undefined,
    "No photo yet",
  );
  photo.classList.add("cover-preview-round");
  const error = formError();
  const save = h(
    "button",
    { class: "btn btn-primary", type: "submit" },
    isNew ? "Add author" : "Save changes",
  );
  const form = h(
    "form",
    { class: "book-form", novalidate: true },
    !isNew &&
      h(
        "p",
        { class: "notice" },
        "A new name is shown on all of this author's books. Empty a field to clear it.",
      ),
    h(
      "fieldset",
      {},
      h("legend", {}, "The author"),
      h("div", { class: "row" }, els.name, els.disambiguation),
      h("div", { class: "row" }, els.birthDate, els.deathDate),
      h(
        "div",
        { class: "with-cover" },
        h("div", { class: "with-cover-fields" }, els.photoUrl, els.photoCredit),
        photo,
      ),
      bio.el,
    ),
    error,
    h("div", { class: "form-actions" }, save),
  );
  if (draft) followDraft(form, () => draft(readValues(controls), bio.read()));
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    event.stopPropagation();
    const built = buildFields(
      AUTHOR_FIELDS,
      readValues(controls),
      initial,
      isNew,
    );
    if (!built.ok) return showError(error, built.error, controls[built.field]);
    const bioRich = richField(bio.read(), bioBefore, isNew);
    if (bioRich !== undefined) built.fields.bioRich = bioRich;
    if (!isNew && Object.keys(built.fields).length === 0) {
      toast("Nothing changed");
      return;
    }
    await saving(save, error, async () => {
      const result = await ctx.api.saveAuthor(built.fields, author?.id);
      toast("Author saved");
      if (dialog) dialog.added(result);
      else if (isNew) ctx.go({ name: "author", id: result.id });
      else saved();
    });
  });
  return form;
}

export function seriesForm(
  ctx: ViewContext,
  series: ChapterSeries | null,
  saved: () => void,
  dialog?: InDialog<ChapterSeries>,
  draft?: Draft,
): HTMLFormElement {
  const isNew = series === null;
  const initial = seriesValues(series);
  const prefix = dialog ? "ds" : "s";
  const { els, controls } = fieldsFor(
    SERIES_FIELDS,
    dialog ? { ...initial, name: dialog.name } : initial,
    prefix,
  );
  const description = richEditor({
    id: `${prefix}-description`,
    label: "Description",
    initial: storedDoc(series?.descriptionRich, series?.description),
  });
  const descriptionBefore = description.read();
  const error = formError();
  const save = h(
    "button",
    { class: "btn btn-primary", type: "submit" },
    isNew ? "Add series" : "Save changes",
  );
  const form = h(
    "form",
    { class: "book-form", novalidate: true },
    !isNew &&
      h(
        "p",
        { class: "notice" },
        "A new name is shown on all of this series' books. Its books and their numbers are set on each book.",
      ),
    h(
      "fieldset",
      {},
      h("legend", {}, "The series"),
      els.name,
      h("div", { class: "row" }, els.isCompleted, els.plannedCount),
      description.el,
    ),
    error,
    h("div", { class: "form-actions" }, save),
  );
  if (draft)
    followDraft(form, () => draft(readValues(controls), description.read()));
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    event.stopPropagation();
    const built = buildSeriesFields(readValues(controls), initial, isNew);
    if (!built.ok) return showError(error, built.error, controls[built.field]);
    const rich = richField(description.read(), descriptionBefore, isNew);
    if (rich !== undefined) built.fields.descriptionRich = rich;
    if (!isNew && Object.keys(built.fields).length === 0) {
      toast("Nothing changed");
      return;
    }
    await saving(save, error, async () => {
      const result = await ctx.api.saveSeries(built.fields, series?.id);
      toast("Series saved");
      if (dialog) dialog.added(result);
      else if (isNew) ctx.go({ name: "series", id: result.id });
      else saved();
    });
  });
  return form;
}

// ─── Pieces ───

type Values = ReturnType<typeof readValues>;

/** Gets the form's values and its rich text, for a preview. */
type Draft = (values: Values, rich: RichDocument) => void;

/** Calls [send] now and shortly after each change to [form]. */
function followDraft(form: HTMLFormElement, send: () => void): void {
  let timer: number | undefined;
  const later = () => {
    window.clearTimeout(timer);
    timer = window.setTimeout(send, 120);
  };
  form.addEventListener("input", later);
  form.addEventListener("change", later);
  window.setTimeout(send);
}

function previewBook(b: ChapterBookSummary): PreviewBook {
  return {
    title: b.title,
    coverUrl: b.coverUrl ?? "",
    author: b.authors[0] ?? "",
    year: b.firstPublishedYear,
    pages: b.pageCount,
  };
}

function authorBooks(page: ChapterAuthorPage): PreviewBook[] {
  return page.books.map(previewBook);
}

function seriesEntries(page: ChapterSeriesPage): SeriesPreviewEntry[] {
  const entry = (e: ChapterSeriesPage["entries"][number]) => ({
    ...previewBook(e.book),
    label: e.positionLabel ?? formatSeriesNumber(e.position),
    position: e.position,
    partNumber: e.book.partNumber ?? null,
    isPrimary: e.isPrimary,
    collectedIn: e.collectedInTitles ?? [],
    editions: e.editions ?? [],
  });
  const ids = new Set(page.entries.map((e) => e.book.id));
  const shown = new Set(shownEntries(page.entries));
  return page.entries
    .filter((e) => !e.book.partOf || !ids.has(e.book.partOf))
    .map((e) => {
      const parts = partsIn(page.entries, e.book);
      return {
        ...entry(e),
        parts: parts.map(entry),
        inParts: parts.length > 0 && !shown.has(e),
        // Without both to be had there is nothing to switch to.
        both:
          e.book.editionCount !== 0 &&
          parts.some((p) => (p.book.editionCount ?? 0) > 0),
      };
    });
}

function bookRow(
  b: ChapterBookSummary,
  number?: string,
  isPrimary?: boolean,
  collectedIn?: string[],
  editions?: EditionSummary[],
): HTMLElement {
  const position =
    b.seriesPosition == null ? "" : ` #${formatSeriesNumber(b.seriesPosition)}`;
  const series =
    number === undefined && b.seriesName ? b.seriesName + position : null;
  return h(
    "li",
    { class: "result" },
    number !== undefined &&
      h(
        "span",
        { class: "series-number", "aria-label": "Number" },
        number || "–",
      ),
    cover(b.coverUrl, b.title, "sm"),
    h(
      "div",
      { class: "result-meta" },
      h("strong", {}, b.title),
      h(
        "span",
        { class: "muted small" },
        [b.authors.join(", "), b.firstPublishedYear, series]
          .filter(Boolean)
          .join(" · "),
      ),
      b.partOf
        ? h("span", { class: "tag tag-quiet" }, `Part ${b.partNumber}`)
        : isPrimary === false && h("span", { class: "tag tag-quiet" }, "Extra"),
      inLine(collectedIn) &&
        h("span", { class: "tag tag-quiet" }, inLine(collectedIn)),
      editions && editionChips(editions),
    ),
    h(
      "div",
      { class: "result-actions" },
      h(
        "a",
        {
          class: "btn btn-small btn-quiet",
          href: hrefFor({ name: "book", id: b.id }),
        },
        "Open",
      ),
    ),
  );
}

export function lifespan(a: ChapterAuthor): string {
  const born = a.birthDate?.slice(0, 4);
  const died = a.deathDate?.slice(0, 4);
  if (born && died) return `${born}–${died}`;
  if (born) return `Born ${born}`;
  if (died) return `Died ${died}`;
  return "";
}

export function completeness(s: ChapterSeries): string {
  if (s.isCompleted === true) return "Complete";
  if (s.isCompleted === false) return "Ongoing";
  return "";
}

function seriesFacts(s: ChapterSeries): string {
  return [
    completeness(s),
    s.plannedCount && `${s.plannedCount} planned`,
    s.description ? "Has a description" : "No description yet",
  ]
    .filter(Boolean)
    .join(" · ");
}

function seriesSummary(page: ChapterSeriesPage): string {
  // A part is neither: its single volume is the book that counts.
  const extras =
    page.entries.filter((e) => !e.book.partOf).length - page.primaryCount;
  return [
    page.author,
    `${page.primaryCount} ${page.primaryCount === 1 ? "book" : "books"}` +
      (page.series.plannedCount ? ` of ${page.series.plannedCount}` : ""),
    extras > 0 && `${extras} ${extras === 1 ? "extra" : "extras"}`,
    completeness(page.series),
  ]
    .filter(Boolean)
    .join(" · ");
}
