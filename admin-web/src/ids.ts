const UUID = /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i;

/**
 * The catalog book id in [text]: a bare id, or one pasted with other text
 * (the app's "Copy book id", a link). Same rule as the app's `bookIdFrom`.
 */
export function bookIdFrom(text: string): string | null {
  return UUID.exec(text)?.[0].toLowerCase() ?? null;
}

/** "3", "2.5", or "" when there is none: how the app writes a series number. */
export function formatSeriesNumber(n: number | null | undefined): string {
  return n == null ? "" : String(n);
}
