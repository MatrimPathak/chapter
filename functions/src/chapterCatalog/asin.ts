import type { EditionFormat } from "../catalog/types";

/** Formats sold by Amazon, which identifies them by ASIN, not ISBN. */
export function usesAsin(format: EditionFormat): boolean {
  return format === "audible" || format === "kindle";
}

/** Formats with a length in time instead of pages. */
export function isAudio(format: EditionFormat): boolean {
  return format === "audible" || format === "audiobook";
}

/**
 * [input] as an ASIN, or null when it isn't one: 10 letters and digits. Most
 * start with B0, but older Audible titles have all-digit ones.
 */
export function normalizeAsin(input: string): string | null {
  const asin = input.trim().toUpperCase();
  return /^(?=.*\d)[A-Z0-9]{10}$/.test(asin) ? asin : null;
}
