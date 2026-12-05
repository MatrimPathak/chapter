/**
 * Gives (or takes away) the `admin` custom claim that opens Chapter's admin
 * tools. Run it yourself, signed in with an account that can manage the
 * Firebase project:
 *
 *   gcloud auth application-default login
 *   node scripts/set-admin.mjs --project <project-id> you@example.com
 *   node scripts/set-admin.mjs --project <project-id> you@example.com --remove
 *
 * The project is used as the quota project, so no extra gcloud step is needed.
 * The person must sign out of the app and back in (or wait up to an hour)
 * before the claim reaches their device.
 */
import { initializeApp, applicationDefault } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";

const args = process.argv.slice(2);
const projectAt = args.indexOf("--project");
const projectId = projectAt >= 0 ? args[projectAt + 1] : undefined;
const remove = args.includes("--remove");
const email = args.find(
  (a, i) => !a.startsWith("--") && (projectAt < 0 || i !== projectAt + 1),
);

if (!projectId || !email) {
  console.error(
    "Usage: node scripts/set-admin.mjs --project <project-id> <email> [--remove]",
  );
  process.exit(2);
}

// Local sign-ins (`gcloud auth application-default login`) carry no quota
// project, and the Auth API refuses calls without one: bill this project.
process.env.GOOGLE_CLOUD_QUOTA_PROJECT ??= projectId;
initializeApp({ credential: applicationDefault(), projectId });
const auth = getAuth();
const user = await auth.getUserByEmail(email);
const claims = { ...(user.customClaims ?? {}) };
if (remove) delete claims.admin;
else claims.admin = true;
await auth.setCustomUserClaims(user.uid, claims);
console.log(
  `${remove ? "Removed admin from" : "Made admin:"} ${email} (${user.uid}) on ${projectId}.`,
);
