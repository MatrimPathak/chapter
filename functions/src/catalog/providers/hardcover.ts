import {
  asArray,
  asNumber,
  asRecord,
  asString,
  asStrings,
  fail,
  guard,
  ok,
  statusToError,
  type FetchJson,
} from "../http";
import { cleanIsbn, isbn13To10, isValidIsbn10, isValidIsbn13 } from "../isbn";
import type { RequestBudget } from "../rateLimiter";
import type {
  EditionFormat,
  Page,
  ProviderResult,
  RawAuthor,
  RawEdition,
  RawSeries,
  RawWork,
  RawWorkHit,
  SearchField,
  SearchQuery,
} from "../types";
import type {
  BookMetadataProvider,
  ProviderCapability,
  SimilarBooks,
} from "./BookMetadataProvider";

const ENDPOINT = "https://api.hardcover.app/v1/graphql";

/**
 * Hardcover GraphQL provider (docs/04 §1.5).
 *
 * Constraints: backend-only token, 60 requests/minute, tokens expire every
 * January 1st, API "heavily in flux". The provider is disabled when no token
 * is configured, and every call spends a token from [budget] so we never
 * exceed the shared rate limit.
 *
 * Query shapes follow the public docs (searching + getting book details,
 * checked 2026-11-04). They have NOT been verified against the live API yet
 * because no token is available (SPIKE-88083021); mappers are defensive.
 */
export class HardcoverProvider implements BookMetadataProvider {
  readonly id = "hardcover" as const;
  readonly capabilities: ReadonlySet<ProviderCapability> = new Set([
    "search",
    "lookupIsbn",
    "work",
    "author",
    "series",
    "editions",
    "similar",
  ]);
  readonly searchFields: ReadonlySet<SearchField> = new Set([
    "all",
    "title",
    "author",
    "isbn",
    "series",
    "subject",
  ]);

  constructor(
    private readonly fetchJson: FetchJson,
    private readonly token: () => string,
    private readonly budget: RequestBudget,
  ) {}

  isEnabled(): boolean {
    return this.token().length > 0;
  }

  async search(
    query: SearchQuery,
    page: Page,
    signal: AbortSignal,
  ): Promise<ProviderResult<RawWorkHit[]>> {
    // `typos` needs one value per field, or Hardcover answers 200 with no
    // results at all. It defaults to five, one for each of its default fields.
    const narrowed: Record<
      SearchField,
      { fields: string; typos: string } | undefined
    > = {
      all: undefined,
      title: { fields: "title,alternative_titles", typos: "5,5" },
      author: { fields: "author_names", typos: "5" },
      isbn: { fields: "isbns", typos: "0" },
      series: { fields: "series_names", typos: "5" },
      publisher: undefined,
      subject: { fields: "genres,tags,moods", typos: "1,1,1" },
    };
    const field = narrowed[query.field];
    const result = await this.graphql(
      `query Search($q: String!, $perPage: Int!, $page: Int!${field ? ", $fields: String!, $weights: String!, $typos: String!" : ""}) {
        search(query: $q, query_type: "Book", per_page: $perPage, page: $page${field ? ", fields: $fields, weights: $weights, typos: $typos" : ""}) { results }
      }`,
      {
        q: query.text,
        perPage: page.pageSize,
        page: page.page,
        ...(field
          ? {
              fields: field.fields,
              weights: field.fields
                .split(",")
                .map(() => "1")
                .join(","),
              typos: field.typos,
            }
          : {}),
      },
      signal,
      (data) => {
        const results = asRecord(asRecord(data.search)?.results);
        // No hits list means the search failed, which isn't "nothing found".
        if (!Array.isArray(results?.hits)) return undefined;
        return asArray(results.hits)
          .map((h) => searchDocToHit(asRecord(asRecord(h)?.document)))
          .filter((h): h is RawWorkHit => h !== undefined);
      },
    );
    // A search answers with a hits list, even an empty one. Without one it's an
    // outage for the circuit breaker, which treats "notFound" as healthy.
    return !result.ok && result.error === "notFound"
      ? fail("invalid", "search response had no hits list")
      : result;
  }

