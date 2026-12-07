# Staging

Staging is a second Firebase project, `chapter-reads-staging`, with the same
rules, functions and admin website as production but its own data, accounts
and secrets. Every change goes there first; production and the merge come
after it has been tried (TD-71).

| | Local | Staging | Production |
|---|---|---|---|
| Firebase project | `demo-chapter` (emulators) | `chapter-reads-staging` | `chapter-reads-prod` |
| `--project` alias | `default` | `staging` | `prod` |
| Admin website | `npm run dev:emulators` | `npm run dev:staging`, or https://chapter-reads-staging.web.app | `npm run build`, deployed to https://chapter-admin.web.app (Hosting site `chapter-admin`) |
| App | `--flavor dev -t lib/main_dev.dart` | `--flavor staging -t lib/main_staging.dart` ("Chapter Staging", installs beside the real app on Android) | `--flavor prod -t lib/main_prod.dart` |
| Data | Empty each run | Its own, kept | Readers' |

## 1. Create the project (once)

1. Firebase console → **Add project** → ID `chapter-reads-staging`. Its
   default Hosting site is https://chapter-reads-staging.web.app. If that ID
   is taken, pick another and change it in `.firebaserc` (the project and
   its `admin` Hosting target, which names the site),
   `admin-web/scripts/deploy-mode.mjs`, `admin-web/.env.staging` and
   `app/lib/core/firebase/firebase_options_staging.dart`.
2. Move it to the **Blaze** plan (Cloud Functions need it) and set a low budget
   alert.
3. **Firestore:** create the database in **Mumbai (`asia-south1`)**, the same
   region as the functions.
4. **Authentication → Sign-in method:** turn on Google.

## 2. Register the apps and fill in their settings (once)

None of these values are secrets; they identify the project.

1. **Android app** with package `com.chapterreads.chapter.staging`. Add the
   debug key's SHA-1 and SHA-256 (`cd app/android && ./gradlew signingReport`,
   variant `stagingDebug`). Copy the values into the Android entry of
   `app/lib/core/firebase/firebase_options_staging.dart`:
   ```bash
   firebase apps:sdkconfig ANDROID <android app id> --project staging
   ```
2. **iOS app** with bundle id `com.chapterreads.chapter` (iOS has no staging
   scheme; the staging entry point uses the same bundle id). Copy its values
   into the iOS entry the same way.
3. **Web app** "Chapter Admin (staging)". Copy its config into
   `admin-web/.env.staging`.
4. Until these are filled in, the staging app stops at start-up saying which
   values are empty, and a staging deploy of the admin website refuses to
   build.

## 3. App Check, secrets and your admin claim (once)

1. **App Check:** register the web app with reCAPTCHA Enterprise and put the
   site key in `admin-web/.env.staging`. Register the Android app with Play
   Integrity. Staging builds you install yourself use the debug provider: run a
   debug build, copy the debug token it logs, and add it under **Manage debug
   tokens**.
2. **Secrets** (staging has its own; use a separate Hardcover token if you can):
   ```bash
   firebase functions:secrets:set HARDCOVER_TOKEN --project staging
   ```
   ```bash
   firebase functions:secrets:set GOOGLE_BOOKS_KEY --project staging
   ```
   ```bash
   firebase functions:secrets:set SPOTIFY_CLIENT_ID --project staging
   ```
   ```bash
   firebase functions:secrets:set SPOTIFY_CLIENT_SECRET --project staging
   ```
   A value of one space hides Link Spotify, as in production.
3. **First deploy** (see §4), then sign in to the staging admin website once
   with Google and give your account the admin claim:
   ```bash
   cd functions && node scripts/set-admin.mjs --project chapter-reads-staging you@example.com
   ```
   Sign out and back in for it to take effect.
4. **Google sign-in in the app:** pass the staging project's OAuth web client
   id with `--dart-define=GOOGLE_SERVER_CLIENT_ID=…` (Authentication → Google →
   Web SDK configuration).

## 4. For every change: staging, then production, then merge

1. **Locally:** the checks pass (`npm test`, `npm run test:emulator` and
   `npm run lint` in `functions/`; `npm test` and `npm run build` in
   `admin-web/`; `flutter analyze` and `flutter test` in `app/`). Try it on the
   emulators if it touches the server.
2. **Deploy to staging** (needs the owner's approval, like any deploy):
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes,functions,hosting --project staging
   ```
   The admin website builds with `.env.staging` because the deploy is for the
   staging project (`admin-web/scripts/build-for-deploy.mjs`); it refuses a
   project it doesn't know, or empty settings.
3. **Try it on staging:** the admin website at
   https://chapter-reads-staging.web.app, and the app:
   ```bash
   cd app && flutter run --flavor staging -t lib/main_staging.dart
   ```
4. **Deploy to production** (separate approval), with the same command and
   `--project prod`, and check the change there.
5. **Merge** the pull request.

**The admin website is the exception:** merging a change to it deploys it to
production (TD-73, [09-admin-web-deploy.md](09-admin-web-deploy.md)), so try
it on staging or the emulators before merging, and skip it in step 4.

If staging shows a problem, fix it on the branch and repeat from step 1.
Nothing reaches production or `main` until staging looks right.
