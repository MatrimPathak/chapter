import { describeError } from "../api";
import type { FieldSpec, Values } from "../chapterForms";
import { confirmDialog, errorBox, h, replace, spinner, toast } from "../dom";
import { hrefFor, type Route } from "../routes";
import type { ChapterKind } from "../types";
import type { ViewContext } from "./context";

/**
 * Building blocks for the pages of Chapter's own catalogue: form fields
 * from a spec, and a searchable list.
 */

export type Control =
  HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement;

/** Inputs for [specs] filled with [initial]; `controls` maps key → input. */
export function fieldsFor(
  specs: FieldSpec[],
  initial: Values,
  prefix: string,
): { els: Record<string, HTMLElement>; controls: Record<string, Control> } {
  const els: Record<string, HTMLElement> = {};
  const controls: Record<string, Control> = {};
  for (const spec of specs) {
    const id = `${prefix}-${spec.key}`;
    let control: Control;
    if (spec.kind === "longtext") {
      control = h("textarea", { id, name: spec.key, rows: 6 });
    } else if (spec.kind === "select") {
      const options = spec.options ?? [];
      const saved = initial[spec.key] ?? "";
      control = h(
        "select",
        { id, name: spec.key },
        options.map(([v, label]) => h("option", { value: v }, label)),
        // A saved value the list doesn't have stays choosable.
        saved &&
          !options.some(([v]) => v === saved) &&
          h("option", { value: saved }, saved),
      );
    } else {
      control = h("input", {
        id,
        name: spec.key,
        type: spec.kind === "url" ? "url" : "text",
        inputmode: spec.kind === "int" ? "numeric" : undefined,
        required: spec.required,
        autocomplete: "off",
      });
    }
    control.value = initial[spec.key] ?? "";
    control.addEventListener("input", () =>
      control.removeAttribute("aria-invalid"),
    );
    controls[spec.key] = control;
    els[spec.key] = h(
      "div",
      { class: `field field-${spec.key}` },
      h(
        "label",
        { for: id },
        spec.label,
        spec.required &&
          h("span", { class: "req", "aria-hidden": "true" }, " *"),
      ),
      control,
      spec.hint && h("small", { class: "field-hint" }, spec.hint),
    );
  }
  return { els, controls };
}

export function readValues(controls: Record<string, Control>): Values {
  const out: Values = {};
  for (const [k, c] of Object.entries(controls)) out[k] = c.value;
  return out;
}

/** Shows [message] in [box] and marks the control for [field], if any. */
export function showError(
  box: HTMLElement,
  message: string,
  control?: Control,
): void {
  box.textContent = message;
  box.hidden = false;
  if (control) {
    control.setAttribute("aria-invalid", "true");
    control.focus();
  }
}

export function formError(): HTMLElement {
  return h("p", { class: "form-error", role: "alert", hidden: true });
}

/**
 * Runs [save] with [button] busy; on failure shows the error in [box].
 * Returns whether it succeeded.
 */
export async function saving(
  button: HTMLButtonElement,
  box: HTMLElement,
  save: () => Promise<void>,
): Promise<boolean> {
  const label = button.textContent;
  box.hidden = true;
  button.disabled = true;
  button.textContent = "Saving…";
  try {
    await save();
    return true;
  } catch (e) {
    showError(box, describeError(e));
    return false;
  } finally {
    button.disabled = false;
    button.textContent = label;
  }
}

/**
 * A "Delete …" button that asks first, deletes [kind] [id] for good, then
 * goes to [after]. A refusal (e.g. books still name an author) is shown.
 */
export function deleteSection(
  ctx: ViewContext,
  opts: {
    kind: ChapterKind;
    id: string;
    label: string;
    title: string;
    body: string;
    after: Route;
  },
): HTMLElement {
  const error = formError();
  const button = h(
    "button",
    { class: "btn btn-danger", type: "button" },
    opts.label,
  );
  button.addEventListener("click", async () => {
    const yes = await confirmDialog({
      title: opts.title,
      body: opts.body,
      confirm: "Delete",
      danger: true,
    });
    if (!yes) return;
    const ok = await saving(button, error, () =>
      ctx.api.deleteChapter(opts.kind, opts.id),
    );
    if (!ok) return;
    toast("Deleted");
    ctx.go(opts.after);
  });
  return h(
    "section",
    { class: "danger-zone" },
    h("h2", { class: "section-title" }, "Delete"),
    error,
    button,
  );
}

export function copyIdButton(id: string): HTMLElement {
  return h(
    "button",
    {
      class: "btn btn-small btn-quiet",
      type: "button",
      onclick: () =>
        void navigator.clipboard.writeText(id).then(
          () => toast("Id copied"),
          () => toast("Couldn't copy. Select the id instead."),
        ),
    },
    "Copy id",
  );
}

