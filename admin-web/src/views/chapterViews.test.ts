import { describe, expect, it } from "vitest";

import { AdminApi, ApiError, type Caller } from "../api";
import type { Route } from "../routes";
import type {
  ChapterAuthor,
  ChapterAuthorPage,
  ChapterBook,
  ChapterSeries,
  ChapterSeriesPage,
} from "../types";
import { catalogueView } from "./catalogue";
import { chapterAddView, chapterBookView } from "./chapterBook";
import { authorView, authorsView, seriesView } from "./chapterPeople";
import type { ViewContext } from "./context";
import { seriesFacts, seriesPreview } from "./peoplePreview";

const ID = "0193a000-0000-7000-8000-000000000001";
const AUTHOR = "0193a000-0000-7000-8000-0000000000a1";
const SERIES = "0193a000-0000-7000-8000-0000000000b1";
const STAMP = {
  createdAt: "2026-12-05T10:00:00.000Z",
  createdBy: "admin",
  updatedAt: "2026-12-05T10:00:00.000Z",
  updatedBy: "admin",
};

const book: ChapterBook = {
  id: ID,
  title: "The Deal",
  subtitle: null,
  authors: [{ id: AUTHOR, name: "Elle Kennedy" }],
  description: null,
  firstPublishedDate: "2015",
  language: "en",
  genres: ["Romance"],
  tropes: ["Fake dating"],
  moods: [],
  series: [
    {
      seriesId: SERIES,
      name: "Off-Campus",
      position: 1,
      positionLabel: "1",
      isPrimary: true,
    },
  ],
  coverUrl: null,
  pageCount: 400,
  defaultEditionId: "e1",
  editions: [
    {
      id: "e1",
      format: "paperback",
      isbn13: "9780306406157",
      isbn10: null,
      publisher: "Piatkus",
      pageCount: 400,
      publishedDate: "2015",
      audioDurationSec: null,
      language: "en",
      coverUrl: null,
    },
  ],
  addedByAdmin: true,
  ...STAMP,
};

function context(reply: (name: string, data: unknown) => unknown) {
  const calls: { name: string; data: unknown }[] = [];
  const routes: Route[] = [];
  const call: Caller = async (name, data) => {
    calls.push({ name, data });
    return reply(name, data);
  };
  const ctx: ViewContext = {
    api: new AdminApi(call),
    go: (r) => routes.push(r),
  };
  return { ctx, calls, routes };
}

const settle = () => new Promise((r) => setTimeout(r, 0));
const wait = (ms: number) => new Promise((r) => setTimeout(r, ms));

const author: ChapterAuthor = {
  id: AUTHOR,
  name: "Elle Kennedy",
  disambiguation: null,
  bio: "Writes romance.",
  photoUrl: null,
  photoCredit: null,
  birthDate: "1980",
  deathDate: null,
  ...STAMP,
};

const series: ChapterSeries = {
  id: SERIES,
  name: "Off-Campus",
  description: null,
  isCompleted: true,
  plannedCount: 5,
  ...STAMP,
};

/** Types [text] in the picker [id], waits for the list, and picks option [index]. */
async function pick(view: ParentNode, id: string, text: string, index = 0) {
  const input = view.querySelector<HTMLInputElement>(`#${id}`)!;
  input.value = text;
  input.dispatchEvent(new Event("input"));
  await wait(260);
  const options = [
    ...view.querySelectorAll<HTMLElement>(`#${id}-list [role=option]`),
  ];
  options[index]!.dispatchEvent(
    new MouseEvent("mousedown", { bubbles: true, cancelable: true }),
  );
  await settle();
  return options.map((o) => o.textContent);
}

function typeInto(view: ParentNode, id: string, value: string) {
  const input = view.querySelector<HTMLInputElement>(`#${id}`)!;
  input.value = value;
  input.dispatchEvent(new Event("input", { bubbles: true }));
}

function fill(view: ParentNode, name: string, value: string) {
  const input =
    view.querySelector<HTMLInputElement>(`[name=${name}]`) ??
    view.querySelector<HTMLInputElement>(`#${name}`)!;
  input.value = value;
}

function submit(view: HTMLElement, index = 0) {
  view.querySelectorAll("form")[index]!.requestSubmit();
}

