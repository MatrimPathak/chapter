import { describe, expect, it } from "vitest";

import {
  AUTHOR_FIELDS,
  BOOK_FIELDS,
  FORM_MESSAGES,
  ambiguityOf,
  audioSeconds,
  buildAuthors,
  authorValues,
  bookValues,
  buildEdition,
  buildFields,
  buildSeries,
  buildSeriesFields,
  driveFileId,
  driveFileIds,
  driveLink,
  editionValues,
  formatDuration,
  isTranslation,
  seriesRows,
  richField,
  sameList,
  seriesValues,
  coverIsSquare,
} from "./chapterForms";
import { ApiError } from "./api";
import type { ChapterBook, ChapterEdition } from "./types";

const edition: ChapterEdition = {
  id: "e1",
  format: "audiobook",
  isbn13: "9780306406157",
  isbn10: "0306406152",
  publisher: "Orbit",
  pageCount: null,
  publishedDate: "2015",
  audioDurationSec: 36_300,
  language: "en",
  coverUrl: null,
};

const book = {
  id: "b1",
  title: "The Deal",
  subtitle: null,
  authors: [{ id: "a1", name: "Elle Kennedy" }],
  description: null,
  firstPublishedDate: "2015",
  language: "en",
  genres: ["Romance"],
  tropes: ["Fake dating"],
  moods: [],
  series: [
    {
      seriesId: "s1",
      name: "Off-Campus",
      position: 1,
      positionLabel: "1",
      isPrimary: true,
    },
    {
      seriesId: "s2",
      name: "Box set",
      position: 1,
      positionLabel: "1-3",
      isPrimary: false,
    },
  ],
  coverUrl: null,
  pageCount: 400,
  defaultEditionId: "e1",
  editions: [edition],
} as unknown as ChapterBook;

describe("book fields", () => {
  it("adding sends every filled field", () => {
    const values = {
      ...bookValues(null),
      title: " The Deal ",
      firstPublishedDate: "2015",
      coverUrl: "https://x/c.jpg",
    };
    expect(buildFields(BOOK_FIELDS, values, bookValues(null), true)).toEqual({
      ok: true,
      fields: {
        title: "The Deal",
        firstPublishedDate: "2015",
        coverUrl: "https://x/c.jpg",
      },
    });
  });

  it("editing sends what changed, emptied fields as null", () => {
    const initial = bookValues(book);
    const values = { ...initial, firstPublishedDate: "", subtitle: "A novel" };
    expect(buildFields(BOOK_FIELDS, values, initial, false)).toEqual({
      ok: true,
      fields: { firstPublishedDate: null, subtitle: "A novel" },
    });
    expect(buildFields(BOOK_FIELDS, initial, initial, false)).toEqual({
      ok: true,
      fields: {},
    });
  });

  it("refuses a missing title, a bad date or link", () => {
    const base = bookValues(null);
    const check = (patch: Record<string, string>) =>
      buildFields(BOOK_FIELDS, { ...base, title: "T", ...patch }, base, true);
    expect(buildFields(BOOK_FIELDS, base, base, true)).toMatchObject({
      ok: false,
      field: "title",
      error: FORM_MESSAGES.required("Title"),
    });
    expect(check({ firstPublishedDate: "2015-13" })).toMatchObject({
      error: FORM_MESSAGES.date,
    });
    expect(check({ coverUrl: "http://x" })).toMatchObject({
      error: FORM_MESSAGES.url,
    });
  });

  it("lists compare in order; rich text sends only a real change", () => {
    expect(sameList(["a", "b"], ["a", "b"])).toBe(true);
    expect(sameList(["b", "a"], ["a", "b"])).toBe(false);
    const doc = [{ type: "paragraph" as const, content: [{ text: "Hi" }] }];
    const blank = [{ type: "rule" as const }];
    expect(richField(doc, [], true)).toEqual(doc);
    expect(richField([], [], true)).toBeUndefined();
    expect(richField(doc, doc, false)).toBeUndefined();
    expect(richField([], doc, false)).toBeNull();
    expect(richField(blank, [], false)).toBeUndefined();
  });
});

