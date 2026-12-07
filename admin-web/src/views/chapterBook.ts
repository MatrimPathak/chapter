import {
  BOOK_FIELDS,
  CONTRIBUTOR_FIELDS,
  EDITION_FIELDS,
  bookValues,
  buildAuthors,
  buildEdition,
  buildFields,
  buildSeries,
  editionValues,
  formatDuration,
  formatLabel,
  isTranslation,
  languageLabel,
  richField,
  sameList,
  seriesRows,
  type SeriesRow,
  type Values,
} from "../chapterForms";
import { confirmDialog, cover, h, replace, toast } from "../dom";
import { formatSeriesNumber } from "../ids";
import { isEmptyDoc, plainText, storedDoc } from "../rich";
import { hrefFor } from "../routes";
import type {
  ChapterAuthor,
  ChapterBook,
  ChapterEdition,
  ChapterSeries,
  ChapterSeriesPage,
  RichDocument,
} from "../types";
import {
  authorForm,
  completeness,
  lifespan,
  seriesForm,
} from "./chapterPeople";
import type { ViewContext } from "./context";
import {
  copyIdButton,
  deleteSection,
  fieldsFor,
  formError,
  loadingPage,
  readValues,
  saving,
  showError,
  stampLine,
  type Control,
  rowOpener,
  trashButton,
} from "./kit";
import {
  phonePreview,
  withPreview,
  type PhonePreview,
  type PreviewData,
  type PreviewEdition,
} from "./phonePreview";
import {
  coverPreview,
  formDialog,
  pillInput,
  recordPicker,
  richEditor,
  type Picked,
  type Picker,
} from "./widgets";

const MAX_SERIES = 5;
const MAX_DRAFT_EDITIONS = 20;

/** Add a book to Chapter's own catalogue. */
export function chapterAddView(ctx: ViewContext): HTMLElement {
  const preview = phonePreview();
  // The phone sits beside the page's heading too, so it's in view (and
  // sticky) from the top of the page.
  return withPreview(
    h(
      "section",
      {},
      h("header", { class: "page-head" }, h("h1", {}, "Add a book")),
      h(
        "p",
        { class: "lead" },
        "Put a book in Chapter's own catalogue, kept apart from the Hardcover catalog, so an ISBN Hardcover already has is fine. Readers don't see your catalogue yet.",
      ),
      bookForm(ctx, null, () => undefined, preview),
    ),
    preview,
  );
}

/** A book of Chapter's catalogue: its details, series and editions. */
export function chapterBookView(ctx: ViewContext, id: string): HTMLElement {
  const preview = phonePreview();
  return withPreview(
    loadingPage(
      "Edit your book",
      () => ctx.api.getChapterBook(id),
      (book, reload) => [
        bookHeader(book),
        h(
          "div",
          { class: "stack" },
          bookForm(ctx, book, reload, preview),
          editionsSection(ctx, book, reload),
          deleteSection(ctx, {
            kind: "books",
            id: book.id,
            label: "Delete this book",
            title: `Delete “${book.title}”?`,
            body: "It goes from your catalogue for good, with its editions; their ISBNs become free. Its authors and series stay.",
            after: { name: "catalogue", query: "" },
          }),
        ),
      ],
    ),
    preview,
  );
}

function bookHeader(book: ChapterBook): HTMLElement {
  const series = book.series.map((s) => {
    const n = formatSeriesNumber(s.position);
    const text = n ? `${s.name} #${n}` : s.name;
    return s.seriesId
      ? h("a", { href: hrefFor({ name: "series", id: s.seriesId }) }, text)
      : h("span", {}, text);
  });
  const tropes = book.tropes ?? [];
  const moods = book.moods ?? [];
  return h(
    "div",
    { class: "work-head" },
    cover(book.coverUrl, book.title, "lg"),
    h(
      "div",
      { class: "work-meta" },
      h("h2", {}, book.title),
      book.authors.length > 0 &&
        h(
          "p",
          { class: "muted" },
          joined(
            book.authors.map((a) =>
              a.id
                ? h(
                    "a",
                    { href: hrefFor({ name: "author", id: a.id }) },
                    a.name,
                  )
                : h("span", {}, a.name),
            ),
          ),
        ),
      series.length > 0 && h("p", { class: "small" }, joined(series)),
      book.genres.length + tropes.length + moods.length > 0 &&
        h(
          "p",
          { class: "pills" },
          book.genres.map((g) => h("span", { class: "tag" }, g)),
          tropes.map((t) => h("span", { class: "tag tag-quiet" }, t)),
          moods.map((m) => h("span", { class: "tag tag-quiet" }, m)),
        ),
      h(
        "p",
        { class: "id-line" },
        h("code", {}, book.id),
        copyIdButton(book.id),
      ),
      h("p", { class: "muted small" }, stampLine(book)),
    ),
  );
}

/** [nodes] separated by ", ". */
function joined(nodes: HTMLElement[]): (HTMLElement | string)[] {
  return nodes.flatMap((n, i) => (i === 0 ? [n] : [", ", n]));
}

