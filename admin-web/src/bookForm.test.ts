import { describe, expect, it } from "vitest";

import {
  buildFields,
  initialValues,
  isEmptyEdit,
  isValidPublishedDate,
  MESSAGES,
  type FormValues,
} from "./bookForm";
import type { CatalogWork } from "./types";

const work: CatalogWork = {
  id: "0b5c3c0e-1111-4222-8333-944445555666",
  title: "The Hobbit",
  subtitle: "There and Back Again",
  authors: [{ id: null, name: "J. R. R. Tolkien" }],
  description: "A hobbit goes on a journey.",
  firstPublishedDate: "1937-09-21",
  language: "en",
  genres: ["Fantasy", "Classics"],
  series: [
    { seriesId: null, name: "Collection", position: 9, isPrimary: false },
    { seriesId: "s1", name: "Middle-earth", position: 0.5, isPrimary: true },
  ],
  coverUrl: "https://covers.example/hobbit.jpg",
  pageCount: 310,
  editions: [],
};

const blank = initialValues(null);
const withValues = (
  base: FormValues,
  patch: Partial<FormValues>,
): FormValues => ({ ...base, ...patch });

describe("initialValues", () => {
  it("is blank for a new book, paperback by default", () => {
    expect(blank.title).toBe("");
    expect(blank.format).toBe("paperback");
  });

  it("fills an edit from the book, preferring the primary series", () => {
    const v = initialValues(work);
    expect(v.authors).toBe("J. R. R. Tolkien");
    expect(v.genres).toBe("Fantasy, Classics");
    expect(v.seriesName).toBe("Middle-earth");
    expect(v.seriesPosition).toBe("0.5");
    expect(v.pageCount).toBe("310");
    expect(v.isbn).toBe("");
  });

  it("takes the language as a 2-letter code, so it matches the list", () => {
    expect(initialValues({ ...work, language: "eng" }).language).toBe("en");
    expect(initialValues({ ...work, language: "fre" }).language).toBe("fr");
    expect(initialValues({ ...work, language: null }).language).toBe("");
  });
});

describe("buildFields for a new book", () => {
  it("needs a title", () => {
    const r = buildFields(blank, blank, true);
    expect(r).toEqual({
      ok: false,
      error: MESSAGES.titleNeeded,
      field: "title",
    });
  });

  it("sends every filled field, with lists split and the format only with an ISBN", () => {
    const values = withValues(blank, {
      title: "  Piranesi ",
      authors: "Susanna Clarke, , Someone Else",
      genres: "Fantasy,Mystery",
      seriesName: "House",
      seriesPosition: "2.5",
      pageCount: "272",
      firstPublishedDate: "2020-09",
      coverUrl: "https://c.example/p.jpg",
      isbn: "9781526622433",
      publisher: "Bloomsbury",
      format: "hardcover",
    });
    const r = buildFields(values, blank, true);
    expect(r).toEqual({
      ok: true,
      fields: {
        title: "Piranesi",
        authors: ["Susanna Clarke", "Someone Else"],
        genres: ["Fantasy", "Mystery"],
        series: { name: "House", position: 2.5 },
        pageCount: 272,
        firstPublishedDate: "2020-09",
        coverUrl: "https://c.example/p.jpg",
        isbn: "9781526622433",
        format: "hardcover",
        publisher: "Bloomsbury",
      },
    });
  });

  it("leaves out the format without an ISBN, and the series position can be missing", () => {
    const r = buildFields(
      withValues(blank, { title: "A", seriesName: "S", format: "ebook" }),
      blank,
      true,
    );
    expect(r).toEqual({
      ok: true,
      fields: { title: "A", series: { name: "S", position: null } },
    });
  });

  it.each([
    ["pageCount", "0", MESSAGES.invalidPages],
    ["pageCount", "12.5", MESSAGES.invalidPages],
    ["pageCount", "abc", MESSAGES.invalidPages],
    ["seriesPosition", "-1", MESSAGES.invalidSeriesNumber],
    ["seriesPosition", "two", MESSAGES.invalidSeriesNumber],
    ["firstPublishedDate", "21/09/1937", MESSAGES.invalidDate],
    ["firstPublishedDate", "1937-9", MESSAGES.invalidDate],
    ["firstPublishedDate", "2025-13", MESSAGES.invalidDate],
    ["firstPublishedDate", "2025-00-10", MESSAGES.invalidDate],
    ["firstPublishedDate", "2025-13-40", MESSAGES.invalidDate],
    ["firstPublishedDate", "2025-02-30", MESSAGES.invalidDate],
    ["firstPublishedDate", "2023-02-29", MESSAGES.invalidDate],
    ["firstPublishedDate", "2025-04-31", MESSAGES.invalidDate],
    ["firstPublishedDate", "2025-04-00", MESSAGES.invalidDate],
    ["coverUrl", "http://insecure.example/c.jpg", MESSAGES.invalidCover],
  ] as const)("refuses %s = %s", (field, value, message) => {
    const r = buildFields(
      withValues(blank, { title: "T", [field]: value }),
      blank,
      true,
    );
    expect(r).toEqual({ ok: false, error: message, field });
  });

  it("accepts a year alone and a whole-number series position", () => {
    const r = buildFields(
      withValues(blank, {
        title: "T",
        firstPublishedDate: "1999",
        seriesName: "S",
        seriesPosition: "3",
      }),
      blank,
      true,
    );
    expect(r.ok && r.fields).toMatchObject({
      firstPublishedDate: "1999",
      series: { name: "S", position: 3 },
    });
  });
});

