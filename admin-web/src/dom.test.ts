import { describe, expect, it } from "vitest";

import { cover, h } from "./dom";

describe("h", () => {
  it("treats strings as text, never markup", () => {
    const el = h("p", {}, "<img src=x onerror=alert(1)>");
    expect(el.children).toHaveLength(0);
    expect(el.textContent).toBe("<img src=x onerror=alert(1)>");
  });

  it("skips null, false and undefined attributes and children", () => {
    const el = h(
      "button",
      { disabled: false, title: null, class: "btn" },
      null,
      false,
      "Go",
    );
    expect(el.hasAttribute("disabled")).toBe(false);
    expect(el.hasAttribute("title")).toBe(false);
    expect(el.className).toBe("btn");
    expect(el.textContent).toBe("Go");
  });

  it("wires event handlers", () => {
    let clicks = 0;
    const el = h("button", { onclick: () => clicks++ });
    el.click();
    expect(clicks).toBe(1);
  });
});

describe("cover", () => {
  it("only loads https images", () => {
    expect(cover("https://c.example/a.jpg", "A").tagName).toBe("IMG");
    expect(cover("http://c.example/a.jpg", "A").tagName).toBe("DIV");
    expect(cover("javascript:alert(1)", "A").tagName).toBe("DIV");
    expect(cover(null, "A").tagName).toBe("DIV");
  });

  it("is square only when asked, as an audiobook's is", () => {
    expect(cover("https://c.example/a.jpg", "A", "sm").className).toBe(
      "cover cover-sm",
    );
    expect(cover("https://c.example/a.jpg", "A", "sm", true).className).toBe(
      "cover cover-sm cover-square",
    );
    expect(cover(null, "A", "lg", true).classList).toContain("cover-square");
  });
});