// ─── Finding and adding authors and series ───

function authorPick(a: ChapterAuthor): Picked {
  return {
    id: a.id,
    name: a.name,
    detail: a.disambiguation || lifespan(a) || null,
  };
}

function seriesPick(s: ChapterSeries): Picked {
  return { id: s.id, name: s.name, detail: completeness(s) || null };
}

/**
 * Authors seen while filling in the form, for the preview's About the
 * author: those found in the picker, added in the dialog, or loaded.
 */
type AuthorCache = Map<string, ChapterAuthor>;

function authorPicker(
  ctx: ViewContext,
  initial: Picked[],
  seen: AuthorCache,
  touch: () => void,
): Picker {
  return recordPicker({
    id: "b-authors",
    label: "Authors",
    noun: "author",
    multiple: true,
    initial,
    placeholder: "Type an author's name",
    hint: "Pick from the list as you type. Not there? Choose “Add … as a new author”.",
    find: async (text) => {
      const found = await ctx.api.findChapter("authors", text);
      for (const a of found) seen.set(a.id, a);
      return found.map(authorPick);
    },
    create: async (name) => {
      const added = await formDialog<ChapterAuthor>("Add an author", (done) =>
        authorForm(ctx, null, () => undefined, { name, added: done }),
      );
      if (!added) return null;
      seen.set(added.id, added);
      return authorPick(added);
    },
    onChange: touch,
  });
}

function seriesPicker(
  ctx: ViewContext,
  n: number,
  initial: Picked[],
  touch: () => void,
): Picker {
  return recordPicker({
    id: `b-series-${n}`,
    label: "Series",
    hideLabel: true,
    noun: "series",
    multiple: false,
    initial,
    placeholder: "Type a series name",
    find: async (text) =>
      (await ctx.api.findChapter("series", text)).map(seriesPick),
    create: async (name) => {
      const added = await formDialog<ChapterSeries>("Add a series", (done) =>
        seriesForm(ctx, null, () => undefined, { name, added: done }),
      );
      return added ? seriesPick(added) : null;
    },
    onChange: touch,
  });
}

type SeriesBook = PreviewData["seriesBooks"][number] & {
  position: number | null;
};

/** The series' other books with this one at its place (unnumbered: last). */
export function withThisBook(
  others: SeriesBook[],
  me: SeriesBook,
): SeriesBook[] {
  const at =
    me.position === null
      ? -1
      : others.findIndex(
          (o) => o.position !== null && o.position > me.position!,
        );
  const list = [...others];
  list.splice(at === -1 ? list.length : at, 0, me);
  return list;
}

// ─── The book form ───