describe("series rows", () => {
  it("open with each series, its number and main or extra (no box-set labels)", () => {
    expect(seriesRows(book)).toEqual([
      { seriesId: "s1", name: "Off-Campus", position: "1", role: "main" },
      { seriesId: "s2", name: "Box set", position: "1", role: "extra" },
    ]);
  });

  it("send each picked series by id with its number; auto leaves the role out", () => {
    const rows = [
      {
        seriesId: "s1",
        name: "Universe",
        position: "0.5",
        role: "auto" as const,
      },
      { seriesId: "s2", name: "Saga", position: "1", role: "extra" as const },
      { name: "", position: "", role: "auto" as const },
    ];
    expect(buildSeries(rows, [], true)).toEqual({
      ok: true,
      series: [
        { name: "Universe", seriesId: "s1", position: 0.5 },
        { name: "Saga", seriesId: "s2", position: 1, isPrimary: false },
      ],
    });
  });

  it("send nothing when unchanged, and [] when all removed", () => {
    const initial = seriesRows(book);
    expect(buildSeries(initial, initial, false)).toEqual({
      ok: true,
      series: null,
    });
    expect(buildSeries([], initial, false)).toEqual({ ok: true, series: [] });
    expect(buildSeries([], [], true)).toEqual({ ok: true, series: null });
  });

  it("refuse a number without a series, or a bad number", () => {
    expect(
      buildSeries([{ name: "", position: "2", role: "auto" }], [], true),
    ).toMatchObject({ ok: false, index: 0, error: FORM_MESSAGES.seriesName });
    expect(
      buildSeries(
        [{ seriesId: "s1", name: "S", position: "two", role: "auto" }],
        [],
        true,
      ),
    ).toMatchObject({ ok: false, error: FORM_MESSAGES.seriesNumber });
  });
});

describe("editions", () => {
  it("open with the ISBN-13 and the audiobook length as one value", () => {
    expect(editionValues(edition)).toMatchObject({
      isbn: "9780306406157",
      audioLength: "10 h 5 min",
      format: "audiobook",
    });
  });

  it("opens with its own title and subtitle", () => {
    expect(
      editionValues({ ...edition, title: "Deluxe", subtitle: "Unabridged" }),
    ).toMatchObject({ title: "Deluxe", subtitle: "Unabridged" });
    expect(
      buildEdition(
        { ...editionValues(null), title: "Deluxe" },
        editionValues(null),
        true,
      ),
    ).toEqual({ ok: true, fields: { title: "Deluxe", format: "paperback" } });
  });

  it("a new edition sends its format, filled fields and length", () => {
    const values = {
      ...editionValues(null),
      format: "audiobook",
      isbn: "0306406152",
      audioLength: "10:30",
    };
    expect(buildEdition(values, editionValues(null), true)).toEqual({
      ok: true,
      fields: {
        format: "audiobook",
        isbn: "0306406152",
        audioDurationSec: 37_800,
      },
    });
  });

  it("an edit sends what changed, clearing the ISBN and length", () => {
    const initial = editionValues(edition);
    const values = { ...initial, isbn: "", audioLength: "" };
    expect(buildEdition(values, initial, false)).toEqual({
      ok: true,
      fields: { isbn: null, audioDurationSec: null },
    });
    expect(buildEdition(initial, initial, false)).toEqual({
      ok: true,
      fields: {},
    });
  });

  it("reads a length however it's written, and refuses unclear ones", () => {
    for (const [text, value] of [
      ["", null],
      ["10 h 5 min", 36_300],
      ["10h5m", 36_300],
      ["10 hrs and 5 mins", 36_300],
      ["10 hours, 5 minutes", 36_300],
      ["10:05", 36_300],
      ["10:05:30", 36_330],
      ["45 min", 2700],
      ["2 h", 7200],
    ] as const)
      expect(audioSeconds(text), text).toEqual({ ok: true, value });
    for (const text of ["10", "1.5 h", "10:75", "0 min", "1 0 min", "long"])
      expect(audioSeconds(text), text).toEqual({ ok: false });
    expect(formatDuration(3599)).toBe("1 h");
    expect(formatDuration(36_300)).toBe("10 h 5 min");
    expect(formatDuration(2700)).toBe("45 min");
    expect(formatDuration(7200)).toBe("2 h");
  });
});