  lookupIsbn(
    isbn13: string,
    signal: AbortSignal,
  ): Promise<ProviderResult<RawEdition & { work: RawWork }>> {
    return this.graphql(
      `query ByIsbn($isbn13: String!, $isbn10: String!) {
        editions(where: {_or: [{isbn_13: {_eq: $isbn13}}, {isbn_10: {_eq: $isbn10}}]}, limit: 1) {
          ${EDITION_FIELDS}
          book { ${BOOK_FIELDS} }
        }
      }`,
      { isbn13, isbn10: isbn13To10(isbn13) ?? "" },
      signal,
      (data) => {
        const e = asRecord(asArray(data.editions)[0]);
        const edition = e ? editionFromJson(e) : undefined;
        const work = bookFromJson(asRecord(e?.book));
        return edition && work
          ? { ...edition, workRef: work.ref, work }
          : undefined;
      },
    );
  }

  getWork(
    externalId: string,
    signal: AbortSignal,
  ): Promise<ProviderResult<RawWork>> {
    const id = Number(externalId);
    if (!Number.isInteger(id)) return Promise.resolve(fail("invalid"));
    return this.graphql(
      `query Book($id: Int!) {
        books(where: {id: {_eq: $id}}, limit: 1) {
          ${BOOK_FIELDS}
          editions(order_by: {users_count: desc}, limit: 25) { ${EDITION_FIELDS} }
        }
      }`,
      { id },
      signal,
      (data) => bookFromJson(asRecord(asArray(data.books)[0])),
    );
  }

  getAuthor(
    externalId: string,
    signal: AbortSignal,
  ): Promise<ProviderResult<RawAuthor>> {
    const id = Number(externalId);
    if (!Number.isInteger(id)) return Promise.resolve(fail("invalid"));
    return this.graphql(
      `query Author($id: Int!) {
        authors(where: {id: {_eq: $id}}, limit: 1) {
          id name bio image { url }
          contributions(
            limit: 40
            order_by: {book: {users_count: desc}}
            where: {book: {default_physical_edition: {language: {code3: {_eq: "eng"}}}}}
          ) { book { id title release_year image { url } } }
        }
      }`,
      { id },
      signal,
      (data) => {
        const a = asRecord(asArray(data.authors)[0]);
        const name = asString(a?.name);
        if (!a || !name) return undefined;
        const ref = { provider: "hardcover" as const, externalId };
        return {
          ref,
          name,
          bio: asString(a.bio),
          photoUrl: asString(asRecord(a.image)?.url),
          photoCredit: asString(asRecord(a.image)?.url)
            ? "Hardcover"
            : undefined,
          works: asArray(a.contributions)
            .map((c) => {
              const b = asRecord(asRecord(c)?.book);
              const bid = asNumber(b?.id);
              const title = asString(b?.title);
              if (!b || bid === undefined || !title) return undefined;
              if (isBundleTitle(title)) return undefined;
              const hit: RawWorkHit = {
                ref: { provider: "hardcover", externalId: String(bid) },
                title,
                authors: [{ name, ref }],
                coverUrl: asString(asRecord(b.image)?.url),
                firstPublishedYear: asNumber(b.release_year),
              };
              return hit;
            })
            .filter((h): h is RawWorkHit => h !== undefined),
        } satisfies RawAuthor;
      },
    );
  }

