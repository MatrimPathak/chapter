# Chapter Admin (website)

The catalog tools from the app's **Profile → Admin** page, as a standalone
website: at-a-glance stats, add a book, find and edit any catalog book, merge
duplicates, and the reported-issues queue.

It has no backend of its own. Every action calls the same Cloud Functions as
the app (`adminStats`, `adminUpsertWork`, `adminMergeWorks`,
`adminListReports`, `adminResolveReport`, plus `catalogSearch` and
`catalogGetWork`), and they check the Firebase `admin` custom claim on every
call. The site only decides what to show.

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

```bash
npm run build                      # → dist/
firebase deploy --only hosting --project chapter-reads-prod
```

`firebase.json` builds the site before a Hosting deploy (`predeploy`), so the
deploying machine needs `admin-web/.env.local`.

## Checks

```bash
npm run lint && npm run typecheck && npm test && npm run build
```
