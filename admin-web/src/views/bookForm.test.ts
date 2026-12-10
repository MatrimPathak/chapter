import { describe, expect, it } from "vitest";

import { AdminApi } from "../api";
import type { CatalogWork } from "../types";
import { bookForm } from "./bookForm";
import type { ViewContext } from "./context";

const work: CatalogWork = {
  id: "0b5c3c0e-1111-4222-8333-944445555666",
  title: "The Hobbit",
  subtitle: null,
  authors: [{ id: null, name: "J. R. R. Tolkien" }],
  description: null,
  firstPublishedDate: "1937",
  language: "eng",
  genres: [],
  series: [],
  coverUrl: null,
  pageCount: 310,
  editions: [],
};

const ctx: ViewContext = {
  api: new AdminApi(async () => ({})),
  go: () => {},
};

describe("the existing catalogue's book form", () => {
  it("picks the language from a list by name, not as a typed code", () => {
    const form = bookForm(ctx, work);
    const language = form.querySelector<HTMLSelectElement>("#f-language")!;
    expect(language.tagName).toBe("SELECT");
    expect(language.value).toBe("en");
    expect(language.selectedOptions[0]!.textContent).toBe("English");
    expect(form.textContent).not.toContain("e.g. en");
  });

  it("keeps a code that isn't on the list", () => {
    const form = bookForm(ctx, { ...work, language: "tlh" });
    const language = form.querySelector<HTMLSelectElement>("#f-language")!;
    expect(language.value).toBe("tlh");
  });
});
