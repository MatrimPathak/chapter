/**
 * Language names, and whether a subtitle is in the book's language, as the
 * app decides them (app/lib/features/catalog/domain/book_language.dart):
 * keep the two in step, so the phone preview shows what the app will.
 */

const NAMES: Record<string, string> = {
  ar: "Arabic",
  bn: "Bengali",
  ca: "Catalan",
  cs: "Czech",
  da: "Danish",
  de: "German",
  el: "Greek",
  en: "English",
  es: "Spanish",
  fa: "Persian",
  fi: "Finnish",
  fr: "French",
  gu: "Gujarati",
  he: "Hebrew",
  hi: "Hindi",
  hu: "Hungarian",
  id: "Indonesian",
  it: "Italian",
  ja: "Japanese",
  kn: "Kannada",
  ko: "Korean",
  ml: "Malayalam",
  mr: "Marathi",
  ms: "Malay",
  nl: "Dutch",
  no: "Norwegian",
  pa: "Punjabi",
  pl: "Polish",
  pt: "Portuguese",
  ro: "Romanian",
  ru: "Russian",
  sv: "Swedish",
  sw: "Swahili",
  ta: "Tamil",
  te: "Telugu",
  th: "Thai",
  tr: "Turkish",
  uk: "Ukrainian",
  ur: "Urdu",
  vi: "Vietnamese",
  zh: "Chinese",
};

const THREE_LETTER: Record<string, string> = {
  ara: "ar",
  ben: "bn",
  cat: "ca",
  ces: "cs",
  cze: "cs",
  dan: "da",
  deu: "de",
  ger: "de",
  ell: "el",
  gre: "el",
  eng: "en",
  spa: "es",
  fas: "fa",
  per: "fa",
  fin: "fi",
  fra: "fr",
  fre: "fr",
  guj: "gu",
  heb: "he",
  hin: "hi",
  hun: "hu",
  ind: "id",
  ita: "it",
  jpn: "ja",
  kan: "kn",
  kor: "ko",
  mal: "ml",
  mar: "mr",
  msa: "ms",
  may: "ms",
  nld: "nl",
  dut: "nl",
  nor: "no",
  nob: "no",
  pan: "pa",
  pol: "pl",
  por: "pt",
  ron: "ro",
  rum: "ro",
  rus: "ru",
  swe: "sv",
  swa: "sw",
  tam: "ta",
  tel: "te",
  tha: "th",
  tur: "tr",
  ukr: "uk",
  urd: "ur",
  vie: "vi",
  zho: "zh",
  chi: "zh",
};

/** Languages not written in the Latin alphabet. */
const NON_LATIN_LANGUAGES = new Set([
  "ar",
  "bn",
  "el",
  "fa",
  "gu",
  "he",
  "hi",
  "ja",
  "kn",
  "ko",
  "ml",
  "mr",
  "pa",
  "ru",
  "ta",
  "te",
  "th",
  "uk",
  "ur",
  "zh",
]);

/** Greek, Cyrillic, Hebrew, Arabic, Indic, Thai, Japanese, Chinese, Korean. */
const NON_LATIN = new RegExp(
  [
    "Greek",
    "Cyrillic",
    "Hebrew",
    "Arabic",
    "Devanagari",
    "Bengali",
    "Gurmukhi",
    "Gujarati",
    "Tamil",
    "Telugu",
    "Kannada",
    "Malayalam",
    "Thai",
    "Hiragana",
    "Katakana",
    "Han",
    "Hangul",
  ]
    .map((script) => String.raw`\p{Script=${script}}`)
    .join("|"),
  "u",
);

/**
 * Common short words and letters of the languages subtitles turn up in.
 * Words that are also everyday English are left out.
 */
const MARKERS: Record<string, { words: string[]; letters: string }> = {
  en: {
    words: [
      "the",
      "of",
      "and",
      "a",
      "an",
      "in",
      "to",
      "for",
      "with",
      "on",
      "from",
      "my",
      "your",
      "novel",
      "story",
      "book",
      "tale",
      "part",
      "volume",
    ],
    letters: "",
  },
  de: {
    words: [
      "und",
      "der",
      "das",
      "des",
      "dem",
      "ein",
      "eine",
      "einer",
      "mit",
      "von",
      "im",
      "zum",
      "zur",
      "für",
      "ist",
      "auf",
      "roman",
    ],
    letters: "äöüß",
  },
  fr: {
    words: [
      "et",
      "le",
      "les",
      "des",
      "du",
      "un",
      "une",
      "au",
      "aux",
      "dans",
      "sur",
      "roman",
      "tome",
    ],
    letters: "çèêëîïôœûÿ",
  },
  es: {
    words: [
      "y",
      "el",
      "los",
      "las",
      "del",
      "una",
      "con",
      "para",
      "por",
      "novela",
    ],
    letters: "ñ¿¡",
  },
  it: {
    words: ["il", "lo", "gli", "di", "della", "delle", "dei", "romanzo"],
    letters: "ìò",
  },
  nl: { words: ["het", "een", "van", "voor", "en", "deel"], letters: "ĳ" },
  pt: { words: ["da", "dos", "das", "uma", "com"], letters: "ãõ" },
};

function canonical(code: string): string | null {
  const c = code.toLowerCase();
  if (c in NAMES) return c;
  return THREE_LETTER[c] ?? (c === "english" ? "en" : null);
}

/**
 * The 2-letter code for a 2- or 3-letter code or "english" ("en" for "eng"),
 * so one language is offered once; a code it doesn't know as given, trimmed.
 */
export function languageCode(code: string | null | undefined): string {
  const c = code?.trim() ?? "";
  return c ? (canonical(c) ?? c) : "";
}

/** "English" for "en" or "eng"; a code it doesn't know as given. */
export function languageName(code: string | null | undefined): string {
  const c = code?.trim() ?? "";
  if (!c) return "";
  const key = canonical(c);
  return key ? NAMES[key]! : c;
}

/** The language [text] is clearly in, or null when it can't be told. */
export function guessLanguage(text: string): string | null {
  const lower = text.toLowerCase();
  const words = lower.split(/[^\p{L}]+/u).filter(Boolean);
  const scores = new Map<string, number>();
  for (const [lang, marks] of Object.entries(MARKERS)) {
    let score = words.filter((w) => marks.words.includes(w)).length;
    for (const ch of marks.letters) if (lower.includes(ch)) score++;
    if (score > 0) scores.set(lang, score);
  }
  if (scores.size === 0) return null;
  const best = Math.max(...scores.values());
  const top = [...scores].filter(([, s]) => s === best);
  return top.length === 1 ? top[0]![0] : null;
}

/**
 * Whether [subtitle] is shown on a book in [language] (empty: English):
 * hidden only when it's clearly in another language.
 */
export function subtitleMatchesLanguage(
  subtitle: string,
  language: string | null | undefined,
): boolean {
  const book = canonical(language?.trim() ?? "") ?? "en";
  const text = subtitle.toLowerCase();
  if (!NON_LATIN_LANGUAGES.has(book) && NON_LATIN.test(text)) return false;
  const guess = guessLanguage(text);
  return guess === null || guess === book;
}