  getSeries(
    externalId: string,
    signal: AbortSignal,
  ): Promise<ProviderResult<RawSeries>> {
    const id = Number(externalId);
    if (!Number.isInteger(id)) return Promise.resolve(fail("invalid"));
    return this.graphql(
      `query Series($id: Int!) {
        series(where: {id: {_eq: $id}}, limit: 1) {
          id name description is_completed author { name }
          book_series(
            distinct_on: position
            order_by: [{position: asc}, {book: {users_count: desc}}]
            where: {position: {_is_null: false}, ${SERIES_ENTRY_FILTER}}
          ) { ${SERIES_ENTRY_FIELDS} }
          unnumbered: book_series(
            order_by: {book: {users_count: desc}}
            limit: ${MAX_UNNUMBERED_SERIES_ENTRIES}
            where: {position: {_is_null: true}, ${SERIES_ENTRY_FILTER}}
          ) { ${SERIES_ENTRY_FIELDS} }
        }
      }`,
      { id },
      signal,
      (data) => {
        const s = asRecord(asArray(data.series)[0]);
        const name = asString(s?.name);
        if (!s || !name) return undefined;
        return {
          ref: { provider: "hardcover", externalId },
          name,
          description: asString(s.description)?.trim() || undefined,
          isCompleted:
            typeof s.is_completed === "boolean" ? s.is_completed : undefined,
          author: asString(asRecord(s.author)?.name),
          entries: companionsLast(
            [...asArray(s.book_series), ...asArray(s.unnumbered)]
              .map((bs) => {
                const rec = asRecord(bs);
                const b = asRecord(rec?.book);
                const bid = asNumber(b?.id);
                const title = asString(b?.title);
                if (!rec || !b || bid === undefined || !title) return undefined;
                const position = asNumber(rec.position);
                return {
                  work: {
                    ref: {
                      provider: "hardcover" as const,
                      externalId: String(bid),
                    },
                    title,
                    authors: authorsFrom(b.contributions),
                    coverUrl: asString(asRecord(b.image)?.url),
                    firstPublishedYear: asNumber(b.release_year),
                    pageCount: asNumber(b.pages),
                    rating: asNumber(b.rating),
                    ratingsCount: asNumber(b.ratings_count),
                    description: shortBlurb(asString(b.description)),
                  },
                  position,
                  positionLabel:
                    position === undefined ? undefined : String(position),
                  // Positive integers are main entries; 1.5 etc. are novellas
                  // and position 0 is a companion book.
                  isPrimary:
                    position !== undefined &&
                    Number.isInteger(position) &&
                    position > 0,
                };
              })
              .filter((e): e is NonNullable<typeof e> => e !== undefined),
          ),
        } satisfies RawSeries;
      },
    );
  }

  /** Every edition of the book that has a cover, most read first. */
  getEditions(
    externalId: string,
    signal: AbortSignal,
  ): Promise<ProviderResult<RawEdition[]>> {
    const id = Number(externalId);
    if (!Number.isInteger(id)) return Promise.resolve(fail("invalid"));
    return this.graphql(
      `query Editions($id: Int!) {
        editions(
          where: {book_id: {_eq: $id}, image: {url: {_is_null: false}}},
          order_by: {users_count: desc},
          limit: ${MAX_COVER_EDITIONS}
        ) { ${EDITION_FIELDS} }
      }`,
      { id },
      signal,
      (data) =>
        Array.isArray(data.editions)
          ? asArray(data.editions).flatMap((e) => {
              const edition = editionFromJson(asRecord(e) ?? {});
              return edition?.coverUrl ? [edition] : [];
            })
          : undefined,
    );
  }

