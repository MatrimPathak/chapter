/**
 * Rich text for Chapter's catalogue (descriptions and bios), kept as a small
 * structured document rather than HTML: blocks and marks from a fixed list,
 * checked by [RichDoc] before it is saved. Nothing outside the list can be
 * stored, so nothing needs sanitizing when it is shown, and its plain text
 * ([plainTextOf]) feeds search and readers that show plain text.
 */
import { z } from "zod";

/** A run of text with its marks, or a line break. */
export type RichInline =
  | {
      text: string;
      bold?: true;
      italic?: true;
      underline?: true;
      strike?: true;
      /** https:// or mailto: only. */
      link?: string;
    }
  | { br: true };

export type RichAlign = "left" | "center" | "right" | "justify";

/** A list item. An object, not a bare array: Firestore can't keep a list inside a list. */
export interface RichListItem {
  content: RichInline[];
}

export type RichBlock =
  | {
      type: "paragraph" | "heading2" | "heading3" | "quote";
      align?: RichAlign;
      content: RichInline[];
    }
  | { type: "bulletList" | "orderedList"; items: RichListItem[] }
  | { type: "rule" };

export type RichDocument = RichBlock[];

const MAX_BLOCKS = 500;
const MAX_TEXT = 20_000;

const yes = z.literal(true).optional();
const link = z
  .string()
  .max(2048)
  .refine(
    (u) => /^https:\/\/[^\s]+$/i.test(u) || /^mailto:[^\s]+$/i.test(u),
    "Links must start with https:// or mailto:",
  );

const Inline: z.ZodType<RichInline> = z.union([
  z
    .object({
      text: z.string().min(1).max(MAX_TEXT),
      bold: yes,
      italic: yes,
      underline: yes,
      strike: yes,
      link: link.optional(),
    })
    .strict(),
  z.object({ br: z.literal(true) }).strict(),
]);

const Block: z.ZodType<RichBlock> = z.union([
  z
    .object({
      type: z.enum(["paragraph", "heading2", "heading3", "quote"]),
      align: z.enum(["left", "center", "right", "justify"]).optional(),
      content: z.array(Inline).max(2000),
    })
    .strict(),
  z
    .object({
      type: z.enum(["bulletList", "orderedList"]),
      items: z
        .array(z.object({ content: z.array(Inline).max(2000) }).strict())
        .min(1)
        .max(500),
    })
    .strict(),
  z.object({ type: z.literal("rule") }).strict(),
]);

/** The schema every stored rich document must match. */
export const RichDoc = z
  .array(Block)
  .max(MAX_BLOCKS)
  .refine(
    (doc) => plainTextOf(doc).length <= MAX_TEXT,
    `Keep it under ${MAX_TEXT.toLocaleString("en")} characters.`,
  );

function lineOf(content: RichInline[]): string {
  return content.map((i) => ("br" in i ? "\n" : i.text)).join("");
}

/** The document's text: blocks separated by a blank line, list items by "• " or "1. ". */
export function plainTextOf(doc: RichDocument): string {
  return doc
    .map((b) => {
      if (b.type === "rule") return "";
      if ("items" in b)
        return b.items
          .map((i, n) =>
            b.type === "bulletList"
              ? `• ${lineOf(i.content)}`
              : `${n + 1}. ${lineOf(i.content)}`,
          )
          .join("\n");
      return lineOf(b.content);
    })
    .map((t) => t.trim())
    .filter((t) => t.length > 0)
    .join("\n\n");
}

/** Plain text as paragraphs: a blank line starts a new one, a single line break stays. */
export function docFromPlain(text: string): RichDocument {
  return text
    .replace(/\r\n?/g, "\n")
    .split(/\n\s*\n/)
    .map((p) => p.trim())
    .filter((p) => p.length > 0)
    .map((p) => ({
      type: "paragraph" as const,
      content: p
        .split("\n")
        .flatMap((line, i): RichInline[] =>
          i === 0 ? [{ text: line }] : [{ br: true }, { text: line }],
        )
        .filter((inline) => "br" in inline || inline.text.length > 0),
    }));
}

/**
 * The plain and rich values to store for a text field, from what was sent:
 * the rich document wins (its text becomes the plain value); plain text alone
 * becomes paragraphs; null clears both; undefined leaves both as they are.
 */
export function richValues(
  plain: string | null | undefined,
  rich: RichDocument | null | undefined,
): { plain: string | null; rich: RichDocument | null } | undefined {
  if (rich !== undefined) {
    if (rich === null) return { plain: null, rich: null };
    const text = plainTextOf(rich);
    return text ? { plain: text, rich } : { plain: null, rich: null };
  }
  if (plain === undefined) return undefined;
  const text = plain?.trim() ?? "";
  return text
    ? { plain: text, rich: docFromPlain(text) }
    : { plain: null, rich: null };
}