/** The book's details; [book] null to add one (with its editions). */
function bookForm(
  ctx: ViewContext,
  book: ChapterBook | null,
  saved: () => void,
  preview: PhonePreview,
): HTMLFormElement {
  const isNew = book === null;
  const initial = bookValues(book);
  const { els, controls } = fieldsFor(BOOK_FIELDS, initial, "b");
  const error = formError();

  let timer: number | undefined;
  const touch = () => {
    window.clearTimeout(timer);
    timer = window.setTimeout(refreshPreview, 120);
  };

  const seen: AuthorCache = new Map();
  const initialAuthors: Picked[] = (book?.authors ?? [])
    .filter((a) => a.id)
    .map((a) => ({ id: a.id!, name: a.name }));
  const authors = authorPicker(ctx, initialAuthors, seen, touch);
  // The first author's bio, for the preview.
  if (initialAuthors[0])
    ctx.api
      .getAuthorPage(initialAuthors[0].id)
      .then((page) => {
        if (page?.author?.id) seen.set(page.author.id, page.author);
        touch();
      })
      // Only the preview's About the author needs it.
      .catch(() => undefined);

  const series = seriesEditor(ctx, seriesRows(book), touch);
  /** The main series' books, for the preview's In this series. */
  const seriesPages = new Map<string, ChapterSeriesPage | "loading" | null>();
  const seriesBooks = (
    title: string,
    coverUrl: string,
  ): PreviewData["seriesBooks"] => {
    const row = series.read().find((r) => r.seriesId);
    if (!row?.seriesId) return [];
    const id = row.seriesId;
    const page = seriesPages.get(id);
    if (page === undefined) {
      seriesPages.set(id, "loading");
      ctx.api
        .getSeriesPage(id)
        .then((p) => {
          seriesPages.set(id, Array.isArray(p?.entries) ? p : null);
          touch();
        })
        // Only the preview needs it.
        .catch(() => seriesPages.set(id, null));
      return [];
    }
    if (!page || page === "loading") return [];
    return withThisBook(
      page.entries
        .filter((e) => e.book.id !== book?.id)
        .map((e) => ({
          title: e.book.title,
          coverUrl: e.book.coverUrl ?? "",
          position: e.position,
          label: e.positionLabel
            ? `Book ${e.positionLabel}`
            : "Novella or extra",
          current: false,
        })),
      {
        title: title.trim() || "Untitled",
        coverUrl,
        position: Number.isFinite(Number.parseFloat(row.position))
          ? Number.parseFloat(row.position)
          : null,
        label: "This book",
        current: true,
      },
    );
  };
  const genres = pillInput({
    id: "b-genres",
    label: "Genres",
    initial: book?.genres ?? [],
    hint: "Type a genre, then ; or Enter.",
    onChange: touch,
  });
  const tropes = pillInput({
    id: "b-tropes",
    label: "Tropes",
    initial: book?.tropes ?? [],
    quiet: true,
    hint: "e.g. Enemies to lovers; Found family",
    onChange: touch,
  });
  const moods = pillInput({
    id: "b-moods",
    label: "Moods",
    initial: book?.moods ?? [],
    quiet: true,
    hint: "e.g. Cosy; Dark; Hopeful",
    onChange: touch,
  });
  const description = richEditor({
    id: "b-description",
    label: "Description",
    initial: storedDoc(book?.descriptionRich, book?.description),
  });
  const descriptionBefore = description.read();
  const bookCover = coverPreview(
    controls.coverUrl as HTMLInputElement,
    () => "",
    touch,
  );

  let defaultEdition: HTMLSelectElement | null = null;
  if (book && book.editions.length > 1) {
    defaultEdition = h(
      "select",
      { id: "b-default", name: "defaultEditionId" },
      book.editions.map((e) => h("option", { value: e.id }, editionTitle(e))),
    );
    defaultEdition.value = book.defaultEditionId ?? book.editions[0]!.id;
  }

  /** The book's details an edition follows or falls back to. */
  const bookBase = (): EditionBase => {
    const v = readValues(controls);
    return {
      values: {
        title: v.title ?? "",
        subtitle: v.subtitle ?? "",
        coverUrl: v.coverUrl ?? "",
        publishedDate: v.firstPublishedDate ?? "",
      },
      description: description.read(),
    };
  };
  const drafts = isNew ? draftEditions(touch, bookBase) : null;

  const refreshPreview = () => {
    drafts?.sync();
    const values = readValues(controls);
    const editions = drafts
      ? drafts.previews()
      : savedPreviews(book, defaultEdition?.value ?? book?.defaultEditionId);
    const shownEdition = editions[0] ?? null;
    const picked = authors.read();
    const first = picked[0] ? seen.get(picked[0].id) : undefined;
    preview.update({
      seriesBooks: seriesBooks(
        values.title ?? "",
        values.coverUrl || shownEdition?.coverUrl || "",
      ),
      title: values.title ?? "",
      subtitle: values.subtitle ?? "",
      authors: picked.map((a) => a.name),
      series: series
        .read()
        .filter((r) => r.seriesId)
        .map((r) => ({ name: r.name, position: r.position })),
      firstPublishedDate: values.firstPublishedDate ?? "",
      coverUrl: values.coverUrl ?? "",
      description: description.read(),
      genres: genres.read(),
      tropes: tropes.read(),
      moods: moods.read(),
      edition: shownEdition,
      editions,
      author: first
        ? { name: first.name, bio: storedDoc(first.bioRich, first.bio) }
        : null,
    });
  };

  const save = h(
    "button",
    { class: "btn btn-primary", type: "submit" },
    isNew ? "Add to your catalogue" : "Save changes",
  );
  const form = h(
    "form",
    { class: "book-form", novalidate: true },
    h(
      "fieldset",
      {},
      h("legend", {}, "The book"),
      els.title,
      els.subtitle,
      authors.el,
      h("div", { class: "row" }, els.firstPublishedDate),
      h(
        "div",
        { class: "with-cover" },
        h("div", { class: "with-cover-fields" }, els.coverUrl),
        bookCover,
      ),
      genres.el,
      h("div", { class: "row" }, tropes.el, moods.el),
      description.el,
      defaultEdition &&
        h(
          "div",
          { class: "field" },
          h("label", { for: "b-default" }, "Default edition"),
          defaultEdition,
          h(
            "small",
            { class: "field-hint" },
            "The one the app shows first (it prefers an English edition).",
          ),
        ),
    ),
    h("fieldset", {}, h("legend", {}, "Series"), series.el),
    drafts?.el,
    error,
    h("div", { class: "form-actions" }, save),
  );
  form.addEventListener("input", touch);
  form.addEventListener("change", touch);

  /** Adds the authors, genres, tropes and moods that need saving. */
  const addLists = (fields: Record<string, unknown>) => {
    const was = (before: string[]) => (isNew ? null : before);
    const picked = authors.read();
    const pickedIds = picked.map((a) => a.id);
    if (listChanged(pickedIds, was(initialAuthors.map((a) => a.id))))
      fields.authors = buildAuthors(picked);
    const lists: [string, string[], string[]][] = [
      ["genres", genres.read(), book?.genres ?? []],
      ["tropes", tropes.read(), book?.tropes ?? []],
      ["moods", moods.read(), book?.moods ?? []],
    ];
    for (const [key, now, before] of lists)
      if (listChanged(now, was(before))) fields[key] = now;
  };

  /** Adds new editions and the default edition; false after an error. */
  const addEditions = (fields: Record<string, unknown>): boolean => {
    const e = drafts?.build();
    if (e && !e.ok) {
      showError(error, e.error, e.control);
      return false;
    }
    if (e?.editions.length) fields.editions = e.editions;
    if (defaultEdition && defaultEdition.value !== book?.defaultEditionId)
      fields.defaultEditionId = defaultEdition.value;
    return true;
  };

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const built = buildFields(
      BOOK_FIELDS,
      readValues(controls),
      initial,
      isNew,
    );
    if (!built.ok) return showError(error, built.error, controls[built.field]);
    const fields = built.fields;
    addLists(fields);

    const s = buildSeries(series.read(), seriesRows(book), isNew);
    if (!s.ok) return showError(error, s.error, series.numberInput(s.index));
    if (s.series) fields.series = s.series;

    const rich = richField(description.read(), descriptionBefore, isNew);
    if (rich !== undefined) fields.descriptionRich = rich;

    if (!addEditions(fields)) return;
    if (!isNew && Object.keys(fields).length === 0) {
      toast("Nothing changed");
      return;
    }
    await saving(save, error, async () => {
      const result = await ctx.api.saveChapterBook(fields, book?.id);
      toast("Saved to your catalogue");
      if (isNew) ctx.go({ name: "book", id: result.id });
      else saved();
    });
  });
  window.setTimeout(refreshPreview);
  return form;
}

