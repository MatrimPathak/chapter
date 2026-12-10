import { describeError } from "../api";
import {
  buildFields,
  initialValues,
  isEmptyEdit,
  type FormValues,
  type TextField,
} from "../bookForm";
import { LANGUAGE_OPTIONS } from "../chapterForms";
import { cover, errorBox, h, replace, spinner, toast } from "../dom";
import { languageName } from "../languages";
import { hrefFor } from "../routes";
import { FORMATS, type CatalogWork } from "../types";
import type { ViewContext } from "./context";

/** Edit a catalog book, opened by id. */
export function editView(ctx: ViewContext, id: string): HTMLElement {
  const body = h("div", {}, spinner("Loading the book"));
  const load = async () => {
    replace(body, spinner("Loading the book"));
    try {
      const work = await ctx.api.getWork(id);
      replace(body, workHeader(work), bookForm(ctx, work));
    } catch (e) {
      replace(
        body,
        errorBox(describeError(e), () => void load()),
      );
    }
  };
  void load();
  return h(
    "section",
    {},
    h("header", { class: "page-head" }, h("h1", {}, "Edit book")),
    body,
  );
}

function workHeader(work: CatalogWork): HTMLElement {
  const isbns = work.editions.map((e) => e.isbn13 ?? e.isbn10).filter(Boolean);
  return h(
    "div",
    { class: "work-head" },
    cover(work.coverUrl, work.title, "lg"),
    h(
      "div",
      { class: "work-meta" },
      h("h2", {}, work.title),
      work.authors.length > 0 &&
        h("p", { class: "muted" }, work.authors.map((a) => a.name).join(", ")),
      h(
        "p",
        { class: "id-line" },
        h("code", {}, work.id),
        h(
          "button",
          {
            class: "btn btn-small btn-quiet",
            type: "button",
            onclick: () =>
              void navigator.clipboard.writeText(work.id).then(
                () => toast("Book id copied"),
                () => toast("Couldn't copy. Select the id instead."),
              ),
          },
          "Copy id",
        ),
      ),
      h(
        "p",
        { class: "muted small" },
        `${work.editions.length} ${work.editions.length === 1 ? "edition" : "editions"}`,
        isbns.length > 0 &&
          ` · ISBN ${isbns.slice(0, 3).join(", ")}${isbns.length > 3 ? "…" : ""}`,
        work.addedByAdmin && " · Added by Chapter",
      ),
      work.mergedInto &&
        h(
          "p",
          { class: "notice notice-warn" },
          "This record was merged into another book. ",
          h(
            "a",
            { href: hrefFor({ name: "edit", id: work.mergedInto }) },
            "Open the kept book",
          ),
        ),
      h(
        "p",
        {},
        h(
          "a",
          {
            class: "btn btn-small btn-quiet",
            href: hrefFor({ name: "merge", keep: work.id, duplicate: "" }),
          },
          "Merge a duplicate into this book",
        ),
      ),
    ),
  );
}

const LABELS: Record<TextField, string> = {
  title: "Title",
  subtitle: "Subtitle",
  authors: "Authors",
  seriesName: "Series",
  seriesPosition: "Number in series",
  pageCount: "Pages",
  firstPublishedDate: "First published",
  language: "Language",
  genres: "Genres",
  coverUrl: "Cover image link",
  description: "Description",
  isbn: "ISBN",
  publisher: "Publisher",
};

const HINTS: Partial<Record<TextField, string>> = {
  authors: "Separate with commas",
  genres: "Separate with commas",
  firstPublishedDate: "YYYY, YYYY-MM or YYYY-MM-DD",
  coverUrl: "https://…",
  seriesPosition: "e.g. 3 or 2.5",
};

