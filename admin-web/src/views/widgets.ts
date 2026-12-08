import { describeError } from "../api";
import { h, replace } from "../dom";
import { docFromDom, isSafeLink, renderRich } from "../rich";
import type { RichDocument } from "../types";

/**
 * The richer inputs of the catalogue forms: a rich-text editor, pill lists,
 * a type-to-find picker for authors and series, a dialog holding a form, and
 * a live cover preview.
 */

// ─── Rich-text editor ───

export interface RichEditor {
  el: HTMLElement;
  /** What the editor holds now, through the same allow-list as saving. */
  read(): RichDocument;
  focus(): void;
  /** Replaces what it holds (not an edit: no input event). */
  set(doc: RichDocument): void;
  /** Greyed-out text shown while it's empty; "" for the usual prompt. */
  setPlaceholder(text: string): void;
}

const EDITOR_PROMPT =
  "Write here. Paste keeps headings, lists, links and emphasis.";

interface ToolButton {
  label: string;
  title: string;
  run: () => void;
  /** execCommand state to show as pressed. */
  state?: string;
  class?: string;
}

/**
 * A rich-text editor: block style (paragraph, heading, subheading, quote),
 * bold, italic, underline, strikethrough, bulleted and numbered lists,
 * links, alignment, a divider, clear formatting, undo and redo. What it
 * holds is read back through [docFromDom], and paste goes through the same
 * allow-list, so only those things are ever kept.
 */