describe("Add a book", () => {
  const reply = (name: string, data: unknown) => {
    if (name === "chapterFind")
      return {
        results:
          (data as { kind: string }).kind === "authors" ? [author] : [series],
      };
    return { work: book };
  };

  it("picks authors and series, takes pills, rich text and several editions", async () => {
    const { ctx, calls, routes } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    expect(view.textContent).not.toContain("First edition");

    fill(view, "title", "The Deal");
    const shown = await pick(view, "b-authors", "elle");
    expect(shown).toEqual([
      "Elle Kennedy · Born 1980",
      "+ Add “elle” as a new author",
    ]);
    await pick(view, "b-series-0", "off");
    fill(view, "series-position-0", "1");
    typeInto(view, "b-genres", "Romance;New Adult;");
    expect(
      [...view.querySelectorAll(".pill-field .pill")].map(
        (p) => p.firstChild!.textContent,
      ),
    ).toEqual(["Romance", "New Adult"]);
    typeInto(view, "b-tropes", "Fake dating;");
    view.querySelector("#b-description")!.innerHTML =
      "<p><b>Funny</b> and <i>sweet</i></p><script>alert(1)</script>";

    fill(view, "de-0-isbn", "0306406152");
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === "Add another edition")!
      .click();
    fill(view, "de-1-title", "The Deal (Audio)");
    view.querySelector<HTMLSelectElement>("#de-1-format")!.value = "audiobook";
    fill(view, "de-1-narrators", "Scott Brick");
    submit(view);
    await settle();

    expect(calls.filter((c) => c.name === "chapterUpsertBook")).toEqual([
      {
        name: "chapterUpsertBook",
        data: {
          fields: {
            title: "The Deal",
            authors: [{ name: "Elle Kennedy", id: AUTHOR }],
            series: [{ name: "Off-Campus", seriesId: SERIES, position: 1 }],
            genres: ["Romance", "New Adult"],
            tropes: ["Fake dating"],
            descriptionRich: [
              {
                type: "paragraph",
                content: [
                  { text: "Funny", bold: true },
                  { text: " and " },
                  { text: "sweet", italic: true },
                ],
              },
            ],
            editions: [
              { isbn: "0306406152", format: "paperback" },
              {
                title: "The Deal (Audio)",
                format: "audiobook",
                contributors: [{ name: "Scott Brick", role: "narrator" }],
              },
            ],
          },
        },
      },
    ]);
    expect(routes).toEqual([{ name: "book", id: ID }]);
  });

  it("shows the book's details as placeholders in Edition 1, and Edition 1's in the next", async () => {
    const { ctx, calls } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    typeInto(view, "b-title", "The Deal");
    typeInto(view, "b-firstPublishedDate", "2015");
    await wait(160);
    const input = (id: string) =>
      view.querySelector<HTMLInputElement>(`#${id}`)!;
    // Placeholder text only: the fields stay empty.
    expect(input("de-0-title").value).toBe("");
    expect(input("de-0-title").placeholder).toBe("The Deal");
    expect(input("de-0-publishedDate").value).toBe("");
    expect(input("de-0-publishedDate").placeholder).toBe("2015");
    typeInto(view, "b-title", "The Deal!");
    await wait(160);
    expect(input("de-0-title").placeholder).toBe("The Deal!");

    typeInto(view, "de-0-subtitle", "Special edition");
    typeInto(view, "de-0-publisher", "Piatkus");
    typeInto(view, "de-0-pageCount", "400");
    typeInto(view, "de-0-isbn", "0306406152");
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === "Add another edition")!
      .click();
    await wait(160);
    expect(input("de-1-publisher").value).toBe("");
    expect(input("de-1-publisher").placeholder).toBe("Piatkus");
    expect(input("de-1-subtitle").placeholder).toBe("Special edition");
    expect(input("de-1-title").placeholder).toBe("The Deal!");
    expect(input("de-1-isbn").placeholder).toBe("");
    typeInto(view, "de-1-pageCount", "350");
    typeInto(view, "de-1-isbn", "9781861972712");
    submit(view);
    await settle();

    const fields = calls.find((c) => c.name === "chapterUpsertBook")!.data as {
      fields: { editions: Record<string, unknown>[] };
    };
    expect(fields.fields.editions).toEqual([
      {
        subtitle: "Special edition",
        isbn: "0306406152",
        publisher: "Piatkus",
        publishedDate: "2015",
        pageCount: 400,
        format: "paperback",
      },
      {
        subtitle: "Special edition",
        isbn: "9781861972712",
        publisher: "Piatkus",
        publishedDate: "2015",
        pageCount: 350,
        format: "paperback",
      },
    ]);
  });

  it("asks for length, narrators, pages and ASIN by format", () => {
    const { ctx } = context(reply);
    const view = chapterAddView(ctx);
    const format = view.querySelector<HTMLSelectElement>("#de-0-format")!;
    const shown = () =>
      ["asin", "isbn", "pageCount", "audioLength", "narrators"].filter(
        (k) => !view.querySelector<HTMLElement>(`.field-${k}`)!.hidden,
      );
    expect(shown()).toEqual(["isbn", "pageCount"]);
    for (const [value, fields] of [
      ["audible", ["asin", "audioLength", "narrators"]],
      ["kindle", ["asin", "pageCount"]],
      ["audiobook", ["isbn", "audioLength", "narrators"]],
      ["ebook", ["isbn", "pageCount"]],
    ] as const) {
      format.value = value;
      format.dispatchEvent(new Event("change"));
      expect(shown(), value).toEqual(fields);
    }
  });

  it("asks for translators only when an edition's language differs from Edition 1's", async () => {
    const { ctx } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    const translators = (n: number) =>
      view
        .querySelector<HTMLElement>(`#de-${n}-translators`)!
        .closest<HTMLElement>(".field")!;
    const setLanguage = (n: number, code: string) => {
      const select = view.querySelector<HTMLSelectElement>(
        `#de-${n}-language`,
      )!;
      select.value = code;
      select.dispatchEvent(new Event("change", { bubbles: true }));
    };
    setLanguage(0, "en");
    // Edition 1 is the original.
    expect(translators(0).hidden).toBe(true);
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === "Add another edition")!
      .click();
    await wait(160);
    // Same language as Edition 1 (its greyed-out choice).
    expect(translators(1).hidden).toBe(true);
    setLanguage(1, "fr");
    expect(translators(1).hidden).toBe(false);
    setLanguage(1, "en");
    expect(translators(1).hidden).toBe(true);
  });

  it("adds an English edition of a Swedish book with its own details", async () => {
    const { ctx, calls } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    const setLanguage = (id: string, code: string) => {
      const select = view.querySelector<HTMLSelectElement>(`#${id}`)!;
      select.value = code;
      select.dispatchEvent(new Event("change", { bubbles: true }));
    };
    const placeholder = (id: string) =>
      view.querySelector<HTMLInputElement>(`#${id}`)!.placeholder;
    typeInto(view, "b-title", "Flickan");
    typeInto(view, "b-subtitle", "Roman");
    typeInto(view, "b-firstPublishedDate", "2005");
    setLanguage("b-language", "sv");
    await wait(160);
    const first = view.querySelector<HTMLSelectElement>("#de-0-language")!;
    expect(first.options[0]!.text).toBe("Same as the book (Swedish)");
    expect(placeholder("de-0-title")).toBe("Flickan");
    typeInto(view, "de-0-publisher", "Norstedts");
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === "Add another edition")!
      .click();
    await wait(160);
    expect(placeholder("de-1-publisher")).toBe("Norstedts");
    setLanguage("de-1-language", "en");
    for (const key of ["title", "subtitle", "publisher"])
      expect(placeholder(`de-1-${key}`)).toBe("");

    const form = view.querySelector("form")!;
    form.requestSubmit();
    await settle();
    expect(view.textContent).toContain("needs its own title");
    expect(calls.some((c) => c.name === "chapterUpsertBook")).toBe(false);

    typeInto(view, "de-1-title", "The Girl");
    typeInto(view, "de-1-translators", "Reg Keeland");
    await wait(160);
    const phone = view.querySelector(".phone-screen")!;
    expect(phone.querySelector(".pp-title")!.textContent).toBe("The Girl");
    expect(phone.querySelector(".pp-subtitle")).toBeNull();
    for (const text of ["Reg Keeland", "Flickan", "Swedish"])
      expect(phone.textContent).toContain(text);

    form.requestSubmit();
    await settle();
    const saved = calls.find((c) => c.name === "chapterUpsertBook")!;
    expect((saved.data as { fields: unknown }).fields).toMatchObject({
      title: "Flickan",
      language: "sv",
      editions: [
        {
          format: "paperback",
          language: "sv",
          publisher: "Norstedts",
          publishedDate: "2005",
        },
        {
          format: "paperback",
          language: "en",
          title: "The Girl",
          contributors: [{ name: "Reg Keeland", role: "translator" }],
        },
      ],
    });
  });

  it("previews the page as the app shows it", async () => {
    const { ctx } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    fill(view, "title", "The Deal");
    await pick(view, "b-authors", "elle");
    await pick(view, "b-series-0", "off");
    fill(view, "series-position-0", "1");
    fill(view, "de-0-pageCount", "400");
    fill(view, "de-0-publisher", "Piatkus");
    view.querySelector("#b-description")!.innerHTML = "<p>Funny.</p>";
    view
      .querySelector("form")!
      .dispatchEvent(new Event("input", { bubbles: true }));
    await wait(160);

    const screen = view.querySelector(".phone-screen")!;
    const phone = screen.textContent!;
    for (const text of [
      "The Deal",
      "Elle Kennedy",
      "Book 1 of Off-Campus",
      "400 pages",
      "Buy",
      "Add to library",
      "Add to wishlist",
      "Pages400",
      "About this book",
      "Funny.",
      "Publisher",
      "Piatkus",
      "Format",
      "Paperback",
      "About the author",
      "Writes romance.",
      "View author",
    ])
      expect(phone).toContain(text);
    // Like the app: authors without "by", and the phone beside the heading.
    expect(phone).not.toContain("by Elle");
    expect(view.querySelector(".with-preview-main h1")!.textContent).toBe(
      "Add a book",
    );
  });

  it("shows the subtitle and the series' books, this one at its place", async () => {
    const summary = (id: string, title: string) => ({
      id,
      title,
      subtitle: null,
      authors: ["Elle Kennedy"],
      coverUrl: null,
      firstPublishedYear: 2015,
      seriesName: "Off-Campus",
      seriesPosition: null,
      pageCount: null,
    });
    const { ctx } = context((name, data) => {
      const d = data as { kind?: string };
      if (name === "chapterGet" && d.kind === "series")
        return {
          series,
          entries: [
            {
              book: summary("b1", "The Mistake"),
              position: 1,
              positionLabel: "1",
              isPrimary: true,
            },
            {
              book: summary("b3", "The Score"),
              position: 3,
              positionLabel: "3",
              isPrimary: true,
            },
            {
              book: summary("b4", "Christmas novella"),
              position: null,
              positionLabel: null,
              isPrimary: false,
            },
          ],
          primaryCount: 2,
          author: "Elle Kennedy",
        };
      return reply(name, data);
    });
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    fill(view, "title", "The Deal");
    fill(view, "subtitle", "An Off-Campus novel");
    await pick(view, "b-series-0", "off");
    fill(view, "series-position-0", "2");
    view
      .querySelector("form")!
      .dispatchEvent(new Event("input", { bubbles: true }));
    await wait(300);
    const screen = view.querySelector(".phone-screen")!;
    expect(screen.querySelector(".pp-subtitle")!.textContent).toBe(
      "An Off-Campus novel",
    );
    expect(
      [...screen.querySelectorAll(".pp-book")].map((b) =>
        [...b.querySelectorAll("span")]
          .slice(-2)
          .map((x) => x.textContent)
          .join(" / "),
      ),
    ).toEqual([
      "The Mistake / Book 1",
      "The Deal / This book",
      "The Score / Book 3",
      "Christmas novella / Novella or extra",
    ]);
  });

  it("leaves out a subtitle in another language, like the app", async () => {
    const { ctx } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    fill(view, "title", "The Deal");
    fill(view, "subtitle", "Flammen und Finsternis");
    const language = view.querySelector<HTMLSelectElement>("#de-0-language")!;
    language.value = "en";
    view
      .querySelector("form")!
      .dispatchEvent(new Event("input", { bubbles: true }));
    await wait(160);
    const screen = view.querySelector(".phone-screen")!;
    expect(screen.querySelector(".pp-subtitle")).toBeNull();
    expect(screen.textContent).toContain("English");
    language.value = "de";
    language.dispatchEvent(new Event("change", { bubbles: true }));
    await wait(160);
    expect(screen.querySelector(".pp-subtitle")!.textContent).toBe(
      "Flammen und Finsternis",
    );
  });

  it("removes a series with its trash icon", async () => {
    const { ctx } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    expect(view.querySelectorAll(".series-row")).toHaveLength(1);
    view
      .querySelector<HTMLButtonElement>(
        '.series-row button[aria-label="Remove this series from the book"]',
      )!
      .click();
    expect(view.querySelectorAll(".series-row")).toHaveLength(0);
  });

  it("picks an edition's language from a list", async () => {
    const { ctx } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    const first = view.querySelector<HTMLSelectElement>("#de-0-language")!;
    expect(first.tagName).toBe("SELECT");
    expect(first.options[0]!.text).toBe("Not set");
    expect(first.options[1]!.text).toBe("English");
    first.value = "fr";
    first.dispatchEvent(new Event("change", { bubbles: true }));
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === "Add another edition")!
      .click();
    await wait(160);
    const second = view.querySelector<HTMLSelectElement>("#de-1-language")!;
    expect(second.value).toBe("");
    expect(second.options[0]!.text).toBe("Same as Edition 1 (French)");
  });

  it("shows genres as chips, and only genres, like the app", async () => {
    const { ctx } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    fill(view, "title", "The Deal");
    typeInto(view, "b-genres", "Romance;");
    typeInto(view, "b-tropes", "Fake dating;");
    fill(view, "de-0-publishedDate", "2015-03-12");
    view
      .querySelector("form")!
      .dispatchEvent(new Event("input", { bubbles: true }));
    await wait(160);
    const screen = view.querySelector(".phone-screen")!;
    expect(
      [...screen.querySelectorAll(".pp-chip")].map((c) => c.textContent),
    ).toEqual(["Romance"]);
    expect(screen.textContent).not.toContain("Fake dating");
    expect(screen.textContent).toContain("12 Mar 2015");
  });

  const editionCards = (view: ParentNode) =>
    [...view.querySelectorAll(".phone-screen .pp-edition")].map((c) =>
      [...c.querySelectorAll(":scope > span")].map((s) => s.textContent),
    );

  it("previews every edition as they're typed, leaving out blank ones", async () => {
    const { ctx } = context(reply);
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    fill(view, "title", "The Deal");
    fill(view, "de-0-isbn", "978-0-306-40615-7");
    fill(view, "de-0-publisher", "Piatkus");
    fill(view, "de-0-pageCount", "400");
    const another = [...view.querySelectorAll("button")].find(
      (b) => b.textContent === "Add another edition",
    )!;
    another.click();
    another.click();
    const format = view.querySelector<HTMLSelectElement>("#de-1-format")!;
    format.value = "audible";
    format.dispatchEvent(new Event("change", { bubbles: true }));
    fill(view, "de-1-publisher", "Audio House");
    fill(view, "de-1-audioLength", "10 h 5 min");
    fill(view, "de-1-asin", "b002v1a0we");
    view
      .querySelector("form")!
      .dispatchEvent(new Event("input", { bubbles: true }));
    await wait(160);
    expect(editionCards(view)).toEqual([
      ["Paperback · Piatkus", "400 pages", "9780306406157"],
      ["Audible · Audio House", "10:05:00", "B002V1A0WE"],
    ]);
  });

  it("previews a saved book's editions, the default one first", async () => {
    const e1 = book.editions[0]!;
    const e2 = { ...e1, id: "e2", format: "hardcover", isbn13: null };
    const { ctx } = context((name, data) =>
      name === "chapterGet"
        ? {
            work: { ...book, defaultEditionId: "e2", editions: [e1, e2] },
          }
        : reply(name, data),
    );
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await wait(200);
    expect(editionCards(view).map((c) => c[0])).toEqual([
      "Hardcover · Piatkus",
      "Paperback · Piatkus",
    ]);
  });

  it("adds a new author in a dialog and picks them", async () => {
    const added = { ...author, id: SERIES, name: "Ann New", bio: null };
    const { ctx, calls } = context((name) => {
      if (name === "chapterFind") return { results: [] };
      if (name === "chapterUpsertAuthor") return { author: added };
      return { work: book };
    });
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    const shown = await pick(view, "b-authors", "Ann New");
    expect(shown).toEqual(["+ Add “Ann New” as a new author"]);

    const dialog = document.querySelector("dialog")!;
    expect(dialog.querySelector<HTMLInputElement>("#da-name")!.value).toBe(
      "Ann New",
    );
    dialog.querySelector("form")!.requestSubmit();
    await settle();
    await settle();

    expect(calls.find((c) => c.name === "chapterUpsertAuthor")!.data).toEqual({
      fields: { name: "Ann New" },
    });
    expect(document.querySelector("dialog")).toBeNull();
    expect(view.querySelector(".picker-field .pill")!.textContent).toContain(
      "Ann New",
    );
  });

  it("shows the server's message when another of your books has the ISBN", async () => {
    const message = "“First” in your catalogue already has ISBN 9780306406157.";
    const { ctx } = context(() => {
      throw new ApiError("already-exists", message);
    });
    const view = chapterAddView(ctx);
    document.body.replaceChildren(view);
    fill(view, "title", "Second");
    submit(view);
    await settle();

    const error = view.querySelector<HTMLElement>(".form-error")!;
    expect(error.hidden).toBe(false);
    expect(error.textContent).toBe(message);
  });
});