describe("Google Drive files", () => {
  const A = "1AbCdEfGhIjKlMnOpQrStUvWxYz012345";
  const B = "1ZyXwVuTsRqPoNmLkJiHgFeDcBa543210";

  it("reads the file id from any Drive file link, or the bare id", () => {
    for (const text of [
      `https://drive.google.com/file/d/${A}/view?usp=sharing`,
      `https://drive.google.com/file/d/${A}/view?usp=drive_link`,
      `https://drive.google.com/file/u/1/d/${A}/view`,
      `https://drive.google.com/open?id=${A}`,
      `https://drive.google.com/uc?export=download&id=${A}`,
      `https://drive.usercontent.google.com/download?id=${A}&export=download`,
      `  ${A}  `,
    ])
      expect(driveFileId(text), text).toBe(A);
    for (const text of [
      `https://drive.google.com/drive/folders/${A}`,
      `https://example.com/file/d/${A}/view`,
      "https://drive.google.com/file/d/short/view",
      "not a link",
      "",
    ])
      expect(driveFileId(text), text).toBeNull();
  });

  it("takes one link per line, in order, once each", () => {
    expect(
      driveFileIds(`${driveLink(A)}\n\n  ${B}\r\n${driveLink(A)}\n`),
    ).toEqual({ ok: true, value: [A, B] });
    expect(driveFileIds(`${A}\nhttps://example.com/x`)).toEqual({
      ok: false,
      error: FORM_MESSAGES.drive(2),
    });
  });

  it("open as share links and are sent as ids when changed", () => {
    const withFiles: ChapterEdition = { ...edition, driveFileIds: [A, B] };
    const initial = editionValues(withFiles);
    expect(initial.driveLinks).toBe(`${driveLink(A)}\n${driveLink(B)}`);
    expect(buildEdition(initial, initial, false)).toEqual({
      ok: true,
      fields: {},
    });
    expect(
      buildEdition({ ...initial, driveLinks: driveLink(B) }, initial, false),
    ).toEqual({ ok: true, fields: { driveFileIds: [B] } });
    expect(
      buildEdition({ ...initial, driveLinks: "" }, initial, false),
    ).toEqual({ ok: true, fields: { driveFileIds: [] } });
    const fresh = editionValues(null);
    expect(
      buildEdition(
        { ...fresh, format: "audiobook", driveLinks: A },
        fresh,
        true,
      ),
    ).toEqual({ ok: true, fields: { format: "audiobook", driveFileIds: [A] } });
    expect(buildEdition({ ...fresh, driveLinks: "nope" }, fresh, true)).toEqual(
      {
        ok: false,
        error: FORM_MESSAGES.drive(1),
        field: "driveLinks",
      },
    );
  });
});

describe("narrators, illustrators and translators", () => {
  const voiced: ChapterEdition = {
    ...edition,
    contributors: [
      { name: "Scott Brick", role: "narrator" },
      { name: "Ann Reader", role: "narrator" },
      { name: "Ivy Ink", role: "illustrator" },
    ],
  };

  it("open as one comma list per role", () => {
    expect(editionValues(voiced)).toMatchObject({
      narrators: "Scott Brick, Ann Reader",
      illustrators: "Ivy Ink",
      translators: "",
    });
    expect(editionValues(edition).narrators).toBe("");
  });

  it("are sent as contributors when added or changed, [] when emptied", () => {
    const fresh = editionValues(null);
    expect(
      buildEdition({ ...fresh, translators: "T. One" }, fresh, true),
    ).toMatchObject({
      fields: { contributors: [{ name: "T. One", role: "translator" }] },
    });
    expect(buildEdition(fresh, fresh, true)).toEqual({
      ok: true,
      fields: { format: "paperback" },
    });
    const initial = editionValues(voiced);
    expect(buildEdition(initial, initial, false)).toEqual({
      ok: true,
      fields: {},
    });
    expect(
      buildEdition(
        { ...initial, narrators: "", illustrators: "" },
        initial,
        false,
      ),
    ).toEqual({ ok: true, fields: { contributors: [] } });
  });
});

describe("translations", () => {
  it("is a translation only when both languages are known and differ", () => {
    expect(isTranslation("fr", "en")).toBe(true);
    expect(isTranslation("EN", "en")).toBe(false);
    expect(isTranslation("fr", "")).toBe(false);
    expect(isTranslation("", "en")).toBe(false);
  });
});