export function richEditor(opts: {
  id: string;
  label: string;
  initial: RichDocument | null | undefined;
  hint?: string;
  onChange?: () => void;
}): RichEditor {
  const area = h("div", {
    id: opts.id,
    class: "rich-area",
    contenteditable: "true",
    role: "textbox",
    "aria-multiline": "true",
    "aria-label": opts.label,
    spellcheck: "true",
    "data-placeholder": EDITOR_PROMPT,
  });
  area.appendChild(renderRich(opts.initial));
  const markEmpty = () =>
    area.classList.toggle(
      "is-empty",
      !area.textContent?.trim() && !area.querySelector("hr, li"),
    );
  markEmpty();

  const exec = (command: string, value?: string) => {
    area.focus();
    editCommand(command, value);
    changed();
  };
  const block = h(
    "select",
    { class: "rich-block", "aria-label": "Text style" },
    h("option", { value: "p" }, "Paragraph"),
    h("option", { value: "h2" }, "Heading"),
    h("option", { value: "h3" }, "Subheading"),
    h("option", { value: "blockquote" }, "Quote"),
  );
  block.addEventListener("change", () => exec("formatBlock", block.value));

  const link = () => {
    const current = linkAtSelection(area);
    const url = window.prompt(
      "Link address (https:// or mailto:)",
      current ?? "https://",
    );
    if (url === null) return;
    const v = url.trim();
    if (!v) return exec("unlink");
    if (!isSafeLink(v)) {
      window.alert("Links must start with https:// or mailto:");
      return;
    }
    exec("createLink", v);
  };

  const groups: ToolButton[][] = [
    [
      {
        label: "B",
        title: "Bold (Ctrl+B)",
        run: () => exec("bold"),
        state: "bold",
        class: "t-bold",
      },
      {
        label: "I",
        title: "Italic (Ctrl+I)",
        run: () => exec("italic"),
        state: "italic",
        class: "t-italic",
      },
      {
        label: "U",
        title: "Underline (Ctrl+U)",
        run: () => exec("underline"),
        state: "underline",
        class: "t-underline",
      },
      {
        label: "S",
        title: "Strikethrough",
        run: () => exec("strikeThrough"),
        state: "strikeThrough",
        class: "t-strike",
      },
    ],
    [
      {
        label: "• List",
        title: "Bulleted list",
        run: () => exec("insertUnorderedList"),
        state: "insertUnorderedList",
      },
      {
        label: "1. List",
        title: "Numbered list",
        run: () => exec("insertOrderedList"),
        state: "insertOrderedList",
      },
    ],
    [
      { label: "Link", title: "Add or change a link", run: link },
      { label: "Unlink", title: "Remove the link", run: () => exec("unlink") },
    ],
    [
      {
        label: "Left",
        title: "Align left",
        run: () => exec("justifyLeft"),
        state: "justifyLeft",
      },
      {
        label: "Centre",
        title: "Centre",
        run: () => exec("justifyCenter"),
        state: "justifyCenter",
      },
      {
        label: "Right",
        title: "Align right",
        run: () => exec("justifyRight"),
        state: "justifyRight",
      },
      {
        label: "Justify",
        title: "Justify",
        run: () => exec("justifyFull"),
        state: "justifyFull",
      },
    ],
    [
      { label: "―", title: "Divider", run: () => exec("insertHorizontalRule") },
      {
        label: "Clear",
        title: "Clear formatting",
        run: () => {
          exec("removeFormat");
          exec("formatBlock", "p");
        },
      },
    ],
    [
      { label: "Undo", title: "Undo (Ctrl+Z)", run: () => exec("undo") },
      { label: "Redo", title: "Redo (Ctrl+Shift+Z)", run: () => exec("redo") },
    ],
  ];
  const stateful: [HTMLButtonElement, string][] = [];
  const toolbar = h(
    "div",
    {
      class: "rich-toolbar",
      role: "toolbar",
      "aria-label": `${opts.label} formatting`,
    },
    block,
    groups.map((group) =>
      h(
        "span",
        { class: "rich-group" },
        group.map((t) => {
          const b = h(
            "button",
            {
              type: "button",
              class: `rich-btn ${t.class ?? ""}`,
              title: t.title,
              "aria-label": t.title,
            },
            t.label,
          );
          // Keep the selection in the editor while clicking the toolbar.
          b.addEventListener("mousedown", (e) => e.preventDefault());
          b.addEventListener("click", t.run);
          if (t.state) {
            b.setAttribute("aria-pressed", "false");
            stateful.push([b, t.state]);
          }
          return b;
        }),
      ),
    ),
  );

  const refresh = () => {
    if (!area.contains(document.getSelection()?.anchorNode ?? null)) return;
    for (const [b, state] of stateful) {
      let on = false;
      try {
        on = commandState(state);
      } catch {
        on = false;
      }
      b.setAttribute("aria-pressed", String(on));
    }
    const tag = blockTagAtSelection(area);
    block.value =
      tag === "h2" || tag === "h3" || tag === "blockquote" ? tag : "p";
  };
  const changed = () => {
    markEmpty();
    refresh();
    opts.onChange?.();
  };

  area.addEventListener("focus", () => {
    try {
      editCommand("defaultParagraphSeparator", "p");
    } catch {
      // Older browsers: divs, which read back as paragraphs anyway.
    }
  });
  area.addEventListener("input", changed);
  area.addEventListener("keyup", refresh);
  area.addEventListener("mouseup", refresh);
  area.addEventListener("paste", (e) => {
    e.preventDefault();
    insertClean(e.clipboardData);
    changed();
  });
  area.addEventListener("drop", (e) => {
    e.preventDefault();
    insertClean(e.dataTransfer);
    changed();
  });

  return {
    el: h(
      "div",
      { class: "field rich-field" },
      h("label", { for: opts.id, onclick: () => area.focus() }, opts.label),
      h("div", { class: "rich" }, toolbar, area),
      opts.hint && h("small", { class: "field-hint" }, opts.hint),
    ),
    read: () => docFromDom(area),
    focus: () => area.focus(),
    set: (doc) => {
      area.replaceChildren(renderRich(doc));
      markEmpty();
    },
    setPlaceholder: (text) => {
      const t = text.trim();
      area.dataset.placeholder = t || EDITOR_PROMPT;
    },
  };
}

/** Pasted or dropped content, kept only as far as the allow-list goes. */
function insertClean(data: DataTransfer | null): void {
  if (!data) return;
  const html = data.getData("text/html");
  if (html) {
    // DOMParser makes an inert document: nothing in it runs or loads.
    const parsed = new DOMParser().parseFromString(html, "text/html");
    const holder = document.createElement("div");
    holder.appendChild(renderRich(docFromDom(parsed.body)));
    if (holder.childNodes.length) {
      editCommand("insertHTML", holder.innerHTML);
      return;
    }
  }
  const text = data.getData("text/plain");
  if (text) editCommand("insertText", text);
}

/*
 * The browser's editing commands. They're marked deprecated, but browsers
 * have no replacement for editing rich text in place: they're what keeps
 * formatting, lists, links, paste and undo working without an editor
 * library. Every use goes through these two.
 */
function editCommand(command: string, value?: string): void {
  document.execCommand(command, false, value); // NOSONAR: no replacement API
}

function commandState(command: string): boolean {
  return document.queryCommandState(command); // NOSONAR: no replacement API
}