/** Whether to save a list: changed, or for a new book (no [before]) not empty. */
function listChanged(now: string[], before: string[] | null): boolean {
  return before === null ? now.length > 0 : !sameList(now, before);
}

/** Rows of series the book is in: the series, its number, main or extra. */
function seriesEditor(
  ctx: ViewContext,
  initial: SeriesRow[],
  touch: () => void,
): {
  el: HTMLElement;
  read(): SeriesRow[];
  numberInput(index: number): Control | undefined;
} {
  const list = h("div", { class: "series-rows" });
  const rows: {
    el: HTMLElement;
    picker: Picker;
    position: HTMLInputElement;
    role: HTMLSelectElement;
  }[] = [];
  let made = 0;
  const addButton = h(
    "button",
    { class: "btn btn-small btn-quiet", type: "button" },
    "Add another series",
  );
  const sync = () => {
    addButton.hidden = rows.length >= MAX_SERIES;
  };
  const addRow = (r: SeriesRow) => {
    const n = made++;
    const picker = seriesPicker(
      ctx,
      n,
      r.seriesId ? [{ id: r.seriesId, name: r.name }] : [],
      touch,
    );
    const position = h("input", {
      name: `series-position-${n}`,
      "aria-label": "Number in series",
      placeholder: "Number",
      inputmode: "decimal",
      autocomplete: "off",
    });
    const role = h(
      "select",
      { name: `series-role-${n}`, "aria-label": "Main book or extra" },
      h("option", { value: "auto" }, "Main book if whole number"),
      h("option", { value: "main" }, "Main book"),
      h("option", { value: "extra" }, "Extra (novella, companion)"),
    );
    position.value = r.position;
    role.value = r.role;
    const remove = trashButton("Remove this series from the book");
    const el = h(
      "div",
      { class: "series-row" },
      picker.el,
      position,
      role,
      remove,
    );
    const row = { el, picker, position, role };
    remove.addEventListener("click", () => {
      rows.splice(rows.indexOf(row), 1);
      el.remove();
      sync();
      touch();
    });
    rows.push(row);
    list.appendChild(el);
    sync();
  };
  addButton.addEventListener("click", () => {
    addRow({ name: "", position: "", role: "auto" });
    rows.at(-1)!.picker.input.focus();
  });
  for (const r of initial) addRow(r);
  if (initial.length === 0) addRow({ name: "", position: "", role: "auto" });

  return {
    el: h(
      "div",
      {},
      h(
        "div",
        { class: "series-head", "aria-hidden": "true" },
        h("span", {}, "Series"),
        h("span", {}, "Number"),
        h("span", {}, "Counts as"),
      ),
      list,
      h(
        "small",
        { class: "field-hint" },
        "Pick a series as you type, or add a new one. Number: e.g. 3, or 2.5 for a novella between books. A book can be in several (a sub-series and its universe).",
      ),
      h("div", {}, addButton),
    ),
    read: () =>
      rows.map((r) => {
        const p = r.picker.read()[0];
        return {
          ...(p ? { seriesId: p.id } : {}),
          name: p?.name ?? "",
          position: r.position.value,
          role: r.role.value as SeriesRow["role"],
        };
      }),
    numberInput: (i) => rows[i]?.position,
  };
}

// ─── Editions ───

/** What an edition follows, falls back to or copies, as the form holds it. */
interface EditionBase {
  values: Values;
  description: RichDocument;
}

