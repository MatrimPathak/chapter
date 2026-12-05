/**
 * Admin corrections to catalog works. They are stored apart from the work
 * (`catalog_overrides/{workId}`) and applied after every provider merge, so a
 * refresh from Hardcover can never undo them. Fields an admin set carry the
 * provenance `chapter`.
 */
import type {
  CatalogAuthorRef,
  CatalogSeriesRef,
  CatalogWork,
} from "../catalog/types";
import { CHAPTER_SOURCE } from "../catalog/types";

export interface SeriesOverride {
  name: string;
  position: number | null;
}

/** Only the fields present were set by an admin. `null` clears a field. */
export interface WorkOverride {
  title?: string;
  subtitle?: string | null;
  authors?: string[];
  description?: string | null;
  firstPublishedDate?: string | null;
  language?: string | null;
  genres?: string[];
  series?: SeriesOverride | null;
  coverUrl?: string | null;
  pageCount?: number | null;
  updatedAt: string;
  updatedBy: string;
}

export const OVERRIDE_FIELDS = [
  "title",
  "subtitle",
  "authors",
  "description",
  "firstPublishedDate",
  "language",
  "genres",
  "series",
  "coverUrl",
  "pageCount",
] as const;

const sameName = (a: string, b: string) =>
  a.trim().toLowerCase() === b.trim().toLowerCase();

function positionLabel(position: number | null): string | null {
  if (position === null) return null;
  return Number.isInteger(position)
    ? String(position)
    : String(Number(position.toFixed(2)));
}

/** [work] with [override] applied on top; [work] itself is left untouched. */
export function applyOverride(
  work: CatalogWork,
  override: WorkOverride | null | undefined,
): CatalogWork {
  if (!override) return work;
  const out: CatalogWork = structuredClone(work);
  const mark = (field: string) => {
    out.provenance[field] = {
      provider: CHAPTER_SOURCE,
      fetchedAt: override.updatedAt,
    };
  };
  if (override.title !== undefined) {
    out.title = override.title;
    mark("title");
  }
  if (override.subtitle !== undefined) {
    out.subtitle = override.subtitle;
    mark("subtitle");
  }
  if (override.authors !== undefined) {
    // Keep the author page link when the name is unchanged.
    out.authors = override.authors.map((name): CatalogAuthorRef => ({
      id: work.authors.find((a) => sameName(a.name, name))?.id ?? null,
      name: name.trim(),
    }));
    mark("authors");
  }
  if (override.description !== undefined) {
    out.description = override.description;
    mark("description");
  }
  if (override.firstPublishedDate !== undefined) {
    out.firstPublishedDate = override.firstPublishedDate;
    mark("firstPublishedDate");
  }
  if (override.language !== undefined) {
    out.language = override.language;
    mark("language");
  }
  if (override.genres !== undefined) {
    out.genres = [...override.genres];
    mark("genres");
  }
  if (override.series !== undefined) {
    const s = override.series;
    if (s === null) {
      out.series = [];
    } else {
      // Same series renumbered keeps its link to the series page.
      const known = work.series.find((x) => sameName(x.name, s.name));
      const primary: CatalogSeriesRef = {
        seriesId: known?.seriesId ?? null,
        name: s.name.trim(),
        position: s.position,
        positionLabel: positionLabel(s.position),
        isPrimary: true,
      };
      out.series = [
        primary,
        ...work.series.filter((x) => !sameName(x.name, s.name)),
      ];
    }
    mark("series");
  }
  if (override.coverUrl !== undefined) {
    out.coverUrl = override.coverUrl;
    mark("coverUrl");
  }
  if (override.pageCount !== undefined) {
    out.pageCount = override.pageCount;
    mark("pageCount");
  }
  return out;
}

/** [next] layered over [previous]: later admin edits win field by field. */
export function combineOverrides(
  previous: WorkOverride | null,
  next: WorkOverride,
): WorkOverride {
  return { ...(previous ?? {}), ...next };
}