function blockTagAtSelection(area: HTMLElement): string {
  let node: Node | null = document.getSelection()?.anchorNode ?? null;
  while (node && node !== area) {
    if (node instanceof HTMLElement) {
      const tag = node.tagName.toLowerCase();
      if (["p", "h2", "h3", "blockquote", "li", "div"].includes(tag))
        return tag;
    }
    node = node.parentNode;
  }
  return "p";
}

function linkAtSelection(area: HTMLElement): string | null {
  let node: Node | null = document.getSelection()?.anchorNode ?? null;
  while (node && node !== area) {
    if (node instanceof HTMLAnchorElement) return node.getAttribute("href");
    node = node.parentNode;
  }
  return null;
}

// ─── Pills ───

export interface PillInput {
  el: HTMLElement;
  read(): string[];
  input: HTMLTextAreaElement;
}

/**
 * A list as pills: typing ";" or pressing Enter turns what's typed into a
 * pill straight away; × or Backspace in the empty box removes one. Text
 * still in the box when it loses focus becomes a pill too. Long (pasted) text
 * wraps and the box grows, so ";" can be typed anywhere in it.
 */
export function pillInput(opts: {
  id: string;
  label: string;
  initial: string[];
  hint?: string;
  max?: number;
  quiet?: boolean;
  onChange?: () => void;
}): PillInput {
  const values: string[] = [];
  const max = opts.max ?? 30;
  const pills = h("span", { class: "pill-list" });
  const input = h("textarea", {
    id: opts.id,
    class: "pill-text pill-area",
    rows: 1,
    autocomplete: "off",
    placeholder: "Type, then ; or Enter",
  });
  const box = h(
    "div",
    {
      class: "pill-box",
      onclick: () => input.focus(),
      // Clicking beside the text or on a pill's × mustn't blur the box, which
      // would turn unfinished text into a pill.
      onmousedown: (e: Event) => {
        if (e.target !== input) e.preventDefault();
      },
    },
    pills,
    input,
  );
  /** Text too long for the space beside the pills gets its own full rows. */
  const fit = () => {
    input.classList.remove("pill-area-long");
    input.style.height = "";
    if (!input.value || input.scrollHeight <= input.clientHeight) return;
    input.classList.add("pill-area-long");
    input.style.height = `${input.scrollHeight}px`;
  };

  const render = () => {
    replace(
      pills,
      values.map((v, i) =>
        h(
          "span",
          { class: `pill${opts.quiet ? " pill-quiet" : ""}` },
          v,
          h(
            "button",
            {
              type: "button",
              class: "pill-x",
              "aria-label": `Remove ${v}`,
              onclick: (e: Event) => {
                e.stopPropagation();
                values.splice(i, 1);
                render();
                opts.onChange?.();
                input.focus();
              },
            },
            "×",
          ),
        ),
      ),
    );
  };
  const add = (raw: string): boolean => {
    const v = raw.trim().replace(/\s+/g, " ");
    if (!v || values.length >= max) return false;
    if (values.some((x) => x.toLowerCase() === v.toLowerCase())) return false;
    values.push(v.slice(0, 80));
    return true;
  };
  const commit = (parts: string[]) => {
    let any = false;
    for (const p of parts) any = add(p) || any;
    if (any) {
      render();
      opts.onChange?.();
    }
  };

  input.addEventListener("input", () => {
    if (input.value.includes(";")) {
      const parts = input.value.split(";");
      const rest = parts.pop() ?? "";
      // Setting the value moves the cursor to the end; keep it in place.
      const removed = input.value.length - rest.length;
      const caret = Math.max(0, input.selectionStart - removed);
      input.value = rest;
      input.setSelectionRange(caret, caret);
      commit(parts);
    }
    fit();
  });
  input.addEventListener("keydown", (e) => {
    if (e.key === "Enter") {
      e.preventDefault();
      commit([input.value]);
      input.value = "";
      fit();
    } else if (e.key === "Backspace" && input.value === "" && values.length) {
      values.pop();
      render();
      opts.onChange?.();
    }
  });
  input.addEventListener("blur", () => {
    if (!input.value.trim()) return;
    commit([input.value]);
    input.value = "";
    fit();
  });

  for (const v of opts.initial) add(v);
  render();
  return {
    el: h(
      "div",
      { class: "field pill-field" },
      h("label", { for: opts.id }, opts.label),
      box,
      opts.hint && h("small", { class: "field-hint" }, opts.hint),
    ),
    read: () => {
      // Include what's still typed, as a blur would.
      const pending = input.value.trim().replace(/\s+/g, " ");
      return pending &&
        !values.some((x) => x.toLowerCase() === pending.toLowerCase())
        ? [...values, pending]
        : [...values];
    },
    input,
  };
}