describe("Deleting", () => {
  const clickDelete = async (view: HTMLElement, label: string) => {
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === label)!
      .click();
    await settle();
    // The confirmation dialog.
    [...document.querySelectorAll<HTMLButtonElement>("dialog button")]
      .find((b) => b.textContent === "Delete")!
      .click();
    await settle();
    await settle();
  };

  it("a book, after asking, then goes to Your books", async () => {
    const { ctx, calls, routes } = context(() => ({ work: book }));
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    await clickDelete(view, "Delete this book");
    expect(calls.at(-1)).toEqual({
      name: "chapterDelete",
      data: { kind: "books", id: ID },
    });
    expect(routes).toEqual([{ name: "catalogue", query: "" }]);
  });

  it("shows why an author with books can't go", async () => {
    const message = "1 book names this author. Take this author off it first.";
    const { ctx, routes } = context((name) => {
      if (name === "chapterDelete")
        throw new ApiError("failed-precondition", message);
      return {
        author: {
          id: AUTHOR,
          name: "Ann",
          bio: null,
          photoUrl: null,
          photoCredit: null,
          birthDate: null,
          deathDate: null,
          ...STAMP,
        },
        books: [],
      };
    });
    const view = authorView(ctx, AUTHOR);
    document.body.replaceChildren(view);
    await settle();
    await clickDelete(view, "Delete this author");
    expect(view.querySelector(".danger-zone .form-error")!.textContent).toBe(
      message,
    );
    expect(routes).toEqual([]);
  });
});

