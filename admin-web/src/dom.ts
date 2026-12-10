/**
 * A tiny element builder. Every string becomes a text node, never HTML, so
 * catalog data (titles, report messages) can't inject markup.
 */

type Child = Node | string | number | null | undefined | false;
type Attrs = Record<
  string,
  string | number | boolean | null | undefined | EventListener
>;

export function h<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  attrs: Attrs = {},
  ...children: (Child | Child[])[]
): HTMLElementTagNameMap[K] {
  const el = document.createElement(tag);
  for (const [key, value] of Object.entries(attrs)) {
    if (value == null || value === false) continue;
    if (key.startsWith("on") && typeof value === "function") {
      el.addEventListener(key.slice(2).toLowerCase(), value);
    } else if (key === "class") {
      el.className = String(value);
    } else if (key === "value" && "value" in el) {
      (el as HTMLInputElement).value = String(value);
    } else if (value === true) {
      el.setAttribute(key, "");
    } else {
      el.setAttribute(key, String(value));
    }
  }
  append(el, children);
  return el;
}

function append(el: Node, children: (Child | Child[])[]): void {
  for (const child of children) {
    if (Array.isArray(child)) append(el, child);
    else if (child instanceof Node) el.appendChild(child);
    else if (child != null && child !== false)
      el.appendChild(document.createTextNode(String(child)));
  }
}

/** Replaces [el]'s children. */
export function replace(el: Element, ...children: (Child | Child[])[]): void {
  el.replaceChildren();
  append(el, children);
}

/**
 * A cover image, or a plain block when there's no https cover. 2:3, or 1:1
 * when [square] (an audiobook's).
 */
export function cover(
  url: string | null,
  title: string,
  size = "md",
  square = false,
): HTMLElement {
  const shape = square ? " cover-square" : "";
  if (url?.startsWith("https://")) {
    return h("img", {
      class: `cover cover-${size}${shape}`,
      src: url,
      alt: `Cover of ${title}`,
      loading: "lazy",
      referrerpolicy: "no-referrer",
    });
  }
  return h("div", {
    class: `cover cover-${size}${shape} cover-empty`,
    "aria-hidden": "true",
  });
}

export function spinner(label = "Loading"): HTMLElement {
  return h(
    "div",
    { class: "loading", role: "status" },
    h("span", { class: "spinner" }),
    label,
  );
}

export function errorBox(message: string, retry?: () => void): HTMLElement {
  return h(
    "div",
    { class: "notice notice-error", role: "alert" },
    h("p", {}, message),
    retry &&
      h(
        "button",
        { class: "btn btn-quiet", type: "button", onclick: retry },
        "Try again",
      ),
  );
}

let toastTimer: number | undefined;

/** A short message at the bottom of the screen. */
export function toast(message: string): void {
  let el = document.getElementById("toast");
  if (!el) {
    el = h("div", {
      id: "toast",
      class: "toast",
      role: "status",
      "aria-live": "polite",
    });
    document.body.appendChild(el);
  }
  el.textContent = message;
  el.classList.add("show");
  window.clearTimeout(toastTimer);
  toastTimer = window.setTimeout(() => el!.classList.remove("show"), 3200);
}

/** A yes/no question in a modal dialog. Resolves true on yes. */
export function confirmDialog(opts: {
  title: string;
  body: string;
  confirm: string;
  danger?: boolean;
}): Promise<boolean> {
  return new Promise((resolve) => {
    const dialog = h(
      "dialog",
      { class: "dialog" },
      h("h2", {}, opts.title),
      h("p", {}, opts.body),
      h(
        "div",
        { class: "dialog-actions" },
        h(
          "button",
          {
            class: "btn btn-quiet",
            type: "button",
            value: "no",
            onclick: () => dialog.close("no"),
          },
          "Cancel",
        ),
        h(
          "button",
          {
            class: opts.danger ? "btn btn-danger" : "btn btn-primary",
            type: "button",
            onclick: () => dialog.close("yes"),
          },
          opts.confirm,
        ),
      ),
    );
    dialog.addEventListener("close", () => {
      resolve(dialog.returnValue === "yes");
      dialog.remove();
    });
    document.body.appendChild(dialog);
    if (typeof dialog.showModal === "function") dialog.showModal();
    else resolve(window.confirm(`${opts.title}\n\n${opts.body}`));
  });
}