/**
 * How an edition relates to the rest of the form: [base]'s details for
 * [keys] (and its description) show as placeholder text in empty fields and
 * are used unless something else is typed. Edition 1 on the add page takes
 * the book's; other editions take Edition 1's. Fields are never filled in.
 */
interface EditionLink {
  book: () => EditionBase;
  base: () => EditionBase;
  keys: readonly string[];
  /** Whose details those are: "Edition 1", "the book"… */
  from: string;
  /** What the note above the fields says. */
  note: string;
  /** Saved even when nothing is typed (Edition 1 is the book's own). */
  keep?: boolean;
  /**
   * The book's original language. Translators are asked for only when the
   * edition's differs; absent for the original itself (Edition 1).
   */
  original?: () => string;
}

/** Left empty when the same as the book's: the app shows the book's then. */
const FALLBACK_KEYS = ["title", "subtitle", "coverUrl"];
/** Edition 1 shows the book's for these. */
const BOOK_KEYS = ["title", "subtitle", "coverUrl", "publishedDate"];
/** Shown as placeholders, and used when left empty, on other new editions. */
const PLACEHOLDER_KEYS = [
  "title",
  "subtitle",
  "coverUrl",
  "publishedDate",
  "publisher",
  "pageCount",
  "language",
];
const AUDIO_FORMATS = new Set(["audiobook", "audible"]);

const sameDoc = (a: RichDocument, b: RichDocument) =>
  JSON.stringify(isEmptyDoc(a) ? [] : a) ===
  JSON.stringify(isEmptyDoc(b) ? [] : b);

/**
 * Shows [shown] as [field]'s placeholder; true when it changed. A list
 * can't show placeholder text, so its empty choice says it instead.
 */
function showPlaceholder(
  field: HTMLElement,
  shown: string,
  from: string,
): boolean {
  if (field instanceof HTMLSelectElement) {
    const empty = field.options[0]!;
    const text = shown
      ? `Same as ${from} (${languageLabel(shown)})`
      : "Not set";
    if (empty.text !== text) empty.text = text;
    return false;
  }
  const control = field as HTMLInputElement;
  if (control.placeholder === shown) return false;
  control.placeholder = shown;
  return true;
}