describe("Edit your book", () => {
  it("links its author and series, shows pills and editions", async () => {
    const { ctx } = context(() => ({ work: book }));
    const view = chapterBookView(ctx, ID);
    await settle();

    const links = [...view.querySelectorAll(".work-meta a")].map((a) =>
      a.getAttribute("href"),
    );
    expect(links).toEqual([`#/author/${AUTHOR}`, `#/series/${SERIES}`]);
    expect(view.querySelector(".pills")!.textContent).toBe(
      "RomanceFake dating",
    );
    expect(view.querySelector(".editions")!.textContent).toContain(
      "Paperback · 9780306406157 · Piatkus",
    );
    expect(view.textContent).toContain("Editions (1)");
  });

  it("saves only what changed, then reloads", async () => {
    const { ctx, calls } = context((_name, data) =>
      (data as { kind?: string }).kind === "authors"
        ? { author, books: [] }
        : { work: book },
    );
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    fill(view, "subtitle", "A novel");
    view.querySelector<HTMLButtonElement>(".pill-field .pill-x")!.click();
    submit(view);
    await settle();
    await settle();

    const saves = calls.filter((c) => c.name === "chapterUpsertBook");
    expect(saves.map((c) => c.data)).toEqual([
      { workId: ID, fields: { subtitle: "A novel", genres: [] } },
    ]);
    expect(calls.at(-1)!.name).toBe("chapterGet");
  });

  it("shows the default edition and the author's bio in the preview", async () => {
    const { ctx } = context((_name, data) =>
      (data as { kind?: string }).kind === "authors"
        ? { author, books: [] }
        : { work: book },
    );
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    await wait(160);
    const phone = view.querySelector(".phone-screen")!.textContent!;
    expect(phone).toContain("9780306406157");
    expect(phone).toContain("Writes romance.");
  });

  it("opens an edition from its row, and deletes one with the trash icon", async () => {
    const { ctx, calls } = context(() => ({ work: book }));
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    const row = view.querySelector<HTMLElement>(".result-list .result")!;
    expect(row.textContent).not.toContain("Remove");
    row.querySelector<HTMLButtonElement>(".row-open")!.click();
    expect(row.querySelector(".edition-form")).not.toBeNull();
    // Open, it can still be deleted.
    row
      .querySelector<HTMLButtonElement>(
        '.edition-form button[aria-label="Delete this edition"]',
      )!
      .click();
    await settle();
    [...document.querySelectorAll<HTMLButtonElement>("dialog button")]
      .find((b) => b.textContent === "Delete")!
      .click();
    await settle();
    expect(calls.filter((c) => c.name === "chapterRemoveEdition")).toHaveLength(
      1,
    );

    const again = chapterBookView(ctx, ID);
    document.body.replaceChildren(again);
    await settle();
    again
      .querySelector<HTMLButtonElement>(
        '.result-list button[aria-label="Delete this edition"]',
      )!
      .click();
    await settle();
    [...document.querySelectorAll<HTMLButtonElement>("dialog button")]
      .find((b) => b.textContent === "Delete")!
      .click();
    await settle();
    expect(calls.find((c) => c.name === "chapterRemoveEdition")).toEqual({
      name: "chapterRemoveEdition",
      data: { workId: ID, editionId: book.editions[0]!.id },
    });
  });

  it("adds an Audible edition with its ASIN and length, and no pages", async () => {
    const { ctx, calls } = context(() => ({ work: book }));
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === "Add an edition")!
      .click();
    const form = view.querySelector<HTMLFormElement>(".edition-form")!;
    const format = form.querySelector<HTMLSelectElement>("[name=format]")!;
    format.value = "audible";
    format.dispatchEvent(new Event("change"));
    expect(
      form.querySelector<HTMLInputElement>("[name=publisher]")!.placeholder,
    ).toBe("Piatkus");
    fill(form, "asin", "B002V1A0WE");
    fill(form, "audioLength", "10:30");
    fill(form, "narrators", "Scott Brick");
    form.requestSubmit();
    await settle();

    expect(calls.find((c) => c.name === "chapterSaveEdition")).toEqual({
      name: "chapterSaveEdition",
      data: {
        workId: ID,
        // Publisher, date and language come from the edition shown first.
        fields: {
          format: "audible",
          asin: "B002V1A0WE",
          publisher: "Piatkus",
          publishedDate: "2015",
          language: "en",
          audioDurationSec: 37_800,
          contributors: [{ name: "Scott Brick", role: "narrator" }],
        },
      },
    });
  });
});

