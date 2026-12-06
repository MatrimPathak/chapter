import { describe, expect, it } from "vitest";

import { languageName, subtitleMatchesLanguage } from "./languages";

// The same cases as the app's test/features/catalog/book_language_test.dart.
describe("languages, as the app decides them", () => {
  it("writes 2- and 3-letter codes in full", () => {
    expect(languageName("en")).toBe("English");
    expect(languageName("eng")).toBe("English");
    expect(languageName("FRE")).toBe("French");
    expect(languageName("deu")).toBe("German");
    expect(languageName("ja")).toBe("Japanese");
    expect(languageName("tlh")).toBe("tlh");
    expect(languageName("")).toBe("");
  });

  it("hides a subtitle clearly in another language", () => {
    expect(subtitleMatchesLanguage("Flammen und Finsternis", "eng")).toBe(
      false,
    );
    expect(subtitleMatchesLanguage("Flammen und Finsternis", "")).toBe(false);
    expect(subtitleMatchesLanguage("Le roman de la rose", "en")).toBe(false);
    expect(subtitleMatchesLanguage("Дети капитана Гранта", "en")).toBe(false);
  });

  it("shows one in the book's language", () => {
    expect(subtitleMatchesLanguage("A Shatter Me Novel", "eng")).toBe(true);
    expect(subtitleMatchesLanguage("The Story of a Lifetime", null)).toBe(true);
    expect(subtitleMatchesLanguage("Flammen und Finsternis", "ger")).toBe(true);
    expect(subtitleMatchesLanguage("Дети капитана Гранта", "ru")).toBe(true);
  });

  it("shows one it cannot tell, including everyday English words", () => {
    expect(subtitleMatchesLanguage("Off-Campus", "en")).toBe(true);
    expect(subtitleMatchesLanguage("Café Society", "en")).toBe(true);
    expect(subtitleMatchesLanguage("As Good As Gone", "en")).toBe(true);
    expect(subtitleMatchesLanguage("Die Trying", "en")).toBe(true);
  });
});