/** One edition's inputs, shared by the add page's drafts and the edit form. */
function editionInputs(
  prefix: string,
  edition: ChapterEdition | null,
  touch: () => void,
  link: EditionLink,
) {
  const initial = editionValues(edition);
  const { els, controls } = fieldsFor(
    [...EDITION_FIELDS, ...CONTRIBUTOR_FIELDS],
    initial,
    prefix,
  );
  const hours = h("input", {
    id: `${prefix}-h`,
    name: "audioHours",
    inputmode: "numeric",
    autocomplete: "off",
  });
  const minutes = h("input", {
    id: `${prefix}-m`,
    name: "audioMinutes",
    inputmode: "numeric",
    autocomplete: "off",
  });
  hours.value = initial.audioHours ?? "";
  minutes.value = initial.audioMinutes ?? "";
  const description = richEditor({
    id: `${prefix}-description`,
    label: "Edition description",
    initial: storedDoc(edition?.descriptionRich, edition?.description),
  });
  const descriptionBefore = description.read();
  const coverBox = coverPreview(
    controls.coverUrl as HTMLInputElement,
    () =>
      link.keys.includes("coverUrl") ? (link.base().values.coverUrl ?? "") : "",
    touch,
  );

  // Audiobook length: only for audio formats.
  const format = controls.format as HTMLSelectElement;
  const isAudio = () => AUDIO_FORMATS.has(format.value);
  const audioRow = h(
    "div",
    { class: "row audio-row" },
    h(
      "div",
      { class: "field" },
      h("label", { for: `${prefix}-h` }, "Audiobook hours"),
      hours,
    ),
    h(
      "div",
      { class: "field" },
      h("label", { for: `${prefix}-m` }, "and minutes"),
      minutes,
    ),
    els.narrators,
  );
  const showAudio = () => {
    audioRow.hidden = !isAudio();
  };
  format.addEventListener("change", showAudio);
  showAudio();

  // Translators: only for an edition in another language than the original.
  const languageSelect = controls.language as HTMLSelectElement;
  const language = () =>
    languageSelect.value ||
    (link.keys.includes("language") ? (link.base().values.language ?? "") : "");
  const translated = () => isTranslation(language(), link.original?.() ?? "");
  const showTranslators = () => {
    els.translators!.hidden = !translated();
  };
  languageSelect.addEventListener("change", showTranslators);
  showTranslators();

  /** Brings the placeholder text up to date with what it shows. */
  const sync = () => {
    const base = link.base();
    for (const key of PLACEHOLDER_KEYS) {
      const shown = link.keys.includes(key) ? (base.values[key] ?? "") : "";
      const changed = showPlaceholder(controls[key]!, shown, link.from);
      if (changed && key === "coverUrl")
        coverBox.dispatchEvent(new Event("refresh"));
    }
    description.setPlaceholder(plainText(base.description));
    showTranslators();
  };

  const fieldsets = [
    h("p", { class: "edition-note" }, link.note),
    h("div", { class: "row" }, els.title, els.subtitle),
    h("div", { class: "row" }, els.format, els.isbn, els.publisher),
    h("div", { class: "row" }, els.publishedDate, els.pageCount, els.language),
    audioRow,
    h(
      "div",
      { class: "with-cover" },
      h("div", { class: "with-cover-fields" }, els.coverUrl),
      coverBox,
    ),
    description.el,
    h("div", { class: "row" }, els.illustrators, els.translators),
  ];

  const typed = (): Values => ({
    ...readValues(controls),
    audioHours: isAudio() ? hours.value : "",
    audioMinutes: isAudio() ? minutes.value : "",
    narrators: isAudio() ? (controls.narrators!.value ?? "") : "",
    // Hidden: left as it was.
    translators: translated()
      ? (controls.translators!.value ?? "")
      : (initial.translators ?? ""),
  });

  /** What this edition is: typed values, with greyed-out ones filled in. */
  const effective = (): { values: Values; description: RichDocument } => {
    const v = typed();
    let doc = description.read();
    const base = link.base();
    for (const key of link.keys)
      if (!(v[key] ?? "").trim()) v[key] = base.values[key] ?? "";
    if (isEmptyDoc(doc)) doc = base.description;
    return { values: v, description: doc };
  };

  sync();
  return {
    fieldsets,
    sync,
    /** The fields to send, or an error with the control to mark. */
    build(
      isNew: boolean,
    ):
      | { ok: true; fields: Record<string, unknown> }
      | { ok: false; error: string; control?: Control } {
      const { values, description: doc } = effective();
      // What equals the book's is left empty, so the book's shows.
      const book = link.book();
      for (const key of FALLBACK_KEYS)
        if ((values[key] ?? "").trim() === (book.values[key] ?? "").trim())
          values[key] = "";
      const ownDoc = sameDoc(doc, book.description) ? [] : doc;
      const built = buildEdition(values, initial, isNew);
      if (!built.ok)
        return {
          ok: false,
          error: built.error,
          control: built.field === "audioHours" ? hours : controls[built.field],
        };
      const rich = richField(ownDoc, descriptionBefore, isNew);
      if (rich !== undefined) built.fields.descriptionRich = rich;
      return built;
    },
    /** Nothing typed here (Edition 1 never counts as blank). */
    isBlank(): boolean {
      if (link.keep) return false;
      const v = typed();
      return (
        Object.entries(v).every(
          ([k, x]) => k === "format" || x.trim() === "",
        ) &&
        (v.format ?? "paperback") === "paperback" &&
        isEmptyDoc(description.read())
      );
    },
    preview(): PreviewEdition {
      const { values: v, description: doc } = effective();
      return {
        title: v.title ?? "",
        subtitle: v.subtitle ?? "",
        format: v.format ?? "paperback",
        publisher: v.publisher ?? "",
        publishedDate: v.publishedDate ?? "",
        isbn: v.isbn ?? "",
        language: v.language ?? "",
        pageCount: v.pageCount ?? "",
        audioSeconds:
          (Number.parseInt(v.audioHours ?? "", 10) || 0) * 3600 +
          (Number.parseInt(v.audioMinutes ?? "", 10) || 0) * 60,
        coverUrl: v.coverUrl ?? "",
        description: doc,
      };
    },
    /** For the next editions' greyed-out details. */
    asBase(): EditionBase {
      return effective();
    },
  };
}

/** A saved book's editions, the one the app shows first at the front. */
function savedPreviews(
  book: ChapterBook | null,
  firstId: string | null | undefined,
): PreviewEdition[] {
  const all = book?.editions ?? [];
  const first = all.find((e) => e.id === firstId) ?? all[0];
  return first
    ? [first, ...all.filter((e) => e !== first)].map(previewOfEdition)
    : [];
}

function previewOfEdition(e: ChapterEdition): PreviewEdition {
  return {
    title: e.title ?? "",
    subtitle: e.subtitle ?? "",
    format: e.format,
    publisher: e.publisher ?? "",
    publishedDate: e.publishedDate ?? "",
    isbn: e.isbn13 ?? e.isbn10 ?? "",
    language: e.language ?? "",
    pageCount: e.pageCount ? String(e.pageCount) : "",
    audioSeconds: e.audioDurationSec ?? 0,
    coverUrl: e.coverUrl ?? "",
    description: storedDoc(e.descriptionRich, e.description),
  };
}

/**
 * The add page's editions: as many as wanted; the first follows the book
 * and is shown first in the app, the others start from the first's
 * details. Blank ones are left out.
 */