describe("Illustrators", () => {
  const illustrated: ChapterBook = {
    ...book,
    editions: [
      {
        ...book.editions[0]!,
        contributors: [{ name: "Jim Kay", role: "illustrator" }],
      },
    ],
  };

  async function addEdition(format: string) {
    const { ctx, calls } = context(() => ({ work: illustrated }));
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === "Add an edition")!
      .click();
    const form = view.querySelector<HTMLFormElement>(".edition-form")!;
    const select = form.querySelector<HTMLSelectElement>("[name=format]")!;
    select.value = format;
    select.dispatchEvent(new Event("change"));
    return { form, calls };
  }

  const saved = (calls: { name: string; data: unknown }[]) =>
    (
      calls.find((c) => c.name === "chapterSaveEdition")!.data as {
        fields: { contributors?: unknown };
      }
    ).fields.contributors;

  it("carries the main edition's illustrators to a new edition", async () => {
    const { form, calls } = await addEdition("hardcover");
    expect(
      form.querySelector<HTMLInputElement>("[name=illustrators]")!.placeholder,
    ).toBe("Jim Kay");
    fill(form, "isbn", "9780306406157");
    form.requestSubmit();
    await settle();
    expect(saved(calls)).toEqual([{ name: "Jim Kay", role: "illustrator" }]);
  });

  it("doesn't give them to an audiobook", async () => {
    const { form, calls } = await addEdition("audiobook");
    expect(
      form.querySelector<HTMLInputElement>("[name=illustrators]")!.placeholder,
    ).toBe("");
    fill(form, "audioLength", "8 h");
    form.requestSubmit();
    await settle();
    expect(saved(calls)).toBeUndefined();
  });
});

describe("Audiobook covers", () => {
  const PRINT = "https://c.example/print.jpg";
  const AUDIO = "https://c.example/audible.jpg";
  const withAudible: ChapterBook = {
    ...book,
    coverUrl: PRINT,
    editions: [
      { ...book.editions[0]!, coverUrl: PRINT },
      {
        id: "e2",
        format: "audible",
        asin: "B002V1A0WE",
        isbn13: null,
        isbn10: null,
        publisher: "Audible Studios",
        pageCount: null,
        publishedDate: "2015",
        audioDurationSec: 37_800,
        language: "en",
        coverUrl: AUDIO,
      },
    ],
  };

  it("shows an Audible edition's cover square and the paperback's portrait", async () => {
    const { ctx } = context(() => ({ work: withAudible }));
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    const rows = [...view.querySelectorAll(".result-list .result")];
    const coverIn = (row: Element) => row.querySelector(".cover")!;
    expect(coverIn(rows[0]!).classList).not.toContain("cover-square");
    expect(coverIn(rows[1]!).classList).toContain("cover-square");
    expect(coverIn(rows[1]!).getAttribute("src")).toBe(AUDIO);
    // The book's own cover, the paperback's, stays portrait.
    expect(view.querySelector(".work-head .cover")!.classList).not.toContain(
      "cover-square",
    );
  });

  it("previews the Audible edition square, and its cover in the form", async () => {
    const { ctx } = context(() => ({ work: withAudible }));
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    await wait(160);
    const cards = [...view.querySelectorAll(".pp-edition .pp-book-cover")];
    expect(cards.map((c) => c.classList.contains("pp-cover-square"))).toEqual([
      false,
      true,
    ]);
    expect(view.querySelector(".pp-cover")!.classList).not.toContain(
      "pp-cover-square",
    );

    const audible = view.querySelectorAll<HTMLElement>(
      ".result-list .result",
    )[1]!;
    audible.querySelector<HTMLButtonElement>(".row-open")!.click();
    const preview = audible.querySelector(".cover-preview")!;
    expect(preview.classList).toContain("cover-preview-square");
    const format = audible.querySelector<HTMLSelectElement>("[name=format]")!;
    format.value = "paperback";
    format.dispatchEvent(new Event("change"));
    expect(preview.classList).not.toContain("cover-preview-square");
  });

  it("previews a new edition with an audiobook main edition's cover square", async () => {
    const audioFirst: ChapterBook = {
      ...withAudible,
      defaultEditionId: "e2",
    };
    const { ctx } = context(() => ({ work: audioFirst }));
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    [...view.querySelectorAll("button")]
      .find((b) => b.textContent === "Add an edition")!
      .click();
    const form = view.querySelector<HTMLFormElement>(".edition-form")!;
    const select = form.querySelector<HTMLSelectElement>("[name=format]")!;
    select.value = "hardcover";
    select.dispatchEvent(new Event("change"));
    // Nothing typed: it shows the Audible edition's cover, square.
    expect(
      form.querySelector<HTMLInputElement>("[name=coverUrl]")!.placeholder,
    ).toBe(AUDIO);
    expect(form.querySelector(".cover-preview")!.classList).toContain(
      "cover-preview-square",
    );
  });

  it("names an edition's language instead of showing its code", async () => {
    const { ctx } = context(() => ({
      work: {
        ...book,
        editions: [{ ...book.editions[0]!, language: "eng" }],
      },
    }));
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    const line = view.querySelector(
      ".result-list .result .muted",
    )!.textContent!;
    expect(line).toContain("English");
    expect(line.split(" · ")).not.toContain("eng");
  });
});

