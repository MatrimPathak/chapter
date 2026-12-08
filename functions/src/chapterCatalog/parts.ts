import type { ChapterBook } from "./store";
import { shownTranslation, textOf } from "./translations";

/**
 * A book also published as several, like A Storm of Swords in two parts. Each
 * part is a book with its own editions, linked to the main one, which has the
 * series number and counts as the one book. A part's authors, series, genres
 * and original language are the main book's, kept in step with it.
 */

/** Makes [part] part [number] of [whole], or brings it up to date with it. */
export function inheritFrom(
  part: ChapterBook,
  whole: ChapterBook,
  number: number,
): void {
  const shown = shownTranslation(whole);
  const { title, description, descriptionRich } = textOf(whole, shown);
  part.partOf = {
    bookId: whole.id,
    number,
    title,
    coverUrl: shown?.coverUrl ?? whole.coverUrl,
    description,
    descriptionRich,
  };
  part.authors = structuredClone(whole.authors);
  // Not a main entry, so every count has the main book only.
  part.series = whole.series.map((s) => ({
    ...s,
    isPrimary: false,
    positionLabel: s.positionLabel && `${s.positionLabel}, Part ${number}`,
  }));
  part.genres = [...whole.genres];
  part.language = whole.language;
  if (part.tropes.length === 0) part.tropes = [...whole.tropes];
  if (part.moods.length === 0) part.moods = [...whole.moods];
}

/**
 * The book that stands for [found], all matching one book elsewhere: the only
 * one; else the single volume, since something matching several parts holds
 * the whole story. An id, as the single volume may not be among them.
 */
export function standsFor(
  found: Pick<ChapterBook, "id" | "partOf">[],
): string | null {
  const first = found[0];
  if (!first || found.every((b) => b.id === first.id)) return first?.id ?? null;
  const whole = found.find((b) => !b.partOf);
  return whole?.id ?? first.partOf!.bookId;
}