/** The form itself; [work] null to add a book. */
export function bookForm(
  ctx: ViewContext,
  work: CatalogWork | null,
): HTMLFormElement {
  const isNew = work === null;
  const initial = initialValues(work);
  const inputs = {} as Record<
    TextField,
    HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement
  >;
  const error = h("p", { class: "form-error", role: "alert", hidden: true });
  const coverPreview = h(
    "div",
    { class: "cover-preview" },
    cover(initial.coverUrl || null, initial.title),
  );

  const field = (
    f: TextField,
    opts: {
      type?: string;
      multiline?: boolean;
      required?: boolean;
      inputmode?: string;
    } = {},
  ) => {
    const id = `f-${f}`;
    let control: HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement;
    if (opts.multiline) control = h("textarea", { id, name: f, rows: 6 });
    else if (f === "language") control = languageSelect(id, initial.language);
    else
      control = h("input", {
        id,
        name: f,
        type: opts.type ?? "text",
        inputmode: opts.inputmode,
        required: opts.required,
        autocomplete: "off",
      });
    control.value = initial[f];
    control.addEventListener("input", () =>
      control.removeAttribute("aria-invalid"),
    );
    inputs[f] = control;
    const hint = HINTS[f];
    return h(
      "div",
      { class: `field field-${f}` },
      h(
        "label",
        { for: id },
        LABELS[f],
        opts.required &&
          h("span", { class: "req", "aria-hidden": "true" }, " *"),
      ),
      control,
      hint && h("small", { class: "field-hint" }, hint),
    );
  };

  const format = h(
    "select",
    { id: "f-format", name: "format" },
    FORMATS.map((f) =>
      h("option", { value: f }, f[0]!.toUpperCase() + f.slice(1)),
    ),
  );
  format.value = initial.format;

  const save = h(
    "button",
    { class: "btn btn-primary", type: "submit" },
    isNew ? "Add to catalog" : "Save changes",
  );

  const form = h(
    "form",
    { class: "book-form", novalidate: true },
    !isNew &&
      h(
        "p",
        { class: "notice" },
        "Your changes win over Hardcover from now on, even when the book is refreshed. Empty a field to clear it.",
      ),
    h(
      "fieldset",
      {},
      h("legend", {}, "The book"),
      field("title", { required: true }),
      field("subtitle"),
      field("authors"),
      h(
        "div",
        { class: "row" },
        field("seriesName"),
        field("seriesPosition", { inputmode: "decimal" }),
      ),
      h(
        "div",
        { class: "row" },
        field("pageCount", { inputmode: "numeric" }),
        field("firstPublishedDate"),
        field("language"),
      ),
      field("genres"),
      h(
        "div",
        { class: "row row-cover" },
        field("coverUrl", { type: "url" }),
        coverPreview,
      ),
      field("description", { multiline: true }),
    ),
    h(
      "fieldset",
      {},
      h("legend", {}, isNew ? "Edition" : "Add an edition (optional)"),
      h(
        "div",
        { class: "row" },
        field("isbn", { inputmode: "numeric" }),
        field("publisher"),
        h(
          "div",
          { class: "field" },
          h("label", { for: "f-format" }, "Format"),
          format,
        ),
      ),
      h(
        "small",
        { class: "field-hint" },
        "The format is saved only with an ISBN.",
      ),
    ),
    error,
    h(
      "div",
      { class: "form-actions" },
      save,
      !isNew &&
        h("button", { class: "btn btn-quiet", type: "reset" }, "Undo changes"),
    ),
  );

  inputs.coverUrl.addEventListener("change", () => {
    replace(
      coverPreview,
      cover(inputs.coverUrl.value.trim() || null, inputs.title.value),
    );
  });
  form.addEventListener("reset", () => {
    // Let the browser reset, then put the opening values back.
    window.setTimeout(() => {
      for (const f of Object.keys(inputs) as TextField[])
        inputs[f].value = initial[f];
      format.value = initial.format;
      error.hidden = true;
      replace(coverPreview, cover(initial.coverUrl || null, initial.title));
    });
  });

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const values = { format: format.value } as FormValues;
    for (const f of Object.keys(inputs) as TextField[])
      values[f] = inputs[f].value;
    const result = buildFields(values, initial, isNew);
    if (!result.ok) {
      error.textContent = result.error;
      error.hidden = false;
      inputs[result.field].setAttribute("aria-invalid", "true");
      inputs[result.field].focus();
      return;
    }
    if (!isNew && isEmptyEdit(result.fields)) {
      toast("Nothing changed");
      return;
    }
    error.hidden = true;
    save.disabled = true;
    save.textContent = "Saving…";
    try {
      const saved = await ctx.api.saveBook(result.fields, work?.id);
      toast("Saved to Chapter's catalog");
      ctx.go({ name: "edit", id: saved.id });
    } catch (e) {
      error.textContent = describeError(e);
      error.hidden = false;
      save.disabled = false;
      save.textContent = isNew ? "Add to catalog" : "Save changes";
    }
  });

  return form;
}

/**
 * The language picked by name, as in Chapter's own book form, rather than
 * typed as a code. A code not on the list is kept as an option.
 */
function languageSelect(id: string, value: string): HTMLSelectElement {
  const known = LANGUAGE_OPTIONS.some(([code]) => code === value);
  return h(
    "select",
    { id, name: "language" },
    LANGUAGE_OPTIONS.map(([code, name]) => h("option", { value: code }, name)),
    !known && h("option", { value }, languageName(value)),
  );
}