  /**
   * Hardcover's own "readers also liked" list for the book (about 100, most
   * similar first), the first [limit] of them, and the book's tropes and
   * genres. Two requests: the list holds ids only.
   */
  async similar(
    externalId: string,
    limit: number,
    signal: AbortSignal,
  ): Promise<ProviderResult<SimilarBooks>> {
    const id = Number(externalId);
    if (!Number.isInteger(id)) return fail("invalid");
    const seed = await this.graphql(
      `query Similar($id: Int!) {
        books(where: {id: {_eq: $id}}, limit: 1) { cached_tags cached_similar_book_ids }
      }`,
      { id },
      signal,
      (data) => asRecord(asArray(data.books)[0]),
    );
    if (!seed.ok) return seed;
    // Tropes, then genres. Moods ("Adventurous") don't name a kind of book.
    const themes = themesOf(seed.data.cached_tags, ["Tag", "Genre"], 4);
    // Room for the bundles and partial books left out below.
    const ids = similarIds(seed.data.cached_similar_book_ids)
      .filter((x) => x !== id)
      .slice(0, limit + 10);
    if (ids.length === 0) return ok({ hits: [], themes });
    const books = await this.graphql(
      `query SimilarBooks($ids: [Int!]!) {
        books(where: {id: {_in: $ids}, canonical_id: {_is_null: true}, is_partial_book: {_eq: false}}) {
          id title subtitle release_year pages image { url }
          contributions(limit: 3) { author { id name } }
          book_series(limit: 1) { position series { name } }
        }
      }`,
      { ids },
      signal,
      (data) => (Array.isArray(data.books) ? asArray(data.books) : undefined),
    );
    if (!books.ok) return books;
    const byId = new Map<number, RawWorkHit>();
    for (const b of books.data) {
      const hit = similarBookToHit(asRecord(b));
      if (hit && !isBundleTitle(hit.title))
        byId.set(Number(hit.ref.externalId), hit);
    }
    // Most similar first, as Hardcover ranks them.
    const hits = ids.flatMap((x) => {
      const hit = byId.get(x);
      return hit ? [hit] : [];
    });
    return ok({ hits: hits.slice(0, limit), themes });
  }

  trending(): Promise<ProviderResult<RawWorkHit[]>> {
    return Promise.resolve(fail("unsupported"));
  }

  private graphql<T>(
    query: string,
    variables: Record<string, unknown>,
    signal: AbortSignal,
    map: (data: Record<string, unknown>) => T | undefined,
  ): Promise<ProviderResult<T>> {
    return guard(async () => {
      if (!this.isEnabled()) return fail("unsupported", "no token configured");
      if (!(await this.budget.tryTake()))
        return fail("rateLimited", "shared budget exhausted");
      const token = this.token();
      const res = await this.fetchJson(ENDPOINT, {
        method: "POST",
        signal,
        headers: {
          "Content-Type": "application/json",
          Authorization: token.startsWith("Bearer ")
            ? token
            : `Bearer ${token}`,
        },
        body: JSON.stringify({ query, variables }),
      });
      if (res.status !== 200) return fail(statusToError(res.status));
      const body = asRecord(res.json);
      if (asArray(body?.errors).length > 0) {
        return fail(
          "invalid",
          asString(asRecord(asArray(body?.errors)[0])?.message),
        );
      }
      const data = asRecord(body?.data);
      const mapped = data ? map(data) : undefined;
      return mapped === undefined ? fail("notFound") : ok(mapped);
    });
  }
}

/** Leaves out duplicate records, partial books and collections. */
const SERIES_ENTRY_FILTER = `book: {canonical_id: {_is_null: true}, is_partial_book: {_eq: false}}, compilation: {_eq: false}`;

const SERIES_ENTRY_FIELDS = `position
  book { id title release_year pages rating ratings_count description image { url } contributions(limit: 3) { author { id name } } }`;

/** How much of a book's blurb a series page shows. */
const SERIES_BLURB_CHARS = 400;

/** How many editions "Choose a cover" can offer. */
const MAX_COVER_EDITIONS = 200;

/** Unnumbered books have no position to deduplicate on, so cap them. */
const MAX_UNNUMBERED_SERIES_ENTRIES = 20;

/**
 * Box sets and multi-book bundles, by title. Hardcover's `compilation` flag
 * can't be used: it marks single-volume collections like The Assassin's Blade
 * and misses some sets.
 */
export function isBundleTitle(title: string): boolean {
  return /\bbooks?\s+\d|\bbox(ed)?\s*set\b|\bbundle\b|\bcomplete\b.*\bcollection\b|;/i.test(
    title,
  );
}

const EDITION_FIELDS = `id isbn_10 isbn_13 pages audio_seconds release_date edition_format title
  publisher { name } image { url } language { code3 }`;

const BOOK_FIELDS = `id title subtitle description release_date pages
  image { url }
  contributions(limit: 5) { author { id name } }
  book_series { position series { id name } }
  cached_tags`;

