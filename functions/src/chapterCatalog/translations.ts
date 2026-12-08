import type { EditionText } from "../catalog/types";
import type { ChapterBook, ChapterEdition } from "./store";

/**
 * A book's own title, subtitle and description are in its original language
 * (`language`). An edition in another language is a translation, with its own.
 */

type Book = Pick<
  ChapterBook,
  | "title"
  | "subtitle"
  | "description"
  | "descriptionRich"
  | "coverUrl"
  | "language"
  | "defaultEditionId"
  | "editions"
> &
  Partial<Pick<ChapterBook, "partOf">>;

const codeOf = (language: string | null | undefined) =>
  language?.trim().toLowerCase() ?? "";

const isEnglish = (language: string | null | undefined) =>
  ["en", "eng", "english"].includes(codeOf(language));

/** Both languages known and different. */
export function isTranslation(
  language: string | null | undefined,
  original: string | null | undefined,
): boolean {
  const a = codeOf(language);
  const b = codeOf(original);
  return a !== "" && b !== "" && a !== b;
}

/** What [edition] is called and about; the book's unless it's a translation. */
export function textOf(book: Book, edition: ChapterEdition | null) {
  const own =
    edition && isTranslation(edition.language, book.language) ? edition : null;
  const { description, descriptionRich } = own ?? book;
  // A part without a description has the single volume's.
  const about = description ? { description, descriptionRich } : book.partOf;
  const text: EditionText = {
    // One saved before translations needed their own title may lack it.
    title: own?.title ?? book.title,
    subtitle: (own ?? book).subtitle ?? null,
    description: about?.description ?? null,
    descriptionRich: about?.descriptionRich ?? null,
  };
  return text;
}

/**
 * The translation that stands for [book] in lists: an English edition of a
 * book first published in another language, picked as the app picks the
 * edition it shows first. Null: the book's own details.
 */
export function shownTranslation(book: Book): ChapterEdition | null {
  if (!codeOf(book.language) || isEnglish(book.language)) return null;
  const english = book.editions.filter((e) => isEnglish(e.language));
  return (
    english.find((e) => e.id === book.defaultEditionId) ??
    english.find((e) => e.pageCount) ??
    english[0] ??
    null
  );
}

/** The cover that stands for [book]; a part without one has the book's. */
export function coverOf(book: Book): string | null {
  return (
    shownTranslation(book)?.coverUrl ??
    book.coverUrl ??
    book.partOf?.coverUrl ??
    null
  );
}

/**
 * Pages of the edition that stands for [book], else of the first that has
 * them. Pages are edited on editions; the book's own are from when it was added.
 */
export function pagesOf(book: Book & Pick<ChapterBook, "pageCount">) {
  const lead =
    shownTranslation(book) ??
    book.editions.find((e) => e.id === book.defaultEditionId);
  return (
    lead?.pageCount ??
    book.editions.find((e) => e.pageCount)?.pageCount ??
    book.pageCount
  );
}

/**
 * After the original language changed from [before]'s: an edition that only
 * now is a translation showed the book's details, so it keeps them.
 */
export function keepTranslatedText(book: ChapterBook, before: ChapterBook) {
  for (const e of book.editions) {
    if (
      !isTranslation(e.language, book.language) ||
      isTranslation(e.language, before.language)
    )
      continue;
    e.title ??= before.title;
    e.subtitle ??= before.subtitle;
    e.coverUrl ??= before.coverUrl;
    if (!e.description) {
      e.description = before.description;
      e.descriptionRich = before.descriptionRich ?? null;
    }
  }
}