describe("Published in parts", () => {
  const PART = "0193a000-0000-7000-8000-0000000000c1";
  const PART2 = "0193a000-0000-7000-8000-0000000000c2";
  const summary = (
    id: string,
    title: string,
    partNumber: number | null,
    editionCount = 1,
  ) => ({
    id,
    title,
    subtitle: null,
    authors: ["Elle Kennedy"],
    coverUrl: null,
    firstPublishedYear: 2015,
    seriesName: "Off-Campus",
    seriesPosition: 1,
    pageCount: partNumber ? 200 : null,
    partOf: partNumber ? ID : null,
    partNumber,
    editionCount,
  });
  const parts = [summary(PART, "Steel", 1), summary(PART2, "Blood", 2, 0)];
  const part: ChapterBook = {
    ...book,
    id: PART,
    title: "Steel",
    partOf: {
      bookId: ID,
      number: 1,
      title: "The Deal",
      coverUrl: null,
      description: "The whole story.",
    },
  };
  const seriesPage = (wholeEditions: number): ChapterSeriesPage => ({
    series,
    entries: [summary(ID, "The Deal", null, wholeEditions), ...parts].map(
      (b) => ({
        book: b,
        position: 1,
        positionLabel: b.partNumber ? `1, Part ${b.partNumber}` : "1",
        isPrimary: !b.partNumber,
      }),
    ),
    primaryCount: 1,
    author: null,
  });
  const answers = (work: ChapterBook) =>
    context((name, data) => {
      const { kind } = data as { kind?: string };
      if (name === "chapterFind")
        return { results: [{ ...book, id: PART2, title: "Blood" }] };
      if (kind === "authors") return { author, books: [] };
      if (kind === "series") return seriesPage(1);
      return { work, parts: work.partOf ? [] : parts };
    });
  const saves = (calls: { name: string; data: unknown }[]) =>
    calls.filter((c) => c.name === "chapterUpsertBook").map((c) => c.data);

  it("lists a book's parts and links one already added", async () => {
    const { ctx, calls } = answers(book);
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    const section = view.querySelector<HTMLElement>(".parts")!;
    expect(
      [...section.querySelectorAll(".result-meta")].map((r) => r.textContent),
    ).toEqual(["Part 1: Steel1 edition", "Part 2: BloodNo editions yet"]);
    expect(section.querySelector(`a[href="#/add?part=${ID}"]`)).toBeTruthy();
    [...section.querySelectorAll("button")]
      .find((b) => b.textContent === "Link an existing book")!
      .click();
    const options = await pick(section, "link-part", "blood");
    expect(options).toEqual(["Blood · Off-Campus #1"]);
    expect(
      section.querySelector<HTMLInputElement>("#link-part-number")!.value,
    ).toBe("3");
    section.querySelector("form")!.requestSubmit();
    await settle();
    expect(saves(calls)).toEqual([
      { workId: PART2, fields: { partOf: { bookId: ID, number: 3 } } },
    ]);
  });

  it("lists the books a book collects, adds one and removes one", async () => {
    const shadow = { ...summary(PART, "Shadow Me", null), seriesPosition: 4.5 };
    const collection: ChapterBook = {
      ...book,
      contains: [PART],
    };
    const { ctx, calls } = context((name, data) => {
      const { kind } = data as { kind?: string };
      if (name === "chapterFind")
        return {
          results: [
            { ...book, id: PART, title: "Shadow Me" },
            { ...book, id: PART2, title: "Reveal Me" },
          ],
        };
      if (kind === "authors") return { author, books: [] };
      if (kind === "series") return seriesPage(1);
      return { work: collection, parts: [], contained: [shadow] };
    });
    const view = chapterBookView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    const section = view.querySelector<HTMLElement>(".contains")!;
    expect(section.querySelector("h2")!.textContent).toBe("Contains (1)");
    expect(
      [...section.querySelectorAll(".result-meta")].map((r) => r.textContent),
    ).toEqual(["Shadow MeOff-Campus #4.5"]);
    [...section.querySelectorAll("button")]
      .find((b) => b.textContent === "Add a book it contains")!
      .click();
    // A book already collected isn't offered again.
    const options = await pick(section, "add-contained", "me");
    expect(options).toEqual(["Reveal Me · Off-Campus #1"]);
    section.querySelector("form")!.requestSubmit();
    await settle();
    expect(saves(calls)).toEqual([
      { workId: ID, fields: { contains: [PART, PART2] } },
    ]);
    section
      .querySelector<HTMLButtonElement>('[aria-label="Remove Shadow Me"]')!
      .click();
    await settle();
    [...document.querySelectorAll<HTMLButtonElement>("dialog button")]
      .find((b) => b.textContent === "Remove")!
      .click();
    await settle();
    expect(saves(calls).at(-1)).toEqual({
      workId: ID,
      fields: { contains: [] },
    });
  });

  it("adds a part, asking only for what isn't the main book's", async () => {
    const { ctx, calls, routes } = answers(book);
    const view = chapterAddView(ctx, ID);
    document.body.replaceChildren(view);
    await settle();
    expect(view.querySelector("#b-authors")).toBeNull();
    expect(view.querySelector("#b-genres")).toBeNull();
    expect(view.querySelector(".series-rows")).toBeNull();
    typeInto(view, "b-title", "Gold");
    await wait(160);
    const phone = view.querySelector(".phone-screen")!.textContent!;
    expect(phone).toContain("Book 1, Part 3 of Off-Campus");
    expect(phone).toContain("Elle Kennedy");
    submit(view);
    await settle();
    expect(saves(calls)).toEqual([
      {
        fields: {
          title: "Gold",
          editions: [{ format: "paperback", language: "en" }],
          partOf: { bookId: ID, number: 3 },
        },
      },
    ]);
    expect(routes).toEqual([{ name: "book", id: ID }]);
  });

  it("edits a part without touching what it takes from the main book", async () => {
    const { ctx, calls } = answers(part);
    const view = chapterBookView(ctx, PART);
    document.body.replaceChildren(view);
    await settle();
    expect(view.querySelector(".work-meta")!.textContent).toContain(
      "Part 1 of The Deal",
    );
    expect(view.querySelector(".parts")).toBeNull();
    await wait(320);
    const phone = view.querySelector(".phone-screen")!.textContent!;
    expect(phone).toContain("The whole story.");
    // Its own version in the series, in order.
    expect(phone).toMatch(/Steel.*This book.*Blood.*Book 1, Part 2/);
    typeInto(view, "b-part", "4");
    submit(view);
    await settle();
    expect(saves(calls)).toEqual([
      { workId: PART, fields: { partOf: { bookId: ID, number: 4 } } },
    ]);
  });

  it("counts one book on the series page, and previews the version to be had", async () => {
    const open = async (wholeEditions: number) => {
      const { ctx } = context(() => seriesPage(wholeEditions));
      const view = seriesView(ctx, SERIES);
      await settle();
      await settle();
      return view;
    };
    const view = await open(1);
    expect(view.querySelector(".work-meta p")!.textContent).toBe(
      "1 book of 5 · Complete",
    );
    expect(view.querySelectorAll(".result")[1]!.textContent).toContain(
      "Part 1",
    );
    const phone = view.querySelector(".phone-screen")!;
    expect(phone.textContent).toContain("1 book");
    expect(phone.textContent).toContain("400 pages in all");
    expect(phone.textContent).toContain("Also published in 2 parts");
    const numbers = (v: HTMLElement) =>
      [...v.querySelectorAll(".phone-screen .pp-book-number")].map(
        (n) => n.textContent,
      );
    expect(numbers(view)).toEqual(["Book 1"]);
    expect(numbers(await open(0))).toEqual([
      "Book 1, Part 1",
      "Book 1, Part 2",
    ]);
  });
});

