import { describe, expect, it } from "vitest";

import type { CatalogWork } from "../catalog/types";
import { applyOverride, combineOverrides } from "./overrides";

const work: CatalogWork = {
  id: "w1",
  title: "Wrong title",
  subtitle: "A subtitle",
  authors: [
    { id: "a1", name: "Ann Author" },
    { id: "a2", name: "Bo Writer" },
  ],
  description: "From Hardcover",
  firstPublishedDate: "2015",
  language: "en",
  genres: ["Romance"],
  series: [
    {
      seriesId: "s1",
      name: "Off-Campus",
      position: 3,
      positionLabel: "3",
      isPrimary: true,
    },
  ],
  coverUrl: "https://covers/old.jpg",
  pageCount: 300,
  defaultEditionId: null,
  editions: [],
  providerIds: { hardcover: "1" },
  provenance: {
    title: { provider: "hardcover", fetchedAt: "2026-11-01T00:00:00.000Z" },
  },
  refreshedAt: "2026-11-01T00:00:00.000Z",
};
const at = "2026-12-04T00:00:00.000Z";

describe("applyOverride", () => {
  it("changes only the fields set, marking them as Chapter's", () => {
    const out = applyOverride(work, {
      title: "Right title",
      pageCount: 320,
      updatedAt: at,
      updatedBy: "admin",
    });
    expect(out.title).toBe("Right title");
    expect(out.pageCount).toBe(320);
    expect(out.description).toBe("From Hardcover");
    expect(out.provenance.title).toEqual({
      provider: "chapter",
      fetchedAt: at,
    });
    expect(out.provenance.pageCount?.provider).toBe("chapter");
    expect(out.provenance.description).toBeUndefined();
    expect(work.title).toBe("Wrong title"); // input untouched
  });

  it("null clears a field", () => {
    const out = applyOverride(work, {
      subtitle: null,
      coverUrl: null,
      updatedAt: at,
      updatedBy: "admin",
    });
    expect(out.subtitle).toBeNull();
    expect(out.coverUrl).toBeNull();
  });

  it("keeps author and series links when the name is unchanged", () => {
    const out = applyOverride(work, {
      authors: ["ann author", "New Person"],
      series: { name: "off-campus", position: 2.5 },
      updatedAt: at,
      updatedBy: "admin",
    });
    expect(out.authors).toEqual([
      { id: "a1", name: "ann author" },
      { id: null, name: "New Person" },
    ]);
    expect(out.series).toEqual([
      {
        seriesId: "s1",
        name: "off-campus",
        position: 2.5,
        positionLabel: "2.5",
        isPrimary: true,
      },
    ]);
  });

  it("a new series name has no link yet; null removes the series", () => {
    const renamed = applyOverride(work, {
      series: { name: "Briar U", position: 1 },
      updatedAt: at,
      updatedBy: "admin",
    });
    expect(renamed.series[0]).toMatchObject({
      seriesId: null,
      name: "Briar U",
    });
    expect(renamed.series[1]?.name).toBe("Off-Campus");
    expect(
      applyOverride(work, { series: null, updatedAt: at, updatedBy: "a" })
        .series,
    ).toEqual([]);
  });

  it("no override leaves the work as it is", () => {
    expect(applyOverride(work, null)).toBe(work);
  });
});

describe("combineOverrides", () => {
  it("later edits win field by field and earlier ones stay", () => {
    const first = {
      title: "One",
      pageCount: 100,
      updatedAt: "t1",
      updatedBy: "a",
    };
    expect(
      combineOverrides(first, {
        title: "Two",
        updatedAt: "t2",
        updatedBy: "b",
      }),
    ).toEqual({
      title: "Two",
      pageCount: 100,
      updatedAt: "t2",
      updatedBy: "b",
    });
  });
});