function formatFrom(
  raw: string | undefined,
  audioSeconds: number | undefined,
): EditionFormat | undefined {
  if (audioSeconds && audioSeconds > 0)
    return raw?.toLowerCase().includes("audible") ? "audible" : "audiobook";
  if (!raw) return undefined;
  const f = raw.toLowerCase();
  if (f.includes("kindle")) return "kindle";
  if (f.includes("epub")) return "epub";
  if (f.includes("ebook") || f.includes("e-book") || f.includes("digital"))
    return "ebook";
  if (f.includes("mass market")) return "massMarket";
  if (f.includes("paper")) return "paperback";
  if (f.includes("hard")) return "hardcover";
  if (f.includes("audio")) return "audiobook";
  return "other";
}

function authorsFrom(contributions: unknown) {
  return asArray(contributions)
    .map((c) => asRecord(asRecord(c)?.author))
    .map((a) => {
      const name = asString(a?.name);
      const id = asNumber(a?.id);
      return name
        ? {
            name,
            ref:
              id !== undefined
                ? { provider: "hardcover" as const, externalId: String(id) }
                : undefined,
          }
        : undefined;
    })
    .filter((a): a is NonNullable<typeof a> => a !== undefined);
}

function editionFromJson(e: Record<string, unknown>): RawEdition | undefined {
  const id = asNumber(e.id);
  if (id === undefined) return undefined;
  const isbn13 = asString(e.isbn_13);
  const isbn10 = asString(e.isbn_10);
  const audio = asNumber(e.audio_seconds);
  return {
    ref: { provider: "hardcover", externalId: String(id) },
    title: asString(e.title),
    format: formatFrom(asString(e.edition_format), audio),
    isbn13: isbn13 && isValidIsbn13(isbn13) ? cleanIsbn(isbn13) : undefined,
    isbn10: isbn10 && isValidIsbn10(isbn10) ? cleanIsbn(isbn10) : undefined,
    publisher: asString(asRecord(e.publisher)?.name),
    publishedDate: asString(e.release_date),
    pageCount: asNumber(e.pages),
    audioDurationSec: audio,
    coverUrl: asString(asRecord(e.image)?.url),
    language: asString(asRecord(e.language)?.code3),
  };
}

function bookFromJson(
  b: Record<string, unknown> | undefined,
): RawWork | undefined {
  const id = asNumber(b?.id);
  const title = asString(b?.title);
  if (!b || id === undefined || !title) return undefined;
  const editions = asArray(b.editions)
    .map((e) => editionFromJson(asRecord(e) ?? {}))
    .filter((e): e is RawEdition => e !== undefined);
  return {
    ref: { provider: "hardcover", externalId: String(id) },
    title,
    subtitle: asString(b.subtitle),
    authors: authorsFrom(b.contributions),
    description: asString(b.description),
    firstPublishedDate: asString(b.release_date),
    coverUrl: asString(asRecord(b.image)?.url),
    pageCount: asNumber(b.pages),
    genres: themesOf(b.cached_tags, ["Genre"], 5),
    series: asArray(b.book_series)
      .map((bs) => {
        const rec = asRecord(bs);
        const series = asRecord(rec?.series);
        const name = asString(series?.name);
        const sid = asNumber(series?.id);
        const position = asNumber(rec?.position);
        return name
          ? {
              name,
              ref:
                sid !== undefined
                  ? { provider: "hardcover" as const, externalId: String(sid) }
                  : undefined,
              position,
              isPrimary: position !== undefined && Number.isInteger(position),
            }
          : undefined;
      })
      .filter((s): s is NonNullable<typeof s> => s !== undefined),
    editions,
    isbns: editions
      .flatMap((e) => [e.isbn13, e.isbn10])
      .filter((i): i is string => !!i),
  };
}

/**
 * Up to [perCategory] of the most used tags in each of [categories] of a
 * book's `cached_tags` (`{"Genre": [{tag, count}, …], "Mood": …, "Tag": …}`),
 * in the order of [categories], each name once.
 */