// ─── Picker ───

export interface Picked {
  id: string;
  name: string;
  /** What tells it apart in the list (dates, a note, completeness). */
  detail?: string | null;
}

export interface Picker {
  el: HTMLElement;
  read(): Picked[];
  set(items: Picked[]): void;
  input: HTMLInputElement;
}

/**
 * Type to find an author or series and pick it from the list. The list's
 * last option adds a new one (through [create], which opens its form) and
 * picks it. [multiple] keeps several, as pills; otherwise picking replaces.
 */
export function recordPicker(opts: {
  id: string;
  label: string;
  noun: string;
  multiple: boolean;
  initial: Picked[];
  find: (text: string) => Promise<Picked[]>;
  /** Absent: only existing ones can be picked. */
  create?: (name: string) => Promise<Picked | null>;
  placeholder?: string;
  hint?: string;
  hideLabel?: boolean;
  onChange?: () => void;
}): Picker {
  let picked: Picked[] = [...opts.initial];
  const listId = `${opts.id}-list`;
  const chips = h("span", { class: "pill-list" });
  const input = h("input", {
    id: opts.id,
    class: "pill-text",
    autocomplete: "off",
    role: "combobox",
    "aria-autocomplete": "list",
    "aria-expanded": "false",
    "aria-controls": listId,
    placeholder: opts.placeholder ?? `Type a name`,
    "aria-label": opts.hideLabel ? opts.label : undefined,
  });
  const list = h("ul", {
    id: listId,
    class: "picker-list",
    role: "listbox",
    hidden: true,
  });
  const box = h(
    "div",
    { class: "pill-box picker-box", onclick: () => input.focus() },
    chips,
    input,
  );

  type Option = { el: HTMLLIElement; choose: () => void };
  let options: Option[] = [];
  let active = -1;
  let timer: number | undefined;
  let asked = 0;

  const render = () => {
    replace(
      chips,
      picked.map((p, i) =>
        h(
          "span",
          { class: "pill pill-record" },
          p.name,
          p.detail && h("span", { class: "pill-detail" }, ` · ${p.detail}`),
          h(
            "button",
            {
              type: "button",
              class: "pill-x",
              "aria-label": `Remove ${p.name}`,
              onclick: (e: Event) => {
                e.stopPropagation();
                picked.splice(i, 1);
                render();
                opts.onChange?.();
                input.focus();
              },
            },
            "×",
          ),
        ),
      ),
    );
    input.hidden = !opts.multiple && picked.length > 0;
  };

  const close = () => {
    list.hidden = true;
    input.setAttribute("aria-expanded", "false");
    input.removeAttribute("aria-activedescendant");
    active = -1;
  };
  const highlight = (i: number) => {
    options.forEach((o, n) =>
      o.el.setAttribute("aria-selected", String(n === i)),
    );
    active = i;
    const el = options[i]?.el;
    if (el) {
      input.setAttribute("aria-activedescendant", el.id);
      el.scrollIntoView?.({ block: "nearest" });
    }
  };
  const choose = (p: Picked) => {
    if (!picked.some((x) => x.id === p.id))
      picked = opts.multiple ? [...picked, p] : [p];
    input.value = "";
    close();
    render();
    opts.onChange?.();
    if (opts.multiple) input.focus();
  };
  const show = (items: Picked[] | null, text: string, error?: string) => {
    options = [];
    const lis: HTMLElement[] = [];
    const option = (content: (Node | string)[], run: () => void, cls = "") => {
      const el = h(
        "li",
        {
          id: `${listId}-${options.length}`,
          class: `picker-option ${cls}`,
          role: "option",
          "aria-selected": "false",
        },
        content,
      );
      el.addEventListener("mousedown", (e) => {
        e.preventDefault();
        run();
      });
      options.push({ el, choose: run });
      lis.push(el);
    };
    if (items === null && !error)
      lis.push(h("li", { class: "picker-note" }, "Searching…"));
    if (error) lis.push(h("li", { class: "picker-note" }, error));
    const fresh = (items ?? []).filter(
      (p) => !picked.some((x) => x.id === p.id),
    );
    for (const p of fresh)
      option(
        [
          h("span", {}, p.name),
          p.detail ? h("span", { class: "muted small" }, ` · ${p.detail}`) : "",
        ],
        () => choose(p),
      );
    if (items !== null && fresh.length === 0 && !error)
      lis.push(
        h("li", { class: "picker-note" }, `No ${opts.noun} called that yet.`),
      );
    const { create } = opts;
    if (create)
      option(
        [`+ Add “${text}” as a new ${opts.noun}`],
        () => {
          close();
          void create(text).then((p) => {
            if (p) choose(p);
            else input.focus();
          });
        },
        "picker-add",
      );
    replace(list, lis);
    list.hidden = false;
    input.setAttribute("aria-expanded", "true");
    highlight(fresh.length ? 0 : options.length - 1);
  };

  const search = () => {
    const text = input.value.trim();
    window.clearTimeout(timer);
    if (!text) return close();
    show(null, text);
    const ticket = ++asked;
    timer = window.setTimeout(() => {
      opts.find(text).then(
        (items) => ticket === asked && show(items, text),
        (e: unknown) =>
          ticket === asked &&
          show([], text, `Couldn't search: ${describeError(e)}`),
      );
    }, 200);
  };

  input.addEventListener("input", search);
  input.addEventListener("focus", () => {
    if (input.value.trim()) search();
  });
  input.addEventListener("blur", () => window.setTimeout(close, 120));
  input.addEventListener("keydown", (e) => {
    if (e.key === "ArrowDown" && !list.hidden) {
      e.preventDefault();
      highlight(Math.min(active + 1, options.length - 1));
    } else if (e.key === "ArrowUp" && !list.hidden) {
      e.preventDefault();
      highlight(Math.max(active - 1, 0));
    } else if (e.key === "Enter") {
      // Never submit the form from here.
      e.preventDefault();
      if (!list.hidden) options[active]?.choose();
    } else if (e.key === "Escape") {
      close();
    } else if (
      e.key === "Backspace" &&
      input.value === "" &&
      opts.multiple &&
      picked.length
    ) {
      picked.pop();
      render();
      opts.onChange?.();
    }
  });

  render();
  return {
    el: h(
      "div",
      { class: "field picker-field" },
      !opts.hideLabel && h("label", { for: opts.id }, opts.label),
      h("div", { class: "picker" }, box, list),
      opts.hint && h("small", { class: "field-hint" }, opts.hint),
    ),
    read: () => [...picked],
    set: (items) => {
      picked = [...items];
      render();
    },
    input,
  };
}

