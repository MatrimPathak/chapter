// @vitest-environment happy-dom
import { describe, expect, it } from "vitest";
import type { EditionSummary } from "../types";
import { editionChipLabel, editionChips, editionCodes } from "./editionChips";

const hardcover: EditionSummary = {
  id: "e1",
  format: "hardcover",
  title: "A Storm of Swords: Steel and Snow",
  isbn13: "9780007447848",
  isbn10: "0007447841",
  asin: null,
  coverUrl: "https://example.com/storm.jpg",
  publishedDate: "2011-03-01",
  language: "en",
};
const audible: EditionSummary = {
  ...hardcover,
  id: "e2",
  format: "audible",
  isbn13: null,
  isbn10: null,
  asin: "B00AAAAAAA",
  publishedDate: null,
};

describe("edition chips", () => {
  it("shows a chip per edition, each with its card", () => {
    const el = editionChips([hardcover, audible])!;
    const chips = [...el.querySelectorAll(".edition-chip")];
    expect(chips.map((c) => c.textContent)).toEqual([
      "Hardcover · 2011",
      "Audible",
    ]);
    const card = el.querySelector(
      `#${chips[0]!.getAttribute("aria-describedby")}`,
    )!;
    expect(card.textContent).toContain("A Storm of Swords: Steel and Snow");
    expect(card.textContent).toContain("ISBN 9780007447848");
    expect(card.querySelector("img")?.getAttribute("src")).toBe(
      hardcover.coverUrl,
    );
  });

  it("names an edition by ISBN-13, else ISBN-10, and by ASIN", () => {
    expect(editionCodes(hardcover)).toEqual([["ISBN", "9780007447848"]]);
    expect(editionCodes({ ...hardcover, isbn13: null })).toEqual([
      ["ISBN", "0007447841"],
    ]);
    expect(editionCodes(audible)).toEqual([["ASIN", "B00AAAAAAA"]]);
    expect(editionChipLabel(audible)).toBe("Audible");
  });

  it("says when there are none, and the phone shows nothing", () => {
    expect(editionChips([])!.textContent).toBe("No editions yet");
    expect(editionChips([], "phone")).toBeNull();
  });
});
