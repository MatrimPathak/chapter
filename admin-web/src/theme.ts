import { h } from "./dom";

/**
 * Light and dark mode. The page follows the device's setting until the
 * toggle is used; the choice is then kept in this browser. The theme is the
 * `data-theme` attribute on <html>, which the styles key on (index.html
 * sets it before the page draws, so it doesn't flash).
 */

export type Theme = "light" | "dark";

const KEY = "chapter-admin-theme";

function stored(): Theme | null {
  try {
    const v = localStorage.getItem(KEY);
    return v === "light" || v === "dark" ? v : null;
  } catch {
    return null;
  }
}

function system(): Theme {
  return typeof matchMedia === "function" &&
    matchMedia("(prefers-color-scheme: dark)").matches
    ? "dark"
    : "light";
}

export function currentTheme(): Theme {
  return document.documentElement.dataset.theme === "dark" ? "dark" : "light";
}

function apply(theme: Theme): void {
  document.documentElement.dataset.theme = theme;
  document.dispatchEvent(new CustomEvent("themechange", { detail: theme }));
}

/** Sets the theme, and follows the device's until a choice is made. */
export function initTheme(): void {
  apply(stored() ?? system());
  if (typeof matchMedia !== "function") return;
  matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => {
    if (!stored()) apply(system());
  });
}

export function setTheme(theme: Theme): void {
  try {
    localStorage.setItem(KEY, theme);
  } catch {
    // Private mode: the choice lasts until the page is closed.
  }
  apply(theme);
}

/** A button that switches between light and dark mode. */
export function themeToggle(): HTMLButtonElement {
  const button = h("button", {
    class: "btn btn-small btn-quiet theme-toggle",
    type: "button",
  }) as HTMLButtonElement;
  const label = () => {
    const dark = currentTheme() === "dark";
    button.textContent = dark ? "☀ Light mode" : "☾ Dark mode";
    button.setAttribute(
      "aria-label",
      dark ? "Switch to light mode" : "Switch to dark mode",
    );
  };
  button.addEventListener("click", () =>
    setTheme(currentTheme() === "dark" ? "light" : "dark"),
  );
  document.addEventListener("themechange", label);
  label();
  return button;
}