// ─── Dialog with a form ───

/**
 * A modal dialog showing what [build] makes. [build] gets `done`: call it
 * with a value to close the dialog and resolve with that value. Closing it
 * any other way (Cancel, Escape) resolves null.
 */
export function formDialog<T>(
  title: string,
  build: (done: (value: T) => void) => HTMLElement,
): Promise<T | null> {
  return new Promise((resolve) => {
    let result: T | null = null;
    const close = h(
      "button",
      {
        type: "button",
        class: "btn btn-quiet btn-small",
        "aria-label": "Close",
      },
      "Close",
    );
    const dialog = h(
      "dialog",
      { class: "dialog dialog-wide" },
      h("header", { class: "dialog-head" }, h("h2", {}, title), close),
    );
    dialog.appendChild(
      build((value) => {
        result = value;
        dialog.close();
      }),
    );
    close.addEventListener("click", () => dialog.close());
    dialog.addEventListener("close", () => {
      resolve(result);
      dialog.remove();
    });
    document.body.appendChild(dialog);
    if (typeof dialog.showModal === "function") dialog.showModal();
    else dialog.setAttribute("open", "");
  });
}

// ─── Cover preview ───

/** A cover image that follows [input] as a link is typed or pasted. */
export function coverPreview(
  input: HTMLInputElement,
  fallback: () => string = () => "",
  onChange?: () => void,
  emptyLabel = "No cover yet",
): HTMLElement {
  const frame = h("div", { class: "cover-preview" });
  let timer: number | undefined;
  const update = () => {
    const url = input.value.trim() || fallback();
    if (!url.startsWith("https://")) {
      replace(
        frame,
        h(
          "div",
          { class: "cover-preview-empty" },
          url ? "Links must start with https://" : emptyLabel,
        ),
      );
      return;
    }
    const img = h("img", {
      src: url,
      alt: "Cover preview",
      referrerpolicy: "no-referrer",
    });
    img.addEventListener("error", () =>
      replace(
        frame,
        h("div", { class: "cover-preview-empty" }, "Couldn't load that image"),
      ),
    );
    replace(frame, img);
  };
  input.addEventListener("input", () => {
    window.clearTimeout(timer);
    timer = window.setTimeout(() => {
      update();
      onChange?.();
    }, 300);
  });
  // When the fallback changes (e.g. the cover an edition starts from).
  frame.addEventListener("refresh", update);
  update();
  return frame;
}
