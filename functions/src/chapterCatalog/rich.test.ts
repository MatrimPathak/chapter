import { describe, expect, it } from "vitest";

import {
  RichDoc,
  docFromPlain,
  plainTextOf,
  richValues,
  type RichDocument,
} from "./rich";

const doc: RichDocument = [
  { type: "heading2", content: [{ text: "The Deal" }] },
  {
    type: "paragraph",
    align: "center",
    content: [
      { text: "A ", italic: true },
      { text: "hockey", bold: true, link: "https://example.com" },
      { br: true },
      { text: "romance." },
    ],
  },
  { type: "rule" },
  {
    type: "bulletList",
    items: [{ content: [{ text: "Funny" }] }, { content: [{ text: "Warm" }] }],
  },
  { type: "orderedList", items: [{ content: [{ text: "One" }] }] },
  { type: "quote", content: [{ text: "Loved it." }] },
];

describe("rich text", () => {
  it("accepts the blocks and marks on the list", () => {
    expect(RichDoc.parse(doc)).toEqual(doc);
  });

  it("refuses anything else: other blocks, marks, attributes or links", () => {
    const bad: unknown[] = [
      [{ type: "script", content: [] }],
      [{ type: "paragraph", content: [{ text: "x", style: "color:red" }] }],
      [
        {
          type: "paragraph",
          content: [{ text: "x", link: "javascript:alert(1)" }],
        },
      ],
      [
        {
          type: "paragraph",
          content: [{ text: "x", link: "http://example.com" }],
        },
      ],
      [{ type: "paragraph", onclick: "x", content: [] }],
      [{ type: "paragraph", content: [{ text: "x", bold: false }] }],
      [{ type: "paragraph", content: [{ html: "<b>x</b>" }] }],
    ];
    for (const b of bad) expect(RichDoc.safeParse(b).success).toBe(false);
    expect(
      RichDoc.safeParse([
        { type: "paragraph", content: [{ text: "x", link: "mailto:a@b.c" }] },
      ]).success,
    ).toBe(true);
  });

  it("has plain text for search and plain readers", () => {
    expect(plainTextOf(doc)).toBe(
      "The Deal\n\nA hockey\nromance.\n\n• Funny\n• Warm\n\n1. One\n\nLoved it.",
    );
  });

  it("turns plain text into paragraphs, keeping single line breaks", () => {
    expect(docFromPlain("One\ntwo\n\n\nThree")).toEqual([
      {
        type: "paragraph",
        content: [{ text: "One" }, { br: true }, { text: "two" }],
      },
      { type: "paragraph", content: [{ text: "Three" }] },
    ]);
  });

  it("chooses what to store from what was sent", () => {
    expect(richValues(undefined, undefined)).toBeUndefined();
    expect(richValues("Hi", undefined)).toEqual({
      plain: "Hi",
      rich: [{ type: "paragraph", content: [{ text: "Hi" }] }],
    });
    expect(richValues("ignored", doc)?.plain).toBe(plainTextOf(doc));
    expect(richValues(null, undefined)).toEqual({ plain: null, rich: null });
    expect(richValues(undefined, [{ type: "rule" }])).toEqual({
      plain: null,
      rich: null,
    });
  });
});