function draftEditions(
  touch: () => void,
  book: () => EditionBase,
): {
  el: HTMLElement;
  build():
    | { ok: true; editions: Record<string, unknown>[] }
    | { ok: false; error: string; control?: Control };
  previews(): PreviewEdition[];
  sync(): void;
} {
  const list = h("div", { class: "draft-editions" });
  const drafts: {
    el: HTMLElement;
    title: HTMLElement;
    inputs: ReturnType<typeof editionInputs>;
  }[] = [];
  let made = 0;
  const addButton = h(
    "button",
    { class: "btn btn-quiet", type: "button" },
    "Add another edition",
  );
  const renumber = () => {
    drafts.forEach((d, i) =>
      replace(
        d.title,
        `Edition ${i + 1}`,
        i === 0 &&
          h("span", { class: "muted small" }, " · shown first in the app"),
      ),
    );
    addButton.hidden = drafts.length >= MAX_DRAFT_EDITIONS;
  };
  const add = () => {
    const first = drafts[0];
    const link: EditionLink = first
      ? {
          book,
          base: () => first.inputs.asBase(),
          keys: PLACEHOLDER_KEYS,
          from: "Edition 1",
          original: () => first.inputs.asBase().values.language ?? "",
          note: "The grey placeholder text is Edition 1's details. It's used unless you type something else.",
        }
      : {
          book,
          base: book,
          keys: BOOK_KEYS,
          from: "the book",
          keep: true,
          note: "The grey placeholder text is the book's details. It's used unless you type something else, so type here only what's different for this edition.",
        };
    const inputs = editionInputs(`de-${made++}`, null, touch, link);
    const title = h("legend", {});
    const remove = corner(trashButton("Remove this edition"));
    const el = h(
      "fieldset",
      { class: "draft-edition" },
      title,
      // Edition 1 is the book's own; the others can go.
      first && remove,
      inputs.fieldsets,
    );
    const draft = { el, title, inputs };
    remove.addEventListener("click", () => {
      drafts.splice(drafts.indexOf(draft), 1);
      el.remove();
      renumber();
      touch();
    });
    drafts.push(draft);
    list.appendChild(el);
    renumber();
    return draft;
  };
  addButton.addEventListener("click", () => {
    const d = add();
    d.el.scrollIntoView({ behavior: "smooth", block: "start" });
    touch();
  });
  add();

  return {
    el: h(
      "section",
      { class: "draft-section" },
      h("h2", { class: "section-title" }, "Editions"),
      h(
        "p",
        { class: "hint" },
        "One for each format, ISBN or translation: paperback, hardcover, ebook, audiobook. Edition 1 shows the book's details as placeholder text; the others show Edition 1's. Type only what's different. An added edition left empty is skipped.",
      ),
      list,
      addButton,
    ),
    build: () => {
      const editions: Record<string, unknown>[] = [];
      for (const d of drafts) {
        if (d.inputs.isBlank()) continue;
        const built = d.inputs.build(true);
        if (!built.ok) return built;
        editions.push(built.fields);
      }
      return { ok: true, editions };
    },
    previews: () =>
      drafts.filter((d) => !d.inputs.isBlank()).map((d) => d.inputs.preview()),
    sync: () => {
      for (const d of drafts) d.inputs.sync();
    },
  };
}

function editionTitle(e: ChapterEdition): string {
  return [e.title, formatLabel(e.format), e.isbn13 ?? e.isbn10, e.publisher]
    .filter(Boolean)
    .join(" · ");
}

function editionLine(e: ChapterEdition): string {
  return [
    e.subtitle,
    e.publishedDate,
    e.pageCount && `${e.pageCount} pages`,
    formatDuration(e.audioDurationSec),
    e.language,
    ...peopleLines(e),
  ]
    .filter(Boolean)
    .join(" · ");
}

/** "Narrated by A, B", "Illustrated by C", "Translated by D". */
function peopleLines(e: ChapterEdition): string[] {
  const verbs = {
    narrator: "Narrated",
    illustrator: "Illustrated",
    translator: "Translated",
  } as const;
  return CONTRIBUTOR_FIELDS.flatMap((f) => {
    const names = (e.contributors ?? [])
      .filter((c) => c.role === f.role)
      .map((c) => c.name);
    return names.length ? [`${verbs[f.role]} by ${names.join(", ")}`] : [];
  });
}

/** Puts a button in the top right corner of its box. */
function corner(button: HTMLButtonElement): HTMLButtonElement {
  button.classList.add("draft-remove");
  return button;
}

/** The trash icon that deletes a saved edition, after asking. */
function deleteEditionButton(
  ctx: ViewContext,
  book: ChapterBook,
  e: ChapterEdition,
  deleted: () => void,
): HTMLButtonElement {
  const remove = trashButton("Delete this edition");
  remove.addEventListener("click", async () => {
    const yes = await confirmDialog({
      title: "Delete this edition?",
      body: `${editionTitle(e)}. Its ISBN becomes free for another book.`,
      confirm: "Delete",
      danger: true,
    });
    if (!yes) return;
    remove.disabled = true;
    try {
      await ctx.api.removeEdition(book.id, e.id);
      toast("Edition deleted");
      deleted();
    } catch {
      remove.disabled = false;
      toast("Couldn't delete it. Try again.");
    }
  });
  return remove;
}

