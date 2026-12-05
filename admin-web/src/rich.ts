import type { RichAlign, RichBlock, RichDocument, RichInline } from "./types";

/**
 * Rich text (descriptions and bios) between the stored document and the
 * page. [renderRich] builds elements from the document, only ever with text
 * nodes and a fixed set of tags. [docFromDom] reads an editor's (or pasted)
 * markup back into a document through an allow-list, so whatever the browser
 * or the clipboard puts there, only headings, paragraphs, quotes, lists,
 * rules, line breaks, bold, italic, underline, strikethrough and https or
 * mailto links survive.
 */

type Marks = Omit<Extract<RichInline, { text: string }>, "text">;

const BLOCK_TAG = {
  paragraph: "p",
  heading2: "h2",
  heading3: "h3",
  quote: "blockquote",
} as const;

/** Elements for [doc], to show it or to load it into the editor. */
export function renderRich(
  doc: RichDocument | null | undefined,
): DocumentFragment {
  const out = document.createDocumentFragment();
  for (const block of doc ?? []) out.appendChild(renderBlock(block));
  return out;
}

function renderBlock(block: RichBlock): HTMLElement {
  if (block.type === "rule") return document.createElement("hr");
  if ("items" in block) {
    const list = document.createElement(
      block.type === "bulletList" ? "ul" : "ol",
    );
    for (const item of block.items) {
      const li = document.createElement("li");
      appendInlines(li, item.content);
      list.appendChild(li);
    }
    return list;
  }
  const el = document.createElement(BLOCK_TAG[block.type]);
  if (block.align) el.style.textAlign = block.align;
  appendInlines(el, block.content);
  return el;
}

function appendInlines(el: HTMLElement, inlines: RichInline[]): void {
  for (const inline of inlines) {
    if ("br" in inline) {
      el.appendChild(document.createElement("br"));
      continue;
    }
    let node: Node = document.createTextNode(inline.text);
    const wrap = (tag: string) => {
      const w = document.createElement(tag);
      w.appendChild(node);
      node = w;
    };
    if (inline.bold) wrap("strong");
    if (inline.italic) wrap("em");
    if (inline.underline) wrap("u");
    if (inline.strike) wrap("s");
    if (inline.link && isSafeLink(inline.link)) {
      const a = document.createElement("a");
      a.href = inline.link;
      a.target = "_blank";
      a.rel = "noopener noreferrer";
      a.appendChild(node);
      node = a;
    }
    el.appendChild(node);
  }
}

export function isSafeLink(url: string): boolean {
  return /^https:\/\/\S+$/i.test(url) || /^mailto:\S+$/i.test(url);
}

/** A document with no text in it (only empty paragraphs or rules) counts as empty. */
export function isEmptyDoc(doc: RichDocument | null | undefined): boolean {
  return plainText(doc ?? []).length === 0;
}

/** The text of [doc], as the server derives it (for previews and checks). */
export function plainText(doc: RichDocument): string {
  const line = (c: RichInline[]) =>
    c.map((i) => ("br" in i ? "\n" : i.text)).join("");
  return doc
    .map((b) => {
      if (b.type === "rule") return "";
      if ("items" in b)
        return b.items
          .map((i, n) =>
            b.type === "bulletList"
              ? `• ${line(i.content)}`
              : `${n + 1}. ${line(i.content)}`,
          )
          .join("\n");
      return line(b.content);
    })
    .map((t) => t.trim())
    .filter(Boolean)
    .join("\n\n");
}

// ─── Reading markup back ───

const HEADING2 = new Set(["H1", "H2"]);
const HEADING3 = new Set(["H3", "H4", "H5", "H6"]);
const BLOCKS = new Set([
  "P",
  "DIV",
  "H1",
  "H2",
  "H3",
  "H4",
  "H5",
  "H6",
  "BLOCKQUOTE",
  "UL",
  "OL",
  "HR",
  "PRE",
  "SECTION",
  "ARTICLE",
  "HEADER",
  "FOOTER",
  "LI",
  "TABLE",
]);
/** Never read: their text isn't part of what anyone wrote. */
const SKIP = new Set([
  "SCRIPT",
  "STYLE",
  "TEMPLATE",
  "NOSCRIPT",
  "IFRAME",
  "OBJECT",
  "SVG",
  "MATH",
  "HEAD",
  "TITLE",
  "META",
  "LINK",
]);

/** The document for the markup inside [root]. */
export function docFromDom(root: Node): RichDocument {
  const blocks: RichBlock[] = [];
  let loose: RichInline[] = [];
  const flush = () => {
    const content = tidy(loose);
    if (content.length) blocks.push({ type: "paragraph", content });
    loose = [];
  };
  for (const child of Array.from(root.childNodes)) {
    if (child instanceof Element && BLOCKS.has(child.tagName)) {
      flush();
      readBlock(child, blocks);
    } else if (!(child instanceof Element && SKIP.has(child.tagName))) {
      readInline(child, {}, loose);
    }
  }
  flush();
  return blocks;
}

