import { describe, expect, it } from "vitest";

import {
  coloursFrom,
  dominant,
  formatDate,
  phoneZoomFor,
} from "./phonePreview";

describe("phone preview", () => {
  it("scales the phone to the room beside the form, kept whole", () => {
    // A tall window: the width sets the size.
    expect(phoneZoomFor(438, 2000)).toBe(1);
    // A short one: the height does.
    expect(phoneZoomFor(900, 90 + 868 * 0.75)).toBe(0.75);
    // Never past 1.2, nor under half size.
    expect(phoneZoomFor(4000, 4000)).toBe(1.2);
    expect(phoneZoomFor(100, 100)).toBe(0.5);
  });

  it("writes dates as the app does", () => {
    expect(formatDate("2016-03-12")).toBe("12 Mar 2016");
    expect(formatDate("2016-03")).toBe("Mar 2016");
    expect(formatDate("2016")).toBe("2016");
    expect(formatDate("Spring 2016")).toBe("Spring 2016");
  });

  it("takes the cover's strongest common colour", () => {
    // Mostly a strong red, some white and black.
    const px: number[] = [];
    for (let i = 0; i < 60; i++) px.push(200, 30, 40, 255);
    for (let i = 0; i < 30; i++) px.push(255, 255, 255, 255);
    for (let i = 0; i < 10; i++) px.push(0, 0, 0, 255);
    const [r, g, b] = dominant(px)!;
    expect(r).toBeGreaterThan(150);
    expect(g).toBeLessThan(60);
    expect(b).toBeLessThan(60);
    const colours = coloursFrom([r, g, b]);
    expect(colours.light.accent).toMatch(/^hsl\(35\d |^hsl\([0-9] /);
    expect(colours.light["on-accent"]).toBe("#ffffff");
    expect(colours.dark.paper).toMatch(/ 6%\)$/);
  });
});
