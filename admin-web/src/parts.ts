import type {
  ChapterBook,
  ChapterBookSummary,
  ChapterSeriesPage,
} from "./types";

/**
 * A book also published as several, like A Storm of Swords in two parts. In
 * the app they are one book: the single volume, or its parts.
 */

type Entry = ChapterSeriesPage["entries"][number];

/** The parts of [book] in a series, in order. */
export function partsIn(entries: Entry[], book: ChapterBookSummary): Entry[] {
  return entries.filter((e) => e.book.partOf === book.id);
}

/** Whether readers see [whole]'s parts first: only those can be had. */
function onlyParts(entries: Entry[], whole: ChapterBookSummary): boolean {
  return (
    whole.editionCount === 0 &&
    partsIn(entries, whole).some((e) => (e.book.editionCount ?? 0) > 0)
  );
}

/**
 * The entries a reader without any of the books sees: the single volume or
 * its parts, not both. [open] is the book whose page it is, as that version
 * is the one shown.
 */
export function shownEntries(
  entries: Entry[],
  open?: { id?: string | undefined; partOf?: string | null | undefined },
): Entry[] {
  const inParts = (whole: ChapterBookSummary) =>
    open?.partOf === whole.id ||
    (open?.id !== whole.id && onlyParts(entries, whole));
  return entries.filter((e) => {
    if (!e.book.partOf)
      return partsIn(entries, e.book).length === 0 || !inParts(e.book);
    const whole = entries.find((x) => x.book.id === e.book.partOf);
    return !whole || inParts(whole.book);
  });
}

/** The number a new part of [book] gets. */
export function nextPartNumber(book: ChapterBook): number {
  return Math.max(0, ...(book.parts ?? []).map((p) => p.partNumber ?? 0)) + 1;
}

/** A whole number from 1 to 100, or null. */
export function partNumberFrom(text: string): number | null {
  const n = Number(text.trim());
  return Number.isInteger(n) && n >= 1 && n <= 100 ? n : null;
}