export function themesOf(
  cachedTags: unknown,
  categories: string[],
  perCategory: number,
): string[] {
  const all = asRecord(cachedTags);
  const out: string[] = [];
  const seen = new Set<string>();
  for (const category of categories) {
    const tags = asArray(all?.[category])
      .map((t) => {
        const rec = asRecord(t);
        return {
          name: (asString(rec?.tag) ?? asString(t) ?? "").trim(),
          count: asNumber(rec?.count) ?? 0,
        };
      })
      .filter((t) => t.name.length > 0)
      // Stable: equal counts keep Hardcover's order.
      .sort((a, b) => b.count - a.count);
    let taken = 0;
    for (const t of tags) {
      if (taken >= perCategory) break;
      const key = t.name.toLowerCase();
      if (seen.has(key)) continue;
      seen.add(key);
      out.push(t.name);
      taken++;
    }
  }
  return out;
}

/** A blurb cut at a word to about [SERIES_BLURB_CHARS], or undefined. */
export function shortBlurb(text: string | undefined): string | undefined {
  const t = text?.replace(/\s+/g, " ").trim();
  if (!t) return undefined;
  if (t.length <= SERIES_BLURB_CHARS) return t;
  const cut = t.slice(0, SERIES_BLURB_CHARS);
  const space = cut.lastIndexOf(" ");
  return `${trimEndPunctuation(space > 200 ? cut.slice(0, space) : cut)}…`;
}

/** Drops trailing spaces and , . ; : without a backtracking regex. */
function trimEndPunctuation(s: string): string {
  let end = s.length;
  while (end > 0 && " \t\n\r,.;:".includes(s.charAt(end - 1))) end--;
  return s.slice(0, end);
}

/** Book ids from `cached_similar_book_ids`, as numbers or `{id}` objects. */
function similarIds(raw: unknown): number[] {
  return asArray(raw)
    .map((x) => asNumber(x) ?? asNumber(asRecord(x)?.id))
    .filter((x): x is number => x !== undefined && Number.isInteger(x));
}

function similarBookToHit(
  b: Record<string, unknown> | undefined,
): RawWorkHit | undefined {
  const id = asNumber(b?.id);
  const title = asString(b?.title);
  if (!b || id === undefined || !title) return undefined;
  const bs = asRecord(asArray(b.book_series)[0]);
  return {
    ref: { provider: "hardcover", externalId: String(id) },
    title,
    subtitle: asString(b.subtitle),
    authors: authorsFrom(b.contributions),
    coverUrl: asString(asRecord(b.image)?.url),
    firstPublishedYear: asNumber(b.release_year),
    seriesName: asString(asRecord(bs?.series)?.name),
    seriesPosition: asNumber(bs?.position),
    pageCount: asNumber(b.pages),
  };
}

/** Position 0 holds companion books, which shouldn't lead the reading order. */
function companionsLast<T extends { position?: number }>(entries: T[]): T[] {
  return [
    ...entries.filter((e) => e.position !== 0),
    ...entries.filter((e) => e.position === 0),
  ];
}

function searchDocToHit(
  doc: Record<string, unknown> | undefined,
): RawWorkHit | undefined {
  const id = asNumber(doc?.id);
  const title = asString(doc?.title);
  if (!doc || id === undefined || !title) return undefined;
  const featured = asRecord(doc.featured_series);
  const seriesName =
    asString(asRecord(featured?.series)?.name) ??
    asString(featured?.name) ??
    asStrings(doc.series_names)[0];
  return {
    ref: { provider: "hardcover", externalId: String(id) },
    title,
    subtitle: asString(doc.subtitle),
    authors: asStrings(doc.author_names).map((name) => ({ name })),
    coverUrl: asString(asRecord(doc.image)?.url),
    firstPublishedYear: asNumber(doc.release_year),
    seriesName,
    seriesPosition:
      asNumber(doc.featured_series_position) ?? asNumber(featured?.position),
    pageCount: asNumber(doc.pages),
    isbns: asStrings(doc.isbns).slice(0, 20),
  };
}