describe("picked authors and series", () => {
  it("authors go by id", () => {
    expect(
      buildAuthors([
        { id: "a1", name: "John Smith" },
        { id: "a2", name: "Ann" },
      ]),
    ).toEqual([
      { name: "John Smith", id: "a1" },
      { name: "Ann", id: "a2" },
    ]);
  });

  it("another series picked counts as a change", () => {
    const rows = [
      { seriesId: "s1", name: "Saga", position: "2", role: "auto" as const },
    ];
    const picked = [{ ...rows[0]!, seriesId: "s9" }];
    expect(buildSeries(picked, rows, false)).toEqual({
      ok: true,
      series: [{ name: "Saga", seriesId: "s9", position: 2 }],
    });
  });

  it("reads the choices from the server's error", () => {
    const ambiguous = {
      field: "authors",
      name: "John Smith",
      choices: [{ id: "a1", name: "John Smith", detail: null, bookCount: 2 }],
    };
    expect(
      ambiguityOf(new ApiError("failed-precondition", "m", { ambiguous })),
    ).toEqual(ambiguous);
    expect(ambiguityOf(new ApiError("failed-precondition", "m"))).toBeNull();
    expect(ambiguityOf(new Error("x"))).toBeNull();
  });
});

describe("authors and series", () => {
  it("an author's photo and dates, edited field by field", () => {
    const author = {
      id: "a1",
      name: "Elle Kennedy",
      bio: "Writes romance.",
      photoUrl: null,
      photoCredit: null,
      birthDate: null,
      deathDate: null,
    } as never;
    const initial = authorValues(author);
    expect(
      buildFields(
        AUTHOR_FIELDS,
        { ...initial, photoUrl: "https://x/p.jpg", birthDate: "1980" },
        initial,
        false,
      ),
    ).toEqual({
      ok: true,
      fields: { photoUrl: "https://x/p.jpg", birthDate: "1980" },
    });
  });

  it("a series' completeness as true, false or null", () => {
    const initial = seriesValues({
      isCompleted: null,
      name: "Saga",
    } as never);
    expect(
      buildSeriesFields({ ...initial, isCompleted: "yes" }, initial, false),
    ).toEqual({ ok: true, fields: { isCompleted: true } });
    const done = seriesValues({ isCompleted: true, name: "Saga" } as never);
    expect(
      buildSeriesFields({ ...done, isCompleted: "" }, done, false),
    ).toEqual({ ok: true, fields: { isCompleted: null } });
    expect(
      buildSeriesFields(
        { ...seriesValues(null), name: "Saga", plannedCount: "7" },
        seriesValues(null),
        true,
      ),
    ).toEqual({ ok: true, fields: { name: "Saga", plannedCount: 7 } });
  });
});

describe("square covers", () => {
  const PRINT = "https://c.example/print.jpg";
  const AUDIO = "https://c.example/audible.jpg";
  const editions = [
    { format: "paperback", coverUrl: PRINT },
    { format: "audible", coverUrl: AUDIO },
  ];

  it("is square for an audiobook's own cover, like the app", () => {
    expect(coverIsSquare(editions, PRINT, "audible", AUDIO)).toBe(true);
    expect(
      coverIsSquare(editions, PRINT, "audiobook", "https://c.example/x"),
    ).toBe(true);
  });

  it("is portrait for print, ebook and Kindle covers", () => {
    expect(coverIsSquare(editions, PRINT, "paperback", PRINT)).toBe(false);
    expect(coverIsSquare([], null, "kindle", "https://c.example/k")).toBe(
      false,
    );
    expect(coverIsSquare([], null, "ebook", null)).toBe(false);
  });

  it("follows the edition a cover belongs to", () => {
    // An audiobook with no cover of its own shows the print one.
    expect(coverIsSquare(editions, PRINT, "audiobook", PRINT)).toBe(false);
    // The paperback shown with the Audible cover.
    expect(coverIsSquare(editions, PRINT, "paperback", AUDIO)).toBe(true);
    // The book's own cover, claimed by no edition, is a print one.
    expect(coverIsSquare([], PRINT, "audible", PRINT)).toBe(false);
    // No picture: by format.
    expect(coverIsSquare([], null, "audible", "")).toBe(true);
  });
});
