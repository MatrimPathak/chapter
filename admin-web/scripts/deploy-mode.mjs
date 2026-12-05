/**
 * Which settings file (Vite mode) a Hosting deploy builds with, from the
 * Firebase project being deployed to. An unknown project is refused, so a
 * staging deploy can never ship production settings, or the reverse.
 */
export const PROJECT_MODES = {
  "chapter-reads-prod": "production",
  "chapter-reads-staging": "staging",
};

/** @param {string | undefined} projectId */
export function modeFor(projectId) {
  const mode = projectId ? PROJECT_MODES[projectId] : undefined;
  if (!mode)
    throw new Error(
      `Don't know which admin-web settings to build for project "${projectId ?? ""}". ` +
        `Known: ${Object.keys(PROJECT_MODES).join(", ")} (scripts/deploy-mode.mjs).`,
    );
  return mode;
}

/** What a deployed site can't start without (src/firebase.ts `missingConfig`). */
export const REQUIRED_SETTINGS = [
  "VITE_FIREBASE_API_KEY",
  "VITE_FIREBASE_AUTH_DOMAIN",
  "VITE_FIREBASE_PROJECT_ID",
  "VITE_FIREBASE_APP_ID",
  "VITE_RECAPTCHA_ENTERPRISE_SITE_KEY",
];

/**
 * Settings that are empty, or that point at another project than
 * [projectId], in [env] (the values Vite loads for the mode).
 * @param {Record<string, string>} env
 * @param {string} projectId
 */
export function settingsProblems(env, projectId) {
  const problems = REQUIRED_SETTINGS.filter((k) => !env[k]).map(
    (k) => `${k} is empty`,
  );
  if (
    env.VITE_FIREBASE_PROJECT_ID &&
    env.VITE_FIREBASE_PROJECT_ID !== projectId
  )
    problems.push(
      `VITE_FIREBASE_PROJECT_ID is ${env.VITE_FIREBASE_PROJECT_ID}, not ${projectId}`,
    );
  if (env.VITE_USE_EMULATORS === "true")
    problems.push("VITE_USE_EMULATORS is on");
  return problems;
}
