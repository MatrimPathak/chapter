# Chapter Admin (website)

The catalog tools from the app's **Profile → Admin** page, as a standalone
website: at-a-glance stats, Chapter's own catalogue (books with their
editions, authors with bios and photos, series in reading order), corrections to any book in the Hardcover catalog, merging
duplicates, and the reported-issues queue.

Books you add go into Chapter's own catalogue (`chapter_works`), kept apart
from the catalog cached from Hardcover (`catalog_works`), so an ISBN Hardcover
already has is no conflict. Readers don't see your catalogue yet.

The book form picks authors and series as you type (with "Add … as a new
author/series" opening their form in a dialog), takes genres, tropes and moods
as pills (type ";"), lets you add several editions at once, each with its own
title, subtitle, description and cover (Edition 1 shows the book's details as
placeholder text, later editions show Edition 1's; audiobook length and
narrators are asked only for audio formats), and shows a phone-sized preview of the
book's page beside it, laid out like the app's book page (colours from the
cover, light or dark). A sidebar button switches the site between light and
dark mode. Descriptions and bios use a rich-text editor; they're
stored as a checked document (`descriptionRich`, `bioRich`), never HTML.

It has no backend of its own. Every action calls Cloud Functions
(`adminStats`, `chapterUpsertBook`, `chapterSaveEdition`,
`chapterRemoveEdition`, `chapterUpsertAuthor`, `chapterUpsertSeries`,
`chapterGet`, `chapterFind`, `chapterDelete`, `adminUpsertWork`, `adminMergeWorks`, `adminListReports`,
`adminResolveReport`, plus `catalogSearch` and `catalogGetWork`), and they
check the Firebase `admin` custom claim on every call. The site only decides
what to show.

Stack: Vite + TypeScript + the Firebase JS SDK, no UI framework. Colours and
type follow the app's design system, light and dark.

## Run it locally against the emulators

```bash
# 1. In the repo root, with the admin functions in functions/:
firebase emulators:start --only auth,firestore,functions --project demo-chapter
# 2. Here:
npm ci
npm run dev:emulators   # http://localhost:5175
```

Against the staging project instead (fill in `.env.staging` first; see
`docs/08-staging.md`): `npm run dev:staging`. `firebase deploy --only hosting
--project staging` builds with `.env.staging`, and `--project prod` with
`.env.local` (`scripts/build-for-deploy.mjs`); any other project, or an empty
setting, stops the deploy.

In the Auth emulator, create a user and give it the claim
(`customAttributes: {"admin": true}`), then sign in. App Check is skipped in
emulator mode (the emulated functions don't enforce it).

## Production setup (once)

1. Firebase console → Project settings → **Add app → Web** ("Chapter Admin").
2. Firebase console → **App Check** → register that web app with
   **reCAPTCHA Enterprise** and copy the site key. Every admin function
   enforces App Check, so without this every call is refused.
3. Copy `.env.example` to `.env.local` and fill in the web app's config and the
   site key. These values are public (they ship in the page); never put a
   service-account key here.
4. Give your account the claim: `functions/scripts/set-admin.mjs`.

## Build and deploy

Merging a change to `main` deploys it: `.github/workflows/admin-web.yml`, set
up in `docs/09-admin-web-deploy.md`. By hand:

```bash
npm run build                      # → dist/
firebase deploy --only hosting:admin --project prod
```

`firebase.json` builds the site before a Hosting deploy (`predeploy`), so a
machine deploying by hand needs `admin-web/.env.local`.

## Checks

```bash
npm run lint && npm run typecheck && npm test && npm run build
```