describe("Your books", () => {
  it("lists books with series, ISBN and a link to edit", async () => {
    const { ctx, calls } = context(() => ({ results: [book] }));
    const view = catalogueView(ctx, "");
    await settle();
    expect(calls).toEqual([
      { name: "chapterFind", data: { kind: "books", text: "" } },
    ]);
    const row = view.querySelector(".result")!;
    expect(row.textContent).toContain("Off-Campus #1");
    expect(row.textContent).toContain("ISBN 9780306406157");
    // No Edit button: a › that opens the book from anywhere on the row.
    const open = row.querySelector<HTMLAnchorElement>("a.row-open")!;
    expect(open.getAttribute("href")).toBe(`#/book/${ID}`);
    expect(open.getAttribute("aria-label")).toBe("Edit The Deal");
    expect(row.textContent).not.toContain("Edit");
  });

  it("says when nothing matches", async () => {
    const { ctx } = context(() => ({ results: [] }));
    const view = catalogueView(ctx, "dune");
    await settle();
    expect(view.textContent).toContain("Nothing matches.");
  });
});

describe("Authors", () => {
  const page: ChapterAuthorPage = {
    author: {
      id: AUTHOR,
      name: "Elle Kennedy",
      bio: null,
      photoUrl: null,
      photoCredit: null,
      birthDate: "1980",
      deathDate: null,
      ...STAMP,
    },
    books: [
      {
        id: ID,
        title: "The Deal",
        subtitle: null,
        authors: ["Elle Kennedy"],
        coverUrl: null,
        firstPublishedYear: 2015,
        seriesName: "Off-Campus",
        seriesPosition: 1,
        pageCount: 400,
      },
    ],
  };

  it("lists authors", async () => {
    const { ctx, calls } = context(() => ({ results: [page.author] }));
    const view = authorsView(ctx, "");
    await settle();
    expect(calls[0]).toEqual({
      name: "chapterFind",
      data: { kind: "authors", text: "" },
    });
    expect(view.querySelector(".result")!.textContent).toContain(
      "Born 1980 · No bio yet",
    );
  });

  it("an author page shows their books and saves a bio", async () => {
    const { ctx, calls } = context((name) =>
      name === "chapterGet" ? page : { author: page.author },
    );
    const view = authorView(ctx, AUTHOR);
    document.body.replaceChildren(view);
    await settle();
    expect(view.textContent).toContain("Books (1)");
    expect(view.textContent).toContain("Off-Campus #1");

    view.querySelector("#a-bio")!.innerHTML =
      "<h2>Life</h2><p>Writes <a href='https://x.example'>romance</a>.</p>";
    submit(view);
    await settle();
    expect(calls[1]).toEqual({
      name: "chapterUpsertAuthor",
      data: {
        id: AUTHOR,
        fields: {
          bioRich: [
            { type: "heading2", content: [{ text: "Life" }] },
            {
              type: "paragraph",
              content: [
                { text: "Writes " },
                { text: "romance", link: "https://x.example" },
                { text: "." },
              ],
            },
          ],
        },
      },
    });
  });

  it("previews the author page as the app shows it, as you type", async () => {
    const { ctx } = context(() => page);
    const view = authorView(ctx, AUTHOR);
    document.body.replaceChildren(view);
    await settle();
    await settle();
    const phone = view.querySelector(".phone-screen")!;
    expect(phone.querySelector(".pp-title")!.textContent).toBe("Elle Kennedy");
    expect(phone.querySelector(".pp-avatar")!.textContent).toBe("E");
    expect(phone.textContent).toContain("Born 1980");
    expect(phone.textContent).toContain("No biography available.");
    expect(
      [...phone.querySelectorAll(".pp-tile-text")].map((t) => t.textContent),
    ).toEqual(["The Deal2015"]);

    typeInto(view, "a-deathDate", "2020");
    view.querySelector("#a-bio")!.innerHTML = "<p>Writes romance.</p>";
    view
      .querySelector("#a-bio")!
      .dispatchEvent(new Event("input", { bubbles: true }));
    await wait(150);
    expect(phone.textContent).toContain("1980 – 2020");
    expect(phone.textContent).toContain("Writes romance.");
    expect(phone.textContent).not.toContain("No biography available.");
  });

  it("adds a new author and opens it", async () => {
    const { ctx, routes } = context(() => ({ author: page.author }));
    const view = authorView(ctx, "");
    document.body.replaceChildren(view);
    fill(view, "name", "Elle Kennedy");
    submit(view);
    await settle();
    expect(routes).toEqual([{ name: "author", id: AUTHOR }]);
  });
});

