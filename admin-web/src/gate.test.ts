import { describe, expect, it } from "vitest";

import { accessFor } from "./gate";

describe("accessFor", () => {
  it("is signedOut with no user", () =>
    expect(accessFor(null)).toBe("signedOut"));
  it("is notAdmin without the claim", () =>
    expect(accessFor({ email: "a@b.c" })).toBe("notAdmin"));
  it("is notAdmin for anything but admin: true", () => {
    expect(accessFor({ admin: "true" })).toBe("notAdmin");
    expect(accessFor({ admin: 1 })).toBe("notAdmin");
    expect(accessFor({ admin: false })).toBe("notAdmin");
  });
  it("is admin with admin: true", () =>
    expect(accessFor({ admin: true })).toBe("admin"));
});