/** Every edition, each editable and removable, and a way to add one. */
function editionsSection(
  ctx: ViewContext,
  book: ChapterBook,
  reload: () => void,
): HTMLElement {
  const list = h("ul", { class: "result-list" });
  const adding = h("div", {});

  const item = (e: ChapterEdition) => {
    const li = h("li", { class: "result" });
    const show = () => {
      li.classList.remove("editing");
      const edit = rowOpener(`Edit ${editionTitle(e)}`, () => {
        li.classList.add("editing");
        replace(li, editionForm(ctx, book, e, reload, show));
      });
      const remove = deleteEditionButton(ctx, book, e, reload);
      replace(
        li,
        cover(e.coverUrl ?? book.coverUrl, e.title ?? book.title, "sm"),
        h(
          "div",
          { class: "result-meta" },
          h("strong", {}, editionTitle(e)),
          h("span", { class: "muted small" }, editionLine(e)),
          e.id === book.defaultEditionId &&
            book.editions.length > 1 &&
            h("span", { class: "tag" }, "Default"),
        ),
        h("div", { class: "result-actions" }, remove, edit),
      );
    };
    show();
    return li;
  };
  for (const e of book.editions) list.appendChild(item(e));

  const addButton = h(
    "button",
    { class: "btn btn-quiet", type: "button" },
    "Add an edition",
  );
  addButton.addEventListener("click", () => {
    addButton.hidden = true;
    replace(
      adding,
      editionForm(ctx, book, null, reload, () => {
        replace(adding);
        addButton.hidden = false;
      }),
    );
  });

  return h(
    "section",
    { class: "editions" },
    h("h2", { class: "section-title" }, `Editions (${book.editions.length})`),
    book.editions.length === 0
      ? h(
          "p",
          { class: "hint" },
          "No editions yet. Add one for each format or ISBN: paperback, hardcover, ebook, audiobook.",
        )
      : list,
    adding,
    addButton,
  );
}

/** Add ([edition] null) or edit an edition of a saved book. */
function editionForm(
  ctx: ViewContext,
  book: ChapterBook,
  edition: ChapterEdition | null,
  saved: () => void,
  cancel: () => void,
): HTMLFormElement {
  const isNew = edition === null;
  const bookBase: EditionBase = {
    values: {
      title: book.title,
      subtitle: book.subtitle ?? "",
      coverUrl: book.coverUrl ?? "",
      publishedDate: book.firstPublishedDate ?? "",
    },
    description: storedDoc(book.descriptionRich, book.description),
  };
  // A new edition starts from the one shown first; an existing one only
  // shows what it falls back to.
  const lead =
    book.editions.find((e) => e.id === book.defaultEditionId) ??
    book.editions[0];
  const leadBase: EditionBase = {
    values: {
      title: lead?.title || bookBase.values.title!,
      subtitle: lead?.subtitle || bookBase.values.subtitle!,
      coverUrl: lead?.coverUrl || bookBase.values.coverUrl!,
      publishedDate: lead?.publishedDate || bookBase.values.publishedDate!,
      publisher: lead?.publisher ?? "",
      pageCount: lead?.pageCount ? String(lead.pageCount) : "",
      language: lead?.language ?? "",
    },
    description: lead
      ? storedDoc(lead.descriptionRich, lead.description)
      : bookBase.description,
  };
  if (leadBase.description.length === 0)
    leadBase.description = bookBase.description;
  const inputs = editionInputs(
    `ed-${edition?.id ?? "new"}`,
    edition,
    () => undefined,
    {
      book: () => bookBase,
      base: () => (isNew ? leadBase : bookBase),
      keys: isNew ? PLACEHOLDER_KEYS : FALLBACK_KEYS,
      from: isNew ? "the main edition" : "the book",
      original: () => book.language ?? book.editions[0]?.language ?? "",
      note: isNew
        ? "The grey placeholder text is the main edition's details. It's used unless you type something else."
        : "The grey placeholder text is the book's details. Leave a field empty to keep the book's.",
    },
  );
  const error = formError();
  const save = h(
    "button",
    { class: "btn btn-primary", type: "submit" },
    isNew ? "Add edition" : "Save edition",
  );
  const form = h(
    "form",
    { class: "book-form edition-form", novalidate: true },
    h(
      "fieldset",
      {},
      h("legend", {}, isNew ? "New edition" : "Edit edition"),
      // Deleting stays at hand while the edition is open.
      edition && corner(deleteEditionButton(ctx, book, edition, saved)),
      inputs.fieldsets,
    ),
    error,
    h(
      "div",
      { class: "form-actions" },
      save,
      h(
        "button",
        { class: "btn btn-quiet", type: "button", onclick: cancel },
        "Cancel",
      ),
    ),
  );
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const built = inputs.build(isNew);
    if (!built.ok) return showError(error, built.error, built.control);
    if (!isNew && Object.keys(built.fields).length === 0) {
      cancel();
      return;
    }
    await saving(save, error, async () => {
      await ctx.api.saveEdition(book.id, built.fields, edition?.id);
      toast(isNew ? "Edition added" : "Edition saved");
      saved();
    });
  });
  return form;
}