const dateFormat = new Intl.DateTimeFormat(undefined, { dateStyle: "medium" });

/** "Added 5 Dec 2026 · Edited 6 Dec 2026". */
export function stampLine(r: { createdAt: string; updatedAt: string }): string {
  const added = `Added ${dateFormat.format(new Date(r.createdAt))}`;
  return r.updatedAt === r.createdAt
    ? added
    : `${added} · Edited ${dateFormat.format(new Date(r.updatedAt))}`;
}

/** A page that loads, shows a spinner, and offers to retry on failure. */
export function loadingPage<T>(
  title: string,
  load: () => Promise<T>,
  render: (data: T, reload: () => void) => (Node | false | null)[],
): HTMLElement {
  const body = h("div", {}, spinner());
  const run = async () => {
    replace(body, spinner());
    try {
      const data = await load();
      replace(body, ...render(data, () => void run()));
    } catch (e) {
      replace(
        body,
        errorBox(describeError(e), () => void run()),
      );
    }
  };
  void run();
  return h(
    "section",
    {},
    h("header", { class: "page-head" }, h("h1", {}, title)),
    body,
  );
}

/** A search box over a list that shows the newest when the box is empty. */
export function searchList<T>(opts: {
  title: string;
  lead: string;
  query: string;
  placeholder: string;
  add: { label: string; route: Route };
  route: (query: string) => Route;
  find: (text: string) => Promise<T[]>;
  row: (item: T) => HTMLElement;
  empty: string;
}): HTMLElement {
  const input = h("input", {
    type: "search",
    name: "q",
    placeholder: opts.placeholder,
    "aria-label": `Search ${opts.title.toLowerCase()}`,
    autocomplete: "off",
  });
  input.value = opts.query;
  const results = h("div", { class: "results" });

  const run = async () => {
    const text = input.value.trim();
    history.replaceState(null, "", hrefFor(opts.route(text)));
    replace(results, spinner(text ? "Searching" : "Loading"));
    try {
      const items = await opts.find(text);
      if (items.length === 0) {
        const none = text ? "Nothing matches." : opts.empty;
        replace(results, h("p", { class: "hint" }, none));
      } else
        replace(
          results,
          !text && h("p", { class: "hint" }, "Newest first."),
          h("ul", { class: "result-list" }, items.map(opts.row)),
        );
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
    h("button", { class: "btn btn-primary", type: "submit" }, "Search"),
  );
  form.addEventListener("submit", (e) => {
    e.preventDefault();
    void run();
  });
  void run();
  window.setTimeout(() => input.focus());

  return h(
    "section",
    {},
    h(
      "header",
      { class: "page-head" },
      h("h1", {}, opts.title),
      h(
        "a",
        { class: "btn btn-primary", href: hrefFor(opts.add.route) },
        opts.add.label,
      ),
    ),
    h("p", { class: "lead" }, opts.lead),
    form,
    results,
  );
}

// ─── Row openers and trash buttons ───

const ICON_PATHS = {
  chevron: "M10 6 8.59 7.41 13.17 12l-4.58 4.59L10 18l6-6z",
  trash:
    "M6 19c0 1.1.9 2 2 2h8c1.1 0 2-.9 2-2V7H6v12zM8 9h8v10H8V9zm7.5-5-1-1h-5l-1 1H5v2h14V4z",
};

function svgIcon(name: keyof typeof ICON_PATHS): SVGSVGElement {
  const ns = "http://www.w3.org/2000/svg";
  const svg = document.createElementNS(ns, "svg");
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("aria-hidden", "true");
  svg.setAttribute("class", "icon");
  const path = document.createElementNS(ns, "path");
  path.setAttribute("d", ICON_PATHS[name]);
  svg.appendChild(path);
  return svg;
}

/**
 * The › at the end of a list row. It opens [target] (a route, or something
 * to do), and the whole row is its click area; other buttons in the row
 * still work on their own.
 */
export function rowOpener(
  label: string,
  target: Route | (() => void),
): HTMLAnchorElement | HTMLButtonElement {
  if (typeof target === "function") {
    const button = h("button", {
      class: "row-open",
      type: "button",
      "aria-label": label,
      title: label,
    });
    button.appendChild(svgIcon("chevron"));
    button.addEventListener("click", target);
    return button;
  }
  const link = h("a", {
    class: "row-open",
    href: hrefFor(target),
    "aria-label": label,
    title: label,
  });
  link.appendChild(svgIcon("chevron"));
  return link;
}

/** A trash-can button that deletes or removes something; [label] says what. */
export function trashButton(label: string): HTMLButtonElement {
  const button = h("button", {
    class: "btn-icon btn-trash",
    type: "button",
    "aria-label": label,
    title: label,
  });
  button.appendChild(svgIcon("trash"));
  return button;
}
