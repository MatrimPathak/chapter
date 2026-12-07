import { describe, expect, it } from "vitest";

import {
  docFromDom,
  docFromPlain,
  isEmptyDoc,
  plainText,
  renderRich,
  storedDoc,
} from "./rich";
import type { RichDocument } from "./types";
import { pillInput } from "./views/widgets";

function read(html: string): RichDocument {
  const div = document.createElement("div");
  div.innerHTML = html;
  return docFromDom(div);
}

const full: RichDocument = [
  { type: "heading2", content: [{ text: "Hockey" }] },
  { type: "heading3", align: "center", content: [{ text: "and love" }] },
  {
    type: "paragraph",
    align: "justify",
    content: [
      { text: "Bold", bold: true },
      { text: " " },
      { text: "all", bold: true, italic: true, underline: true, strike: true },
      { br: true },
      { text: "site", link: "https://example.com" },
    ],
  },
  { type: "quote", content: [{ text: "A quote" }] },
  {
    type: "bulletList",
    items: [{ content: [{ text: "One" }] }, { content: [{ text: "Two" }] }],
  },
  { type: "orderedList", items: [{ content: [{ text: "First" }] }] },
  { type: "rule" },
];

describe("rich text", () => {
  it("renders a document and reads it back unchanged", () => {
    const div = document.createElement("div");
    div.appendChild(renderRich(full));
    expect(docFromDom(div)).toEqual(full);
    expect(div.querySelector("a")!.getAttribute("rel")).toBe(
      "noopener noreferrer",
    );
  });

  it("keeps only allowed things from pasted markup", () => {
    expect(
      read(
        `<div><h1 onclick="x()">Title</h1><script>alert(1)</script>` +
          `<p style="color:red">Hi <span style="font-weight:700">there</span>` +
          ` <a href="javascript:alert(1)">bad</a> <img src=x onerror=alert(1)>` +
          `<a href="mailto:a@b.c">mail</a></p><h5>Small</h5></div>`,
      ),
    ).toEqual([
      { type: "heading2", content: [{ text: "Title" }] },
      {
        type: "paragraph",
        content: [
          { text: "Hi " },
          { text: "there", bold: true },
          { text: " bad " },
          { text: "mail", link: "mailto:a@b.c" },
        ],
      },
      { type: "heading3", content: [{ text: "Small" }] },
    ]);
  });

  it("turns loose text into a paragraph and drops empty blocks", () => {
    expect(read("Just text<p></p><p><br></p>")).toEqual([
      { type: "paragraph", content: [{ text: "Just text" }] },
    ]);
    expect(isEmptyDoc(read("<p> </p><hr>"))).toBe(true);
  });

  it("reads plain text as paragraphs, like the server", () => {
    expect(docFromPlain("One\nline\n\nTwo")).toEqual([
      {
        type: "paragraph",
        content: [{ text: "One" }, { br: true }, { text: "line" }],
      },
      { type: "paragraph", content: [{ text: "Two" }] },
    ]);
    expect(storedDoc(null, "Old bio")).toEqual([
      { type: "paragraph", content: [{ text: "Old bio" }] },
    ]);
    expect(storedDoc(full, "ignored")).toBe(full);
    expect(plainText(full)).toContain("• One\n• Two");
  });
});

describe("pills", () => {
  it("adds a pill at each ; and on Enter, and never twice", () => {
    const pills = pillInput({ id: "g", label: "Genres", initial: ["Romance"] });
    const type = (v: string) => {
      pills.input.value = v;
      pills.input.dispatchEvent(new Event("input"));
    };
    type("fantasy;ROMANCE;Sci");
    expect(pills.read()).toEqual(["Romance", "fantasy", "Sci"]);
    expect(pills.input.value).toBe("Sci");
    pills.input.dispatchEvent(new KeyboardEvent("keydown", { key: "Enter" }));
    expect(pills.el.querySelectorAll(".pill")).toHaveLength(3);
    pills.input.dispatchEvent(
      new KeyboardEvent("keydown", { key: "Backspace" }),
    );
    expect(pills.read()).toEqual(["Romance", "fantasy"]);
  });

  it("keeps the cursor in place when ; is typed inside long text", () => {
    const pills = pillInput({ id: "g", label: "Genres", initial: [] });
    const typeAt = (value: string, caret: number) => {
      pills.input.value = value;
      pills.input.setSelectionRange(caret, caret);
      pills.input.dispatchEvent(new Event("input"));
    };
    typeAt("Romance;Sports RomanceSports", 8);
    expect(pills.input.value).toBe("Sports RomanceSports");
    expect(pills.input.selectionStart).toBe(0);
    typeAt("Sports Romance;Sports", 15);
    expect(pills.input.selectionStart).toBe(0);
    expect(pills.read()).toEqual(["Romance", "Sports Romance", "Sports"]);
  });

  it("reads pasted line breaks as spaces", () => {
    const pills = pillInput({ id: "g", label: "Genres", initial: [] });
    pills.input.value = "New\nAdult";
    expect(pills.read()).toEqual(["New Adult"]);
  });
});
