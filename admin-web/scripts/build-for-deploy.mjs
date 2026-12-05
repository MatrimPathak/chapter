/**
 * The Hosting predeploy build (firebase.json): `firebase deploy` sets
 * GCLOUD_PROJECT to the project being deployed to, and this builds the site
 * with that project's settings (.env.production → .env.local values for
 * production, .env.staging for staging).
 */
import { spawnSync } from "node:child_process";
import { URL, fileURLToPath } from "node:url";

import { loadEnv } from "vite";

import { modeFor, settingsProblems } from "./deploy-mode.mjs";

const project = process.env.GCLOUD_PROJECT;
let mode;
try {
  mode = modeFor(project);
} catch (e) {
  console.error(e instanceof Error ? e.message : String(e));
  process.exit(1);
}
const problems = settingsProblems(
  loadEnv(mode, process.cwd(), "VITE_"),
  project,
);
if (problems.length > 0) {
  console.error(
    `admin-web settings for ${project} aren't ready:\n  - ${problems.join("\n  - ")}\n` +
      (mode === "staging" ? "Fill in .env.staging." : "Fill in .env.local."),
  );
  process.exit(1);
}
console.warn(
  `Building admin-web for ${process.env.GCLOUD_PROJECT} (mode ${mode})`,
);
// The project's own tsc and vite, run with this same Node: nothing is
// looked up on PATH, and no shell is involved.
const local = (file) =>
  fileURLToPath(new URL(`../node_modules/${file}`, import.meta.url));
const run = (script, args) =>
  spawnSync(process.execPath, [local(script), ...args], { stdio: "inherit" });
const check = run("typescript/bin/tsc", ["--noEmit"]);
if (check.status !== 0) process.exit(check.status ?? 1);
const build = run("vite/bin/vite.js", ["build", "--mode", mode]);
process.exit(build.status ?? 1);