describe("Series", () => {
  it("shows books in order, numbers, extras and a summary", async () => {
    const summary = (title: string) => ({
      id: ID,
      title,
      subtitle: null,
      authors: ["A. Writer"],
      coverUrl: null,
      firstPublishedYear: null,
      seriesName: "Saga",
      seriesPosition: null,
      pageCount: null,
    });
    const page: ChapterSeriesPage = {
      series: {
        id: SERIES,
        name: "Saga",
        description: null,
        isCompleted: false,
        plannedCount: 5,
        ...STAMP,
      },
      entries: [
        {
          book: summary("One"),
          position: 1,
          positionLabel: "1",
          isPrimary: true,
        },
        {
          book: summary("Novella"),
          position: 1.5,
          positionLabel: "1.5",
          isPrimary: false,
          // Held in a collection, as Shadow Me is in Find Me.
          collectedInTitles: ["Collected"],
        },
        {
          book: summary("Companion"),
          position: null,
          positionLabel: null,
          isPrimary: false,
        },
      ],
      primaryCount: 1,
      author: "A. Writer",
    };
    const { ctx } = context(() => page);
    const view = seriesView(ctx, SERIES);
    await settle();

    expect(view.querySelector(".work-meta p")!.textContent).toBe(
      "A. Writer · 1 book of 5 · 2 extras · Ongoing",
    );
    const rows = [...view.querySelectorAll(".result")];
    expect(
      rows.map((r) => r.querySelector(".series-number")!.textContent),
    ).toEqual(["1", "1.5", "–"]);
    expect(rows[1]!.textContent).toContain("Extra");
    expect(rows[1]!.textContent).toContain("In Collected");
    expect(rows[0]!.textContent).not.toContain("In Collected");
    expect(
      view.querySelector<HTMLSelectElement>("[name=isCompleted]")!.value,
    ).toBe("no");

    // The phone preview, as the app's series page.
    await settle();
    const phone = view.querySelector(".phone-screen")!;
    expect(phone.querySelector(".pp-series-name")!.textContent).toBe("Saga");
    expect(phone.querySelector(".pp-series-by")!.textContent).toBe(
      "by A. Writer",
    );
    expect(
      [...phone.querySelectorAll(".pp-series-head .pp-pill")].map(
        (p) => p.textContent,
      ),
      // As in the app, a numbered novella counts as a book of the series.
    ).toEqual(["2 books", "Ongoing"]);
    expect(phone.textContent).toContain("Start with One");
    expect(
      [...phone.querySelectorAll(".pp-book-number")].map((n) => n.textContent),
    ).toEqual(["Book 1", "Book 1.5 · Novella or extra"]);
    // ...and goes in the reading order at its number, not with the extras.
    // An extra without a number still goes with the extras, last.
    const tiles = [...phone.querySelectorAll(".pp-tile-series")].map(
      (t) => t.querySelector(".pp-tile-title")!.textContent,
    );
    expect(tiles).toEqual(["One", "Novella", "Companion"]);
    expect(phone.textContent).toContain("Novellas and extras");
    expect(
      [...phone.querySelectorAll(".pp-tile-series")].map((t) =>
        t.textContent!.includes("In Collected"),
      ),
    ).toEqual([false, true, false]);

    const done = view.querySelector<HTMLSelectElement>("[name=isCompleted]")!;
    done.value = "yes";
    done.dispatchEvent(new Event("change", { bubbles: true }));
    await wait(150);
    expect(phone.textContent).toContain("Complete");
    expect(phone.textContent).not.toContain("Ongoing");
  });
});

describe("Series preview facts", () => {
  const entry = (
    title: string,
    year: number | null,
    pages: number | null,
    isPrimary = true,
  ) => ({
    title,
    coverUrl: "",
    author: "A. Writer",
    year,
    pages,
    label: "",
    isPrimary,
  });
  const data = (entries: ReturnType<typeof entry>[]) => ({
    name: "Saga",
    author: null,
    isCompleted: null,
    description: [],
    entries,
    primaryCount: 0,
  });

  it("counts years out so far, and pages only when every book's is known", () => {
    const f = seriesFacts(
      data([
        entry("One", 2015, 300),
        entry("Two", 2018, 320),
        entry("Three", 2030, 310),
        entry("Extra", 2016, null, false),
      ]),
      2026,
    );
    expect(f.count).toBe(3);
    expect(f.years).toBe("2015–2018");
    expect(f.totalPages).toBe(930);
    expect(f.author).toBe("A. Writer");
    expect(f.extras.map((e) => e.title)).toEqual(["Extra"]);
    expect(
      seriesFacts(
        data([entry("One", 2015, 300), entry("Two", 2018, null)]),
        2026,
      ).totalPages,
    ).toBeNull();
  });

  it("marks a book that isn't out yet as coming", () => {
    const preview = seriesPreview(2026);
    preview.update(data([entry("One", 2015, 300), entry("Two", 2030, null)]));
    const tiles = preview.el.querySelectorAll(".pp-tile");
    expect(tiles[1]!.textContent).toContain("Coming 2030");
    expect(tiles[0]!.textContent).not.toContain("Coming");
  });
});
