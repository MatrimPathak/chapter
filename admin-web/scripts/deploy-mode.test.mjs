import { describe, expect, it } from "vitest";

import { modeFor, settingsProblems } from "./deploy-mode.mjs";

describe("the Hosting build's settings", () => {
  it("follow the project being deployed to", () => {
    expect(modeFor("chapter-reads-prod")).toBe("production");
    expect(modeFor("chapter-reads-staging")).toBe("staging");
  });

  it("are refused for any other project, or none", () => {
    expect(() => modeFor("demo-chapter")).toThrow(/demo-chapter/);
    expect(() => modeFor(undefined)).toThrow(/Known: chapter-reads-prod/);
  });

  it("must all be filled in, for that project, without the emulators", () => {
    const ready = {
      VITE_FIREBASE_API_KEY: "k",
      VITE_FIREBASE_AUTH_DOMAIN: "chapter-reads-staging.firebaseapp.com",
      VITE_FIREBASE_PROJECT_ID: "chapter-reads-staging",
      VITE_FIREBASE_APP_ID: "a",
      VITE_RECAPTCHA_ENTERPRISE_SITE_KEY: "r",
    };
    expect(settingsProblems(ready, "chapter-reads-staging")).toEqual([]);
    expect(
      settingsProblems(
        { ...ready, VITE_FIREBASE_API_KEY: "", VITE_USE_EMULATORS: "true" },
        "chapter-reads-staging",
      ),
    ).toEqual(["VITE_FIREBASE_API_KEY is empty", "VITE_USE_EMULATORS is on"]);
    expect(settingsProblems(ready, "chapter-reads-prod")).toEqual([
      "VITE_FIREBASE_PROJECT_ID is chapter-reads-staging, not chapter-reads-prod",
    ]);
  });
});