function readBlock(el: Element, out: RichBlock[]): void {
  const tag = el.tagName;
  if (SKIP.has(tag)) return;
  if (tag === "HR") {
    out.push({ type: "rule" });
    return;
  }
  if (tag === "UL" || tag === "OL") {
    readList(el, out);
    return;
  }
  // A block holding other blocks (a div around paragraphs): read them in turn.
  if (Array.from(el.children).some((c) => BLOCKS.has(c.tagName))) {
    out.push(...docFromDom(el));
    return;
  }
  const type = blockType(tag);
  const content = tidy(inlinesOf(el));
  if (!content.length) return;
  const align = alignOf(el);
  out.push(align ? { type, align, content } : { type, content });
}

/** A bulleted or numbered list; empty items are left out. */
function readList(el: Element, out: RichBlock[]): void {
  const items = Array.from(el.children)
    .filter((c) => c.tagName === "LI")
    .map((li) => ({ content: tidy(inlinesOf(li)) }))
    .filter((i) => i.content.length > 0);
  if (items.length)
    out.push({
      type: el.tagName === "UL" ? "bulletList" : "orderedList",
      items,
    });
}

function alignOf(el: Element): RichAlign | undefined {
  const raw = (
    (el as HTMLElement).style?.textAlign ||
    el.getAttribute("align") ||
    ""
  ).toLowerCase();
  if (raw === "center" || raw === "right" || raw === "justify") return raw;
  return undefined;
}

function inlinesOf(el: Element): RichInline[] {
  const out: RichInline[] = [];
  for (const c of Array.from(el.childNodes)) readInline(c, {}, out);
  return out;
}

function readInline(node: Node, marks: Marks, out: RichInline[]): void {
  if (node.nodeType === Node.TEXT_NODE) {
    const text = (node.textContent ?? "").replace(/\s+/g, " ");
    if (text) out.push({ text, ...marks });
    return;
  }
  if (!(node instanceof Element) || SKIP.has(node.tagName)) return;
  const tag = node.tagName;
  if (tag === "BR") {
    out.push({ br: true });
    return;
  }
  const next: Marks = { ...marks };
  const style = (node as HTMLElement).style;
  if (
    tag === "B" ||
    tag === "STRONG" ||
    Number(style?.fontWeight) >= 600 ||
    style?.fontWeight === "bold"
  )
    next.bold = true;
  if (tag === "I" || tag === "EM" || style?.fontStyle === "italic")
    next.italic = true;
  if (tag === "U" || style?.textDecoration?.includes("underline"))
    next.underline = true;
  if (
    tag === "S" ||
    tag === "STRIKE" ||
    tag === "DEL" ||
    style?.textDecoration?.includes("line-through")
  )
    next.strike = true;
  if (tag === "A") {
    const href = node.getAttribute("href")?.trim() ?? "";
    if (isSafeLink(href)) next.link = href;
  }
  for (const c of Array.from(node.childNodes)) readInline(c, next, out);
}

const sameMarks = (a: Marks, b: Marks) =>
  !!a.bold === !!b.bold &&
  !!a.italic === !!b.italic &&
  !!a.underline === !!b.underline &&
  !!a.strike === !!b.strike &&
  (a.link ?? "") === (b.link ?? "");

/** Joins runs with the same marks and trims space at the ends and around breaks. */
function tidy(inlines: RichInline[]): RichInline[] {
  const out: RichInline[] = [];
  for (const i of inlines) {
    const last = out.at(-1);
    if (last && !("br" in last) && !("br" in i) && sameMarks(last, i)) {
      out[out.length - 1] = { ...last, text: last.text + i.text };
    } else out.push({ ...i });
  }
  // A trailing break is how editors keep an empty line open: drop it.
  while (out.length && "br" in out.at(-1)!) out.pop();
  const trimAt = (index: number, side: "start" | "end") => {
    const run = out[index];
    if (!run || "br" in run) return;
    run.text = side === "start" ? run.text.trimStart() : run.text.trimEnd();
  };
  trimAt(0, "start");
  trimAt(out.length - 1, "end");
  out.forEach((run, n) => {
    if ("br" in run) {
      trimAt(n - 1, "end");
      trimAt(n + 1, "start");
    }
  });
  return out.filter((r) => "br" in r || r.text.length > 0);
}

/** Plain text as paragraphs (a blank line starts one), as the server does it. */
export function docFromPlain(text: string | null | undefined): RichDocument {
  return (text ?? "")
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

/** The document a record keeps, or its plain text as paragraphs for older records. */
export function storedDoc(
  rich: RichDocument | null | undefined,
  plain: string | null | undefined,
): RichDocument {
  return rich?.length ? rich : docFromPlain(plain);
}

/** The block a pasted or typed element becomes. */
function blockType(
  tag: string,
): "heading2" | "heading3" | "quote" | "paragraph" {
  if (HEADING2.has(tag)) return "heading2";
  if (HEADING3.has(tag)) return "heading3";
  if (tag === "BLOCKQUOTE") return "quote";
  return "paragraph";
}
