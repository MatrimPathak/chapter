import { beforeEach, describe, expect, it } from "vitest";

import { currentTheme, initTheme, setTheme, themeToggle } from "./theme";

describe("light and dark mode", () => {
  beforeEach(() => {
    localStorage.clear();
    delete document.documentElement.dataset.theme;
  });

  it("keeps the chosen mode and switches with the toggle", () => {
    initTheme();
    setTheme("light");
    const toggle = themeToggle();
    expect(toggle.getAttribute("aria-label")).toBe("Switch to dark mode");
    toggle.click();
    expect(currentTheme()).toBe("dark");
    expect(document.documentElement.dataset.theme).toBe("dark");
    expect(localStorage.getItem("chapter-admin-theme")).toBe("dark");
    expect(toggle.getAttribute("aria-label")).toBe("Switch to light mode");
    // A stored choice wins on the next visit.
    delete document.documentElement.dataset.theme;
    initTheme();
    expect(currentTheme()).toBe("dark");
  });
});