describe("isValidPublishedDate", () => {
  it.each([
    "1937",
    "1937-09",
    "1937-09-21",
    "2024-02-29",
    "2000-02-29",
    "2025-12-31",
  ])("accepts %s", (d) => expect(isValidPublishedDate(d)).toBe(true));
  it.each(["1900-02-29", "2025-02-29", "2025-06-31", "2025-1-01", "37", ""])(
    "refuses %s",
    (d) => expect(isValidPublishedDate(d)).toBe(false),
  );
});

describe("buildFields for an edit", () => {
  const initial = initialValues(work);

  it("sends nothing when nothing changed", () => {
    const r = buildFields(initial, initial, false);
    expect(r.ok && isEmptyEdit(r.fields)).toBe(true);
  });

  it("ignores whitespace-only changes", () => {
    const r = buildFields(
      withValues(initial, { title: " The Hobbit  " }),
      initial,
      false,
    );
    expect(r.ok && r.fields).toEqual({});
  });

  it("sends only what changed", () => {
    const r = buildFields(
      withValues(initial, {
        title: "The Hobbit (Illustrated)",
        genres: "Fantasy",
      }),
      initial,
      false,
    );
    expect(r).toEqual({
      ok: true,
      fields: { title: "The Hobbit (Illustrated)", genres: ["Fantasy"] },
    });
  });

  it("clears emptied fields with null", () => {
    const r = buildFields(
      withValues(initial, {
        subtitle: "",
        description: "",
        coverUrl: "",
        language: "",
        firstPublishedDate: "",
        pageCount: "",
        seriesName: "",
        seriesPosition: "",
      }),
      initial,
      false,
    );
    expect(r).toEqual({
      ok: true,
      fields: {
        subtitle: null,
        description: null,
        firstPublishedDate: null,
        language: null,
        coverUrl: null,
        pageCount: null,
        series: null,
      },
    });
  });

  it("sends the whole series when only its number changed", () => {
    const r = buildFields(
      withValues(initial, { seriesPosition: "1" }),
      initial,
      false,
    );
    expect(r).toEqual({
      ok: true,
      fields: { series: { name: "Middle-earth", position: 1 } },
    });
  });

  it("still needs a title", () => {
    const r = buildFields(withValues(initial, { title: "  " }), initial, false);
    expect(r.ok).toBe(false);
  });

  it("adds an edition when an ISBN is typed", () => {
    const r = buildFields(
      withValues(initial, {
        isbn: "9780261103344",
        publisher: "HarperCollins",
        format: "paperback",
      }),
      initial,
      false,
    );
    expect(r).toEqual({
      ok: true,
      fields: {
        isbn: "9780261103344",
        format: "paperback",
        publisher: "HarperCollins",
      },
    });
  });
});
