# Chapter — Project Status

_Last updated: 2026-12-05 (Standalone admin website in review)_

This is Chapter's **central development tracker**. It is governed by the `chapter-phase-guard` skill (`.claude/skills/chapter-phase-guard/SKILL.md`): every phase gets a pre-phase and a post-phase update here, and all changes stay unstaged until you explicitly approve Git publishing. It is mirrored to Chronicle (`DOC-70718024`). The detailed specs live in `docs/` (canonical). There is deliberately no separate `CHAPTER.md`, to avoid duplicate trackers.

## Current state

| | |
|---|---|
| Last phase | **Bug-fix round: merged and deployed** as `4902a65` (PR #7, 2026-11-09). All 8 roadmap phases are complete. |
| Active phase | **Standalone admin website (2026-12-05): COMPLETED WITH WARNINGS, in review** on `claude/standalone-book-admin-site-e82aaf` from `main` at `71bcf12`. Previously: **Home reading features (2026-12-02): COMPLETED WITH WARNINGS, in review** on `claude/home-screen-reading-features-589203` from `main` at `37405c4`. Earlier: **two phases in review (2026-12-01, both COMPLETED WITH WARNINGS):** Hardcover reliability for scans and imports (branch `hardcover-budget-fix`) and Series progress loading (branch `series-progress-all`, stacked on it). Both from `main` at `b008660`; functions not deployed. Release is BLOCKED on owner items: docs/07 Also in review: Choose a cover, parts 1 and 2, on `cover-choice` (PR #15). Also in review: Add it yourself on `manual-add` (PR #17). |
| Last Spotify work | **Spotify account linking (Tier B): COMPLETED WITH WARNINGS, in review.** Built and tested with fakes. Live testing waits on your Spotify Client ID and secret. See the pre-phase record below. |
| Git publishing authorization | Granted 2026-12-03 to commit and push `claude/home-screen-reading-features-589203` and open a ready-for-review PR to `main` ("Create PR"). Merge NOT GRANTED. Earlier: granted 2026-12-01 to commit and push `hardcover-budget-fix` and `series-progress-all` and open draft PRs ("Push the branches"). Merge and functions deploy NOT GRANTED. |
| Repository | Public at `MatrimPathak/chapter`. `main` at `8dfa0c4`, four required CI checks. |

---

## A. Product overview

- **Vision:** Chapter, *"Your reading life, in one place."* A calm, private reading companion built around the loop Pick a book → Read → Record a session → Update progress → Resume. Not a social network or a Goodreads clone. Details: [docs/01](docs/01-product-requirements.md), Chronicle 00 (master brief).
- **Core functionality:** discovery and ISBN scanning; library with statuses and flags; Work/Edition model with unified cross-format progress; durable reading timer and sessions; goals, calendar and honest insights; notes, ratings, authors and series; Audible/Kindle (manual) and Spotify (deep-link) integrations; offline-first sync; export and account deletion.
- **Technology stack:** Flutter/Dart, Material 3 with a custom design system, Riverpod, GoRouter, Freezed/json_serializable · Firebase Auth (Google + Apple on iOS), Firestore, Cloud Functions (TypeScript), App Check, Analytics (opt-in), Crashlytics · Drift/SQLite as the local source of truth · Metadata from Hardcover → Open Library → Google Books, called server-side only.
- **Architecture:** feature-first Clean Architecture (presentation → domain ← data). Drift is the source of truth, with a transactional outbox and HLC sync to Firestore. Book providers sit behind a server-side `BookMetadataProvider` abstraction. Details: [docs/02](docs/02-system-architecture.md), [docs/03](docs/03-data-architecture.md), [docs/05](docs/05-security-and-offline.md).

## B. Development roadmap

The approved 8-phase roadmap ([docs/06](docs/06-roadmap.md)) takes precedence over the skill's generic 13-phase list, as the skill allows. The mapping:

| Approved phase | Covers skill phases | Status | Sprint | Epic | Depends on | Acceptance criteria (summary) |
|---|---|---|---|---|---|---|
| 1 Architecture | 1 (planning part) | **COMPLETED** | S0 `SPR-42047023` ✅ | `EPIC-71627278` ✅ | — | 10 deliverables documented, API restrictions identified, user approval ✅ |
| 2 Foundation | 1 (setup), 2 (auth), 12 (sync core), 13 (rules core) | **COMPLETED WITH WARNINGS** | S1 `SPR-23171703` ✅ | `EPIC-44901932` | 1 | Sign in/out on Android (iOS through CI); profile syncs across 2 devices; rules tests and golden tests pass |
| 3 Discovery | 3, 6, 10 (author/series pages) | **COMPLETED WITH WARNINGS** | S2 `SPR-98903782` ✅ | `EPIC-18960125` | 2, `SPIKE-88083021` | Search works with Hardcover disabled; scan-to-add < 10 s; merge fixture tests |
| 4 Library & editions | 4, 5, 7 | **COMPLETED WITH WARNINGS** | S3 `SPR-37736430` ✅ | `EPIC-56567522` | 3 | Lossless offline sync (forced-conflict test); unified progress tests |
| 5 Reading experience | 8 | **COMPLETED WITH WARNINGS** | S4 `SPR-95482499` ✅ | `EPIC-67485420` | 4 | Exact recovery after the app is killed; DND restored on every exit path |
| 6 Goals & insights | 9, 10 (notes, ratings) | **COMPLETED WITH WARNINGS** | S5 `SPR-77033075` ✅ | `EPIC-36313679` | 5 | StatsEngine handles empty, sparse and dense data with no misleading output |
| 7 Integrations | 11 | **COMPLETED WITH WARNINGS** | S6 `SPR-71995979` ✅ | `EPIC-20596928` | 4 | Each integration fails independently (fault-injection tests) |
| 8 Quality & release | 12 (soak), 13 | **COMPLETED WITH WARNINGS** (store acceptance BLOCKED) | S7 `SPR-01414265` ✅ | `EPIC-07850843` | 2–7 | NFR targets met; export and deletion verified; store-ready |

Releases: v0.1.0-alpha `RLS-90193041` (Phases 2–4) · v0.2.0-beta `RLS-56098621` (5–6) · v1.0.0 `RLS-88037731` (7–8). Dates are tentative.

## C. Feature status

Statuses: NOT STARTED · PLANNED · IN PROGRESS · IN REVIEW · COMPLETED · BLOCKED. "Designed" doesn't mean "implemented": modules marked NOT STARTED are design only.

| # | Module | Phase | Status | Notes |
|---|---|---|---|---|
| 1 | Authentication & onboarding | 2 | COMPLETED WITH WARNINGS | Code complete and tested. Verified end to end on the Android emulator with the Auth emulator. Real Google/Apple sign-in BLOCKED on B1. |
| 2 | Book discovery & search | 3 | COMPLETED WITH WARNINGS | Hardcover is primary and was verified live on production 2026-11-07 (W9, `BUG-06768893`), with Open Library then Google Books as fallbacks. Your Google Books key worked in a direct test but hasn't been seen through the app (W10). |
| 3 | Personal library | 4 | COMPLETED WITH WARNINGS | Add (detail + scanner), statuses, favourite, remove (tombstone), Library tab with shelves, grid/list, sort, favourites filter and search. Author/genre/series filters and progress sort added in Phase 6. Wishlist UI still deferred (W18). |
| 4 | Book & edition management | 4 | COMPLETED WITH WARNINGS | Owned editions, active-edition switch, overrides in the model. Override and calibration editing UI deferred (W18). |
| 5 | ISBN barcode scanning | 3 | COMPLETED WITH WARNINGS | Scan, validation, lookup and confirmation done. Physical-device test pending (W12). "Add to library" (owned by default) and duplicate detection added in Phase 4. |
| 6 | Reading progress | 4 | COMPLETED WITH WARNINGS | Append-only events, ProgressMapper (proportional, calibrated, unknown length), page/percent/time sheet, Mark as read at 100 %, honest finish estimate, Continue Reading on Home. |
| 7 | Reading sessions & focus timer | 5 | COMPLETED WITH WARNINGS | Durable timer, recovery, end alert, editable summary, history, Android DND. Verified on the Android emulator. iOS code is written but has never been compiled (W22). |
| 8 | Reading goals | 6 | COMPLETED | Year, month, custom; books, pages, minutes; history kept; progress computed, never stored. |
| 9 | Reading calendar & insights | 6 | COMPLETED WITH WARNINGS | StatsEngine with thresholds, calendar, bars, rankings, neutral streaks. Unprofiled on large histories (W31). |
| 10 | Author & series management | 3 (pages), 6 (organization) | IN PROGRESS | Author and series pages done (Phase 3). Series entities come from Hardcover, connected in production since 2026-11-07. Library can filter by author and series (Phase 6). |
| 11 | Personal notes & ratings | 6 | COMPLETED WITH WARNINGS | Notes with page anchors and conflict copies; half-star rating and review. |
| 12 | Audible integration | 7 | COMPLETED WITH WARNINGS | Manual only, because there is no public API: audiobook edition, time progress, listening labels, store link. Goodreads, StoryGraph and Kindle clippings imports are also in this phase; none tested with real export files (W35). |
| 13 | Spotify integration | 7 | COMPLETED WITH WARNINGS | Search links, plus Web API account linking (Tier B). Tier B is deployed; linking and now playing are confirmed with a real account through the local emulators, production linking is untested (see "Spotify account linking" pre-phase record). |
| 14 | Offline synchronization | 2 (core) → 8 | COMPLETED WITH WARNINGS | Soak-tested across three simulated devices in Phase 8. Phase 2 core done (outbox, HLC, per-field LWW, SyncEngine, Firestore transaction push). Phase 4 adds collection pull with persisted cursors, atomic multi-document batches and append-only creates. |
| 15 | Profile & settings | 2 (prefs), 8 (export/deletion) | COMPLETED WITH WARNINGS | Export and deletion done in Phase 8. Phase 2 part done: identity, theme, consents, sync status, sign-out. Export and deletion in Phase 8. |

Open blockers and spikes: **B3 store accounts, release key and App Check registration** (yours; docs/07) · Hardcover production-use permission `SPIKE-88083021` (token is set and Hardcover is live; written permission or a documented terms position is still open before public release) · iOS build pipeline `SPIKE-29567026` · B1 Firebase projects · B2 Android licenses.

## D. Technical decisions

| # | Date | Area | Decision | Ref |
|---|---|---|---|---|
| TD-1 | 2026-11-04 | Metadata / Firebase | Providers implemented in Cloud Functions (TypeScript); Blaze plan accepted; secrets in Secret Manager | docs/02 D1 |
| TD-2 | 2026-11-04 | Auth | Android + iOS for v1; Sign in with Apple on iOS (App Store 4.8) | docs/01 §8 |
| TD-3 | 2026-11-04, changed 2026-11-10 | Navigation | Home · Library · Shelves · Reading · Profile, with Search as a top-bar icon on every tab | docs/02 §6 |
| TD-4 | 2026-11-04 | Offline sync | Drift as the single source of truth; transactional outbox + HLC; Firestore offline persistence disabled | docs/02 D2–D3 |
| TD-5 | 2026-11-04 | Data model | Append-only ProgressEvents and Sessions; ReadThroughs for rereads; per-field LWW for library entries | docs/03 §4 |
| TD-6 | 2026-11-04 | Book/Edition | Work and Edition are separate aggregates; progress belongs to the work as a fraction; cross-format mapping is labelled approximate | docs/02 D5, docs/03 §7 |
| TD-7 | 2026-11-04 | Metadata | Field-level merge with provenance; auto-merge only on hard identifiers; user corrections stay in user space | docs/04 §1, docs/02 D6 |
| TD-8 | 2026-11-04 | Firestore | Flat user subcollections and a split global catalog (changed from the brief's proposal) | docs/03 §2 |
| TD-9 | 2026-11-04 | Integrations | No unofficial Audible or Kindle APIs; Spotify Tier A deep links by default, Tier B Web API behind a flag | docs/04 §2–4 |
| TD-10 | 2026-11-04 | Product | Optional DNF status, half-star ratings, Want to Read as the default status on add | docs/01 §8 |
| TD-12 | 2026-11-04 | State mgmt | `riverpod_generator` dropped (its `analyzer` conflicts with `drift_dev`); providers are hand-written with Riverpod 3.3 | docs/02 §5 |
| TD-13 | 2026-11-04 | Auth | Apple sign-in through `firebase_auth`'s `AppleAuthProvider`; the `sign_in_with_apple` package is not needed | docs/02 §7 |
| TD-14 | 2026-11-04 | Firestore | `users/{uid}` profile fields are flat (not nested `preferences{}`) for per-field LWW and rule allow-listing | docs/03 §2.2 |
| TD-15 | 2026-11-04 | Dev env | `dev` flavor runs against the Firebase Emulator Suite with offline project `demo-chapter`; the emulator-only test sign-in exists only when `USE_EMULATORS` is true | app/README.md |
| TD-16 | 2026-11-04 | Build | Generated code is not committed; CI runs `build_runner`. Kotlin Gradle plugin 2.3.0 (required by firebase_auth 7). Formatter page width 100. | — |
| TD-17 | 2026-11-04 | Firestore | Catalog editions are embedded in `catalog_works` (≤ 50) instead of a `catalog_editions` collection: one read per detail screen, with `catalog_isbn` for lookups | docs/03 §2.1 |
| TD-18 | 2026-11-04 | Metadata | Hardcover and Google Books are enabled only when their secrets are set; Google keyless access is unusable (quota 0) | docs/04 §1.5–1.6 |
| TD-19 | 2026-11-04 | Tooling | Functions ESLint `no-non-null-assertion` off (tsconfig `noUncheckedIndexedAccess` makes `!` the idiomatic narrowing); `explicit_to_json` on for json_serializable | functions/eslint.config.mjs, app/build.yaml |
| TD-20 | 2026-11-04 | Dev env | The demo Firebase API key uses the `AIza…`/39-character format the Android Functions SDK validates; Riverpod auto-retry disabled app-wide (explicit "Try again" instead); Gradle heap 3 GB | firebase_options_dev.dart, bootstrap.dart |
| TD-21 | 2026-11-04 | Scope | "Add to library" and library-level duplicate detection move from Phase 3 to Phase 4, where the library entity exists. Phase 3 does catalog-level dedupe | this file |
| TD-23 | 2026-11-04 | Sync | A multi-document change commits locally in one SQLite transaction with a shared outbox `batchId`, but rows are pushed one by one, in order (not as one Firestore WriteBatch). Every op is idempotent (LWW merge or create-if-absent), so a partial push is safe and completes on retry | lww_store.dart, sync_engine.dart |
| TD-24 | 2026-11-04 | Progress | Current progress is the *newest* event (recordedAt, ties broken by UUIDv7 id), not the highest fraction, so a reader can move backwards. Events are never edited | progress_event.dart |
| TD-25 | 2026-11-04 | Library | Entries are keyed by work id and denormalize a book summary (offline Home/Library). Removal is a `removed` tombstone; read-throughs and events are kept, and a re-add continues the history | library_models.dart |
| TD-26 | 2026-11-04 | Status rules | Reading opens a read-through (or resumes an open one); Read/DNF close it; pausing (to Want to Read) keeps it open; Read without tracking records a finished read-through without a start date; finishing a tracked read appends a 100 % event; logging progress implies Reading | lww_library_repository.dart |
| TD-27 | 2026-11-04 | State | User-scoped stream providers watch only the uid and *read* the repository; shelf joins happen in widgets, not in derived providers. Avoids Riverpod's "markNeedsBuild during build" assertion on sign-out | library_providers.dart |
| TD-28 | 2026-11-05 | Focus | Android DND uses `setInterruptionFilter` on every API level, not a hand-built `AutomaticZenRule`. Confirmed on API 36: the system creates a visible rule, "Do Not Disturb (Chapter Dev)". Previous filter stored with the live session and cleared once restored | docs/04 §5, FocusModeChannel.kt |
| TD-29 | 2026-11-05 | Notifications | End alert scheduled for an absolute UTC instant; exact only when the system already allows it, otherwise inexact (Play restricts the exact-alarm permission). Recorded time never depends on it. Ongoing notification carries `timeoutAfter` so it clears itself if the process dies | local_session_notifications.dart |
| TD-30 | 2026-11-05 | Sessions | Live session lives in one `active_sessions` row, written before any side effect. Ended sessions wait in that row for the summary; saving deletes it in the same transaction as the session and progress event. Saved sessions are create-only | session_service.dart |
| TD-31 | 2026-11-05 | Exit order | Exit path restores DND first, then clears the stored filter, then touches notifications. Notification failures are ignored, so they can't block DND or saving | session_service.dart |
| TD-32 | 2026-11-05 | Dependencies | `wakelock_plus` conflicts with `connectivity_plus` (SDK constraint), so screen wake goes through our own `chapter/focus` channel | channel_focus_mode.dart |
| TD-33 | 2026-11-05 | Focus | DND is also restored natively by `FocusRestoreReceiver` (alarm at the planned end, re-armed after reboot), so it needs no running app. Chapter only undoes DND it turned on itself, and only while that DND is still in place; DND the reader had on, or changed since, is left alone. A paused session holds DND for at most its remaining time + 1 hour; resuming turns it back on | FocusRestore.kt, session_service.dart |
| TD-34 | 2026-11-05 | Stats | `StatsEngine` is pure and computed on demand from read-throughs, sessions and progress events. Pages = forward movement in the progress log per read-through (high-water mark), so re-reading isn't double counted and a reread counts again. Each risky statistic returns null below its threshold (constants in stats_engine.dart). Sessions bucket by stored local date; events by the device's current zone | stats_engine.dart |
| TD-35 | 2026-11-05 | Notes | Per-field LWW plus a text history of clocks. If an incoming edit doesn't descend from this device's text, the local text becomes a conflict copy whose id derives from the losing clock, so devices converge on one copy. A history over 20 edits can only cause an extra copy, never lost text | lww_notes_repository.dart |
| TD-36 | 2026-11-05 | Sessions | A deleted session is a create-only tombstone in its own table and collection, so it wins whichever arrives first. Its progress event stays, because the book really is at that page, but it is excluded from statistics | lww_library_repository.dart |
| TD-37 | 2026-11-05 | Charts | Bars are drawn with plain widgets and tokens rather than `fl_chart` (docs/02), avoiding another dependency conflict; the charts needed are simple | insights_screen.dart |
| TD-38 | 2026-11-05 | Finish dates | Finishing a tracked book means now. Otherwise the app asks: today, a date (no future dates; stored as local midday) or "I don't remember" (Read shelf only, counts nowhere). A dated untracked read also gets a 100 % event on that date, so books and pages goals agree. Dates can be corrected on the book page | library_sheets.dart, lww_library_repository.dart |
| TD-39 | 2026-11-05 | Import | Imports go through a persistent `import_rows` queue, not a blocking loop: the server allows 30 ISBN lookups a minute. Single-flight runner, concurrency 3, one-minute pause on rate limits, five minutes on other failures, and every failure contained. The queue lives in the per-user database, so sign-out can't leak it to another account | import_queue.dart, import_runner.dart |
| TD-40 | 2026-11-05 | Import | Matching is strict: ISBN, then exact normalised title with a shared author. A missed book is listed; a wrong one would corrupt history. Existing entries are never overwritten, only an empty rating or review is filled, and a removed book stays removed | import_runner.dart, lww_library_repository.dart |
| TD-41 | 2026-11-05 | Import | Imported read-throughs, events and notes use ids derived from the file's content (`imp_<key>_…`, `kc_<hash>`) and create-if-absent writes, so reimporting, on any device, can't duplicate or restore deleted notes | lww_library_repository.dart, clippings_importer.dart |
| TD-42 | 2026-11-05 | Integrations | The status provider is the failure boundary: anything thrown or emitted as an error becomes `unavailable` on that card. Platform plugins sit behind `LinkOpener` and `TextFilePicker` so failures can be injected in tests | integrations_providers.dart, platform_ports.dart |
| TD-43 | 2026-11-05 | Spotify | Tier A uses public search links, not curated playlists, until real playlists are chosen. Tier B isn't in the app at all | integration.dart |
| TD-44 | 2026-11-05 | Import | Failed lookups retry after 30 s, doubling to the 5-minute limit, and success resets it. On the emulator a slow first run left books waiting the full 5 minutes although the server had finished | import_runner.dart |
| TD-45 | 2026-11-05 | Library | Adding a removed book as Read restores its finished read when none is in progress, instead of recording a new one and asking for a date. Adding it as Reading still starts a reread | lww_library_repository.dart |
| TD-46 | 2026-11-05 | Sync | Remote clocks are always adopted, however far ahead (was: refuse beyond an hour). A later local edit must beat what it saw, and refusal stalled sync. Clocks may run ahead of real time, which only affects ordering. A wrong-clock device that edits while others are offline can still win that field, as last-writer-wins allows. One failing document no longer blocks its batch; the cursor stays back so it's redelivered next launch | hlc.dart, sync_engine.dart |
| TD-47 | 2026-11-05 | Privacy | Crash reports send the error's type and stack, never its message. Harder debugging, accepted, to keep the consent screen's promise | crash_scrubber.dart |
| TD-48 | 2026-11-05 | Account | The server enforces a sign-in within 5 minutes for deletion; the client only reacts. Order: revoke tokens, delete data, delete Auth user last, so any failure can be retried | deleteAccount.ts |
| TD-49 | 2026-11-05 | Backup | Android cloud backup and device transfer are off. The server holds the synced copy, and a restore could bring back deleted accounts. Unsynced changes don't survive a phone change | AndroidManifest.xml |
| TD-52 | 2026-11-06 | Toolchain | Flutter 3.47.9, Dart 3.13. Needed for `google_sign_in_ios` 6.4.0, whose GoogleSignIn 10 resolves the shared-library conflict with Firebase 13 under Swift Package Manager | pubspec.yaml, ci.yml |
| TD-22 | 2026-11-04 | Metadata | Open Library author works come from search sorted by editions; bios and descriptions are cleaned of HTML and Markdown; page count falls back to a print edition | docs/04 §1.5 |
| TD-55 | 2026-11-09 | Editions | A book page shows the edition you arrived at, then your own, then an English default. Only owned editions are listed | book_detail_screen.dart |
| TD-53 | 2026-11-09 | Spotify | Authorization Code flow with the client secret, server-side, instead of PKCE. A leaked stored refresh token is useless without the secret | functions/src/spotify |
| TD-56 | 2026-12-01 | Metadata | One Hardcover budget shared by every function and instance, in Firestore with a 3-token lease. A provider that failed is never reported as "not found": ISBN lookups say `unavailable`, searches `degraded` | functions/src/catalog/rateLimiter.ts, docs/04 §1.2 |
| TD-54 | 2026-11-09 | Metadata | Open Library and Google Books are off by your decision until you ask for them; Hardcover only | functions/src/catalog/callables.ts |
| TD-57 | 2026-12-02 | Design system | Cover colours come from Flutter's own `ColorScheme.fromImageProvider` (fidelity variant), mapped onto Chapter's roles by `ChapterColors.fromScheme`; no palette package. A tinted card washes the surface with 14 % accent instead of using the primary container, which fidelity makes too dark for neutral text | chapter_colors.dart, cover_palette.dart |
| TD-58 | 2026-12-02 | Home | Recommended for you only suggests a Want to Read book already in your library (your decision after the phone check): scored by your taste in authors (×2) and genres from read books, 4+ ratings and favourites; no catalog searches; series books past #1 and books in Continue your series skipped | features/home/domain/recommendation.dart |
| TD-65 | 2026-12-05 | Admin website | The catalog admin tools also run as a standalone website in `admin-web/` (Vite + TypeScript + Firebase JS SDK, no UI framework), served by Firebase Hosting. It has no backend: it calls the same callables as the app's Admin page, which check the `admin` claim; the site's own gate only decides what to show. App Check uses reCAPTCHA Enterprise on the web; emulator mode skips it. Strings are only ever inserted as text nodes, and covers load only over https | admin-web/, firebase.json |
| TD-11 | 2026-11-04 | Process | Tracked in Flowboard/Chronicle; `docs/` canonical; lifecycle governed by `chapter-phase-guard`; no Git staging or publishing without explicit approval | this file |

## Standalone admin website plan (pre-phase record)

_Started 2026-12-05 on `claude/standalone-book-admin-site-e82aaf` from `main` at `71bcf12`. Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request:** a standalone website for the Profile → Admin page (the catalog tools built in "Discover, wishlist and admin", 2026-12-04, still uncommitted on `claude/book-app-features-roadmap-778c05`).
- **Your decision (2026-12-05):** a Vite + TypeScript site in `admin-web/`, with the same tools as the in-app Admin page, built on this branch.
- **Scope:**
  1. `admin-web/`: Vite + TypeScript, Firebase JS SDK (Auth with Google, Functions in `asia-south1`, App Check with reCAPTCHA Enterprise). No UI framework.
  2. Sign-in gate: Google sign-in; only accounts whose token has the `admin` claim get past it (the server checks it again on every call).
  3. Screens: At a glance (`adminStats`); Add a book and Edit book (`adminUpsertWork`, same fields and checks as the app; edit sends only changed fields and clears emptied ones); Find a book (`catalogSearch`, then `catalogGetWork` to open it for editing or merging); Merge duplicates (`adminMergeWorks`, both books previewed, confirmation); Reported issues (`adminListReports`, `adminResolveReport`, open/fixed/dismissed).
  4. Emulator mode (`VITE_USE_EMULATORS=true`) talks to the Auth and Functions emulators and skips App Check.
  5. `firebase.json`: a Hosting entry serving `admin-web/dist`.
  6. CI is not changed in this phase.
- **Out of scope:** any change to the functions, rules or the Flutter app; deploying Hosting; registering the web app or App Check key (owner items); readers' "Report a problem" (it stays in the app).
- **Acceptance criteria:** AC1 a signed-out or non-admin user sees only the sign-in/lock screen (unit test of the gate). AC2 the book form builds the same `fields` as the app: only changed fields when editing, emptied fields cleared, bad pages/series number/date/cover refused (unit tests). AC3 every callable is called with the names and inputs the functions expect (unit tests with a fake caller). AC4 merge needs two different ids and a confirmation. AC5 `npm run lint`, `npm run typecheck`, `npm test` and `npm run build` pass in `admin-web/`. AC6 the site loads in a browser against the emulators.
- **Dependencies:** the admin callables (deployed to `chapter-reads-prod` on 2026-12-04, code not yet on `main`). Live use needs: a Firebase Web app registered, a reCAPTCHA Enterprise key registered with App Check for it, and the `admin` claim set on your account (`functions/scripts/set-admin.mjs`).
- **Risks:** the site depends on callables whose code is only on an unmerged branch; if their inputs change there, the site must follow. Both branches change `firebase.json` (different keys). App Check is enforced, so the live site fails until the key is registered.
- **Blockers:** none for building. Live use is blocked on the three owner items above.

## Home reading features plan (pre-phase record)

_Started 2026-12-02 on local branch `claude/home-screen-reading-features-589203` from `main` at `37405c4`. Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your requests (four):** (1) Series progress on Home shows the top 3 series, highest completion first. (2) "Up next" (every Want to Read book) becomes **Continue your series**: up to 3 books that are the next part of a series whose latest book is read or being read. (3) A small **Recommended for you** section: one book picked from what you've read, your favourites and your most-read genre. (4) Colours taken from the book cover: the featured Continue Reading card on Home, and the whole book page.
- **Scope:**
  1. `SeriesProgress.completion` = (books read + progress of the one being read) / books in the series. Home's top 3 and View all's In progress sort by it, highest first; not-started and completed series fill Home only when fewer than 3 are in progress (unchanged).
  2. `continueYourSeries`: for each in-progress series, the book after the one being read (or the first unread when nothing is being read); skipped when that book is itself being read or there is none. Max 3, highest completion first. Shown with cover and "Book N · Series". Books not in the library open their catalog page. Replaces "Up next" on Home; the Library's Want to Read shelf is unchanged.
  3. Recommendation: authors and genres scored from read books (1), rated 4+ (+1) and favourites (+2). One catalog search by the top author, then the top genre, then trending; the first result not already in the library is shown with its reason ("Because you like …"). Hidden when nothing qualifies or the catalog fails. One cached search per query per app session.
  4. Cover palette: Flutter's built-in `ColorScheme.fromImageProvider` (no new dependency) → `ChapterColors.fromScheme` → `ChapterTheme` built from those colours. Cached per cover URL and brightness; falls back to the normal theme while loading, on failure or with no cover. Applied to the featured Continue Reading card (tinted) and the whole book detail page.
- **Acceptance criteria:** AC1 series sort by completion (unit test with your three examples); AC2 Continue your series picks the right next books, max 3, and hides read/reading ones (unit test) and replaces Up next on Home (widget test); AC3 recommender scores and excludes library books, falls back author → genre → trending, hides on failure (unit tests); AC4 cover-derived colours meet WCAG AA for the same pairs as the base palette across several seed colours in both brightnesses (test); a failed or missing cover leaves the default theme (test); AC5 format, analyze and all tests pass.
- **Dependencies:** none new. Uses the existing catalog search (Hardcover) and `cached_network_image`.
- **Risks:** each Home load may cost up to 3 extra catalog searches for the recommendation (cached for the session, and the shared Hardcover budget applies); author and genre search quality depends on Hardcover; colour extraction decodes each cover once on the device (small cost, done off the first frame); a cover with very little colour gives a near-neutral palette.
- **Blockers:** none.
- **Change after phone check (2026-12-02, your request, COMPLETED WITH WARNINGS):** Recommended for you must only suggest books already in your library. New rule: one Want to Read book, scored by your taste (authors and genres from read books, 4+ ratings and favourites); skips books in Continue your series and books past #1 of a series; the reason names the author or genre that matched; hidden when no Want to Read book matches your taste. No catalog searches any more, so it works offline. Acceptance: unit tests for scoring, exclusions and the empty case; Home widget test; analyze, format, all tests; checked on the Samsung.
- **Second change after phone check (2026-12-02, your request, COMPLETED WITH WARNINGS):** (a) Continue your series prefers a book you own: after the latest book read or being read, the first later book in your library; only when none is in your library, the next book from the catalog, marked with a "not in your library" badge on its cover (and in its screen-reader label). (b) On the cover-tinted Continue Reading card the progress bar's empty track can vanish against the card for some covers; make it visible for every cover colour. Acceptance: unit tests for the in-library preference and fallback; a contrast test of track against card across cover colours in both themes; analyze, format, all tests; checked on the Samsung.
- **Third change (2026-12-02, your request, COMPLETED):** Continue your series uses the same style as Recommended for you: one card per book (small cover, title, series line, a coloured note), stacked, instead of a sideways row of covers. "Not in your library" becomes the note with a "+" icon instead of a cover badge. One shared card widget for both sections. Acceptance: Home widget tests updated; analyze, format, all tests; checked on the Samsung.
- **Fourth change (2026-12-02, your request, COMPLETED WITH WARNINGS):** don't show books that aren't released yet, in Continue your series and Recommended for you. Series entries from Hardcover carry only `release_year`, so the app hides a book whose release year is after the current year; a book due later in the current year still shows (exact dates need a server change and a functions deploy). Acceptance: unit tests for both sections; analyze, format, all tests; checked on the Samsung.
- **Fifth change (2026-12-02, your report, COMPLETED):** Series progress bars. (a) The next book's segment had an orange (accent) outline, the colour of "being read", so The Love Hypothesis book 2 and ACOTAR book 5 looked like books in progress: the next book keeps its own state's style (outlined if in the library, faint if not), and only a book being read is orange. (b) Unreleased books stay on the bar, drawn as an empty slot, but don't count toward the completion used to order series (read ÷ released books); when the next book isn't out yet the card says when it comes out instead of "Next". Acceptance: unit tests for completion with unreleased books; widget test for the segment styles and the line; analyze, format, all tests; checked on the Samsung.
- **Sixth change (2026-12-02, your decision, COMPLETED):** a series where every released book is read (caught up, waiting for the next release) sorts below series still partway through, in Series progress on Home and In progress on View all. Acceptance: unit test for `caughtUp`; Home widget test of the order; analyze, format, all tests; checked on the Samsung.
- **Seventh change (2026-12-02, your request, COMPLETED WITH WARNINGS — not yet seen on the phone, which was locked):** Home order: Continue your series and Recommended for you right after Also in progress (before Series progress and This week). A visible button on the This week card that opens the stats page (Insights); the whole card stays tappable too. Acceptance: Home widget tests for the order and the button; analyze, format, all tests; checked on the Samsung.

## Choose a cover, part 2: every cover (pre-phase record)

_Started 2026-12-01 on branch `cover-choice` (PR #15), after part 1. Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your report:** on the phone, "Choose a cover" showed only one cover. What you want: whether a book was scanned, searched by name or by ISBN, a way to change its cover to any of the covers available.
- **Cause:** the sheet only offers covers of editions Chapter has saved. An ISBN lookup saves the book's full edition list only if a second Hardcover call succeeds; if it fails (likely on production while the 6-a-minute budget is live), just the scanned edition is saved, and that copy counts as fresh for 30 days. The catalog also keeps at most the 25 most-read editions per book.
- **Scope:**
  1. Server: new callable `catalogGetCovers({workId})`: every edition of the book with a cover, from Hardcover (up to 200), with format, publisher, date, language and ISBN; cached for a day. If Hardcover can't be reached, it returns the saved editions' covers and says it's partial.
  2. Server: an ISBN lookup whose full edition list failed is saved as due for refresh, not fresh for 30 days.
  3. App: the cover sheet loads that list (showing Loading), merged with the saved editions, your edition first, the current one marked; a partial list says so.
  4. App: switching back to an edition whose cover you chose keeps that cover in Library and Home (Codex finding on #15).
- **Out of scope:** books added by hand (they have no Hardcover record; they keep their own cover); uploading a photo.
- **Acceptance criteria:** the callable returns every distinct cover with its labels and caches it (tests); a failed full lookup is saved as stale (test); the sheet shows covers the saved work didn't have (widget test); choose → switch away → switch back keeps the cover (repository test); functions lint, typecheck and tests; app analyze, format and tests pass.
- **Dependencies:** a functions deploy (needs your approval) before the phone gets the full list; until then the sheet falls back to saved editions.
- **Risks:** one more Hardcover call when the sheet opens (cached a day, from the shared budget once #13 is deployed); App Check applies as for other catalog calls.

## Choose a cover plan (pre-phase record)

_Started 2026-12-01 on local branch `cover-choice` from `main` at `5292e70`. Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request:** sometimes the cover doesn't match your copy. Show the covers the catalog has, let you pick the one that matches, and make it your default.
- **Findings:** Hardcover keeps a cover per edition, and Chapter already stores them (`CatalogEdition.coverUrl`). Checked live: *It's Not Summer Without You* has 29 editions, 26 with their own distinct cover, including the Penguin UK paperback (9780241636015). Your copy's cover comes from your active edition (`UserEdition.coverUrl`, then the catalog edition's) and is copied onto the library entry (`coverUrl`), which Library and Home show.
- **Scope:** on the book page of a book in your library, tapping the cover opens "Choose a cover": every distinct cover from the book's editions, labelled with format, publisher, year and language, your edition's first, the current one marked. Choosing one saves it on your active edition and the library entry, so the book page, Library and Home all show it. New repository method `setCover(workId, coverUrl)`.
- **Out of scope:** uploading your own photo; covers of editions Chapter hasn't stored (the catalog keeps the 25 most-read editions per book, plus any you scanned); a server or rules change (none needed: both fields already exist).
- **Acceptance criteria:** the sheet lists each distinct cover once, yours first and the current one marked (widget test); choosing one updates the book page and the library entry (widget test); it survives reopening the book (repository test); books not in the library don't offer it; `flutter analyze`, `dart format` and `flutter test` pass.
- **Dependencies:** none. App only.
- **Risks:** switching to a different edition later replaces the cover with that edition's (the cover follows the copy you're reading); external cover links can break if Hardcover moves an image.

## Series progress loading plan (pre-phase record)

_Started 2026-12-01 on local branch `series-progress-all` from `main` at `b008660`. Status: **COMPLETED WITH WARNINGS** (see history). This record was written after the code, not before: a process miss._

- **Your report:** Series progress lists only 3 series. *A Court of Thorns and Roses*, 4 of 7 read with nothing being read, is missing, and only appears after starting book 5. Your rule: every started series shows, whether or not a book in it is being read.
- **Findings:** the rule is already what the code does: a new widget test with your exact case (7 books, 1 to 4 read, nothing being read) puts the series under "In progress" in View all. Hardcover numbers ACOTAR 1 to 7 cleanly (checked live). What hides series: they're fetched one at a time and any that fails (busy Hardcover, rate limit, offline) is silently dropped, with no retry until the set of series changes or the screen is reopened. On production, the 6-per-minute per-instance Hardcover budget (see the Hardcover reliability plan) makes such failures likely for a library with many series. A series whose books carry no series link (added by hand, or an ISBN on a Hardcover record without the series) can't show either; not addressed here.
- **Scope:** retry failed series twice (after 3 s and 10 s); report any still missing as "Couldn't load N series." with Try again on Home and View all; show Loading on View all while series load instead of "Nothing here yet."; a series the catalog doesn't know isn't retried.
- **Acceptance criteria:** your case shows under In progress (test); a series that fails twice then loads still shows (test); one that keeps failing shows the note and Try again loads it (test); analyze, format and all tests pass.
- **Dependencies / risks:** none new; app only. Each retry pass costs one request per failed series.

## Hardcover reliability plan (pre-phase record)

_Started 2026-12-01 on local branch `hardcover-budget-fix` from `main` at `b008660`. Status: **COMPLETED WITH WARNINGS** (see history)._

- **Tickets:** `BUG-97609550` (false "not found"), `US-31737245` (shared budget).
- **Objective:** a book Hardcover knows is never reported as "not found" because Hardcover was busy or slow, and Chapter can use Hardcover's full 60 requests a minute. Your report: a scan said "No book found for ISBN …", and the same scan worked a few minutes later.
- **Cause (from the code on `main`):** Hardcover is the only provider (TD-54). (1) `lookupIsbnAll` drops failed providers, so a timeout, a spent budget or an open circuit breaker ends as `not-found`. (2) The Hardcover budget is a per-instance token bucket of 60 / 10 = 6 requests a minute, while each of the 6 catalog functions can run up to 10 instances: one quiet instance gets 6 a minute, and the total across instances isn't capped at 60. (3) A spent local budget counts as an outage, so 5 of them open the breaker for 60 s. (4) The importer reads a degraded (failed) search as "no match" and marks the row unmatched for good.
- **Scope:**
  1. Server: ISBN lookup reports `unavailable`, not `not-found`, when a provider failed and none answered (a saved copy is still served if there is one).
  2. Server: one Hardcover budget shared by every catalog function and instance, kept in Firestore (`ops_rateLimits`) with a small local lease to limit writes. A spent budget or a 429 no longer trips the circuit breaker.
  3. App: the scanner and ISBN entry show "Couldn't reach the book catalog. Try again in a moment." for network, outage and rate-limit failures; the importer retries a degraded search later instead of marking the row unmatched.
- **Out of scope:** a "scan many" mode (later phase, your call); the quota fallback and Hardcover permission spikes (`SPIKE-67231590`, `SPIKE-88083021`, next).
- **Acceptance criteria:** an ISBN lookup with Hardcover failing returns `unavailable` (test); with Hardcover answering "not found" it still returns `not-found` (test); the shared budget allows at most its limit per minute across two orchestrators sharing one store (test); a spent budget doesn't open the breaker (test); the scanner shows the new message on outage (widget test); the importer leaves a row queued on a degraded search (test); functions lint, typecheck and tests pass; `flutter analyze`, `dart format` and `flutter test` pass.
- **Dependencies:** none new. Production only changes after an approved deploy.
- **Risks:** every Hardcover call adds a Firestore transaction (the lease keeps it to about one per few calls); one shared document handles about 1 write a second, which the lease keeps under; if Firestore is down the budget refuses, so lookups report `unavailable` rather than overrunning Hardcover.

## Add it yourself plan (pre-phase record)

_Started 2026-12-01 on local branch `manual-add` from `main` at `5292e70`. Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request:** an "Add it yourself" button and a bottom-sheet form to add any book by hand, capturing every detail the app needs.
- **Today:** a hand-added book is only possible for an ISBN no catalog knows (scanner, empty ISBN search), saved as `manual-<isbn13>`, with title, one author, pages, a cover link, format and status.
- **Scope:**
  1. Entry points: Search shows "Can't find a book? Add it yourself"; a name search with no results offers it next to Scan; the scanner and empty ISBN search keep theirs, with the ISBN filled in.
  2. The form: title (required), subtitle, authors (comma-separated, several), ISBN (optional, ISBN-10 or -13, checked), format, pages (print/ebook) or length in hours and minutes (audiobooks), publisher, year first published, series name and number, genres (comma-separated), cover link (https), reading status (finish date asked for Read), and "I own this copy".
  3. Saving: with an ISBN, `manual-<isbn13>` and edition `isbn-<isbn13>` as today; without one, `manual-<uuid>` and edition `own-<uuid>`. Everything goes on the library entry (`BookSummary`) and the edition (`UserEdition`); no new fields, so no rules change.
- **Out of scope:** linking a typed series to the catalog's series (a hand-typed series doesn't count in Series progress); a description; uploading a photo for the cover.
- **Acceptance criteria:** "Add it yourself" opens from Search with and without results (widget tests); every field is saved where the app reads it (widget/repository test); a bad ISBN or cover link is refused; a book without an ISBN can be added; an audiobook saves its length; existing manual-book tests still pass; `flutter analyze`, `dart format`, `flutter test` pass.
- **Dependencies:** none. App only.
- **Risks:** a book added by hand that the catalog does know stays separate from the catalog book; Search and Library already show it like any other.

## ISBN-first editions plan (pre-phase record)

_Started 2026-11-29 on branch `claude/isbn-first` from `main` at `f3761a6`. Status: **COMPLETED WITH WARNINGS** (see history)._

- **Objective:** the ISBN decides which book and edition the reader has. Adding a book always ends in a specific ISBN (or a Kindle/Audible edition with none), and the book page always shows that edition.
- **Scope (your four answers):**
  1. **Verify the ISBN when adding from search.** The add sheet lists editions with cover, format and ISBN, plus Scan ISBN and Type ISBN. Add stays disabled until an edition is chosen. Physical editions without an ISBN aren't offered.
  2. **One book, several ISBNs.** One library entry and one reading progress per work. The active edition sets the cover and pages.
  3. **No ISBN.** Kindle and Audible editions can be added without one. An ISBN Hardcover doesn't know is still saved: on a known work it becomes the reader's own edition (format and pages typed in); scanned or typed with no match, the reader types title, author and pages and the book is saved as `manual-<isbn13>`.
  4. **Scanning or typing an ISBN** adds exactly that edition, owned, as the active one, with no other editions offered.
  5. **Old data:** wipe every user's library data in production (library, read-throughs, editions, progress, sessions, notes, goals, shelves). Accounts and settings stay. Approved by you; cannot be undone.
- **Acceptance criteria:** search → add can't finish without an ISBN choice (or a no-ISBN digital edition); scan/typed ISBN adds that edition and the book page shows its ISBN, cover and pages; an unknown ISBN can be saved by hand and opens on its own book page; analyze, format and all tests pass; production data wiped and reported.
- **Dependencies:** none new. Firestore rules don't restrict work or edition id formats, so no rules change is expected.
- **Risks:** books added by hand have no catalog page (no description, series or author link); the phone keeps its local Drift copy after the server wipe, so it needs Clear data or a reinstall; the wipe is irreversible.

## Series progress plan (pre-phase record)

**Status:** COMPLETED (2026-11-29). Asked for by you; on branch `claude/daily-goal` alongside the uncommitted daily goal work. Publishing NOT GRANTED.

**Objectives:** see how far you are through each series you're reading.

**Scope (your choices):** a Series progress section on Home, below Continue reading. Each series shows its name, a bar with one segment per main book (numbered by position), coloured by state: read solid, reading in the accent colour with its progress, in your library or TBR outlined, not in your library faint. When no book is being read, the next one is highlighted with "Next: n · title". A summary gives the total, read, in-library and current book. Only series read in order are shown: book 1 started, or every earlier book read. Below: Completed series and Did not start (books in your library, none read), each with View all.

**Data:** library entries' `seriesId` and `seriesPosition`, plus the catalog series (`catalogGetSeries`, cached), using its main numbered books only. Series are fetched one at a time to stay inside Hardcover's rate limit. No new stored data, rules or server changes.

**Acceptance criteria:** AC1 in-order series show with correct counts and bar states. AC2 series with a gap (a later book read before an earlier one) are left out. AC3 Completed and Did not start counts and lists are right. AC4 the next book is highlighted when nothing in the series is being read.

**Risks:** a first Home load with many series sends one catalog lookup per series; uncached ones go to Hardcover. Series without a catalog ID can't be shown.

**Actual result:** AC1 to AC4 met, plus a change you asked for after seeing it: Home always shows up to three series (in progress first, then not started, newest activity first, then completed), so the section isn't empty when nothing is underway; an In progress count appears when more than three are. Files: new `features/series_progress/` (domain and section), a `/series-progress/:kind` route, Home, `app_en.arb`; 11 rule tests and 3 screen tests.

**Also built this session, on the same branch, at your request:** pull down on Home or Profile to retry refused saves (`SyncEngine.retryRejected`); remove a book from a shelf by swiping left in list view or holding a cover in grid view, with Undo; with Spotify linked, Music for reading shows Open Spotify and your own playlists; Spotify links open the Spotify app (`spotify:` links), falling back to the browser; Read and Reading badges on book covers everywhere (Want to Read has none, your choice); Published dates read "12 Mar 2016", and unreleased books show "Comes out …" under the title; the Android themed icon now shades the bookmark, pages and pin differently. Checked on your Samsung (production): the Spotify app opening, the cover badges, the Series progress View all page and the themed icon.

**Verification:** analyzer and format clean; `flutter test` 602 passed, 24 skipped; 154 server, 78 rules and 15 integration tests passed. On your Samsung: three series cards with bars and "Next" lines. Your whole library is Want to Read, so no series is in progress yet and that state is checked only by tests.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:2ce90d2ed2a95fb84fae2120de99790a7412af322ff55e5ecdbf33f544224e85 -->

## Goals refresh on app resume (Phase 6 follow-up)

**Status:** COMPLETED.

**Scope and result:** `GoalsScreen` now rebuilds on app resume and reads the local date from the existing app clock. Daily progress and streaks refresh without a database write and keep their existing calculation rules. The listener is disposed with the screen. There are no new dependencies. A screen left in the foreground across midnight refreshes on its next rebuild.

**Verification:** Formatting and analysis passed. All 642 Flutter tests passed, including the new regression in `insights_flow_test.dart`. The regression reproduced stale progress on the original screen.


<!-- /coderabbit-ai-generated:v1 -->

## Daily reading goal plan (pre-phase record)

**Status:** COMPLETED WITH WARNINGS (2026-11-29). Asked for by you; branch `claude/daily-goal` from `main` at `a62c985`, nothing staged. Publishing NOT GRANTED.

**Objectives:** a goal that resets every day, so you can aim for a set amount of reading daily.

**Scope (your choices):** a new "Every day" option when adding a goal, counted in pages or minutes (your pick per goal). Home shows today's progress and a streak of days in a row the goal was met; the Goals screen lists it too. Editing changes the target; deleting stops it.

**Data:** the existing `users/{uid}/goals/{id}` document with `period: "daily"`, `start` set to the day it's created and `end` set to `9999-12-31`. Progress and streak are computed from sessions and progress events, never stored, like every other goal. No local database migration.

**Acceptance criteria:** AC1 create a daily pages or minutes goal. AC2 Home and Goals show today's value against the target. AC3 the streak counts consecutive days met, ending today, or yesterday when today isn't met yet, and never before the goal's start. AC4 the rules accept `daily` and still reject other unknown periods.

**Risks:** production needs a Firestore rules deploy, with your approval, before an app with this ships. Old rules reject `period: "daily"`, so creating the goal would fail to sync.

**Rules deployed 2026-11-29 with your approval** (`firebase deploy --only firestore:rules`, from the uncommitted `claude/daily-goal` working tree). The only change: `daily` is allowed as a goal period. Production rules are ahead of `main` until this branch is merged.

**Actual result:** AC1 to AC4 met. Files: `goal.dart` (`daily`, `dailyEnd`), `stats_engine.dart` (today's value and streak), `goals_screen.dart` (Every day option, pages or minutes only, daily first), `home_screen.dart` (section order: goals, Continue reading, Also in progress, Continue your series, Recommended for you, Series progress, This week with a "See your stats" button to Insights, Recent note), `app_en.arb`, `firestore.rules`, with tests in `stats_engine_test.dart` (6 new, including pages from updates without a session), `insights_flow_test.dart` and the rules test.

**Verification:** analyzer and format clean; `flutter test` 582 passed, 24 skipped; 154 server, 78 rules and 15 integration tests passed. On your Samsung (production): the 100-pages daily goal shows first on Home.

**Refused saves (fixed, at your request):** pulling down on Home or Profile now retries changes the server refused (`SyncEngine.retryRejected`), with two sync tests. On your Samsung this sent the daily goal refused before the rules deploy; the warning cleared and the outbox is empty. Home shows two goals at most, so the daily goal pushed the November pages goal off Home.

## Shelves plan (pre-phase record)

**Status:** COMPLETED WITH WARNINGS (2026-11-10). Built and checked on the simulator against the emulators. Warning: production rules and functions are deployed from PR #9, which isn't merged, so production is ahead of `main` (see Actual result). Publishing NOT GRANTED.

**Objectives:** group books into shelves you name, with Favorites built in, and give Shelves its own tab.

**Scope:** bottom bar becomes Home, Library, Shelves, Reading, Profile; Search moves to a top-bar icon on every tab. Library tabs start with All and lose the heart filter. Shelves screen: Favorites first (from the heart, can't be renamed or deleted), each shelf with name, count, a row of up to 5 books and View all; + New shelf. Shelf page: name, count, status breakdown, all books with sort, search and grid/list; Rename and Delete. Deleting a shelf never removes books from the library. Book page ⋮ menu: Add to shelf with checkboxes; a book can be on several shelves.

**Data:** `users/{uid}/shelves/{id}` and `users/{uid}/shelfBooks/{shelfId_workId}`, following the goals repository. No local database migration.

**Acceptance criteria:** AC1 create, rename and delete shelves, with library untouched by a delete. AC2 add and remove a book on several shelves. AC3 Favorites follows the heart and can't be renamed or deleted. AC4 shelves sync, and rules allow only the owner's valid documents. AC5 Search works from every tab. AC6 analyzer, formatting, Flutter, server, rules and integration tests pass.

**Risks:** production needs a Firestore rules deploy with your approval, or shelves won't sync there.

**Actual result:** all of the scope above, plus these additions you asked for during the build:
- Add books sheet on the shelf page, ticking library books on or off without leaving it, as a list or a grid (remembered). On Favourites a tick sets the heart.
- Sort and grid/list are remembered, in `users/{uid}`: one setting for Library, one shared by all shelf pages (`librarySort`, `libraryGrid`, `shelfSort`, `shelfGrid`, `addBooksGrid`).
- "My order" sort on shelf pages: drag by the handle in list view, hold and drag a cover in grid view. Each shelf keeps its own order (`position` on `shelfBooks`). Dragging is off while searching the shelf.
- Reading tab's "What are you reading?" lists only books in Reading (Want to Read removed).

**Files:** new `app/lib/features/shelves/` (domain, data, presentation), `app/lib/app/router/search_action.dart`, `app/test/features/shelves/shelves_flow_test.dart`. Changed: providers, routes, router, nav bar, Home, Library screen and sheets, Reading, Profile, user preferences and profile repository, `app_en.arb`, `firebase/firestore.rules`, rules and deleteAccount tests, discovery, library, session and accessibility tests, `docs/05-security-and-offline.md`.

**Rules deployed:** `firebase deploy --only firestore:rules --project chapter-reads-prod` released on 2026-11-10 with your approval, from the uncommitted working tree. The change only adds allowed fields and collections. Functions and indexes were not deployed.

**Published 2026-11-10 with your approval:** commit `61aa095` "Add Shelves, Spotify linking and edition fixes" pushed to `origin/claude/ios-simulator-dev-build-75f2e1`. Not merged; `main` is still `8dfa0c4`, so the deployed rules are ahead of `main`. The two untracked `app/ios/.../swiftpm/` folders were left out.

**Functions and indexes deployed 2026-11-10 with your approval:** `firebase deploy --only functions,firestore:indexes --project chapter-reads-prod`, from commit `61aa095`, after you set `SPOTIFY_CLIENT_ID` and `SPOTIFY_CLIENT_SECRET`. All 16 functions updated or created in asia-south1. Open Library and Google Books stay off in production too. The Firebase CLI doesn't exclude `functions/.secret.local` from the source upload, so that file was moved aside for the deploy and restored; do the same next time, or add it to the `ignore` list in `firebase.json`.

**Functions redeployed 2026-11-10 with your approval** from `ffbddcf` (review fixes): all 16 updated in asia-south1.

**Still to do:** the Redirect URI `https://asia-south1-chapter-reads-prod.cloudfunctions.net/spotifyOAuthCallback` is in the Spotify app. A real Spotify account linked on 2026-11-10 through the local emulators (dev build on the iOS Simulator): login, consent, callback, tokens stored server-side, "Linked as" shown in Profile. Now playing showed the real track, artist and cover on the session timer. Not yet tested: playlist and pause/play controls with real music, and linking against production. A production test on iOS is blocked until iOS has `GoogleService-Info.plist`, an iOS client ID and URL scheme for Google sign-in, and App Attest registration. Merge the branch to `main`. Ship a new app build.

**Moved after commit `61aa095`:** Link Spotify is now on the Spotify card in Connected services, at your request, and no longer in Profile. The card's Open button now goes straight to open.spotify.com instead of showing the list of playlists; the Music for reading sheet on the Reading tab is unchanged.

**Release order:** the rules deploy must come before the app. The profile rule only accepts listed fields, so a new app against old rules would have every profile write rejected, not just shelves.

**Spelling:** the built-in shelf reads "Favourites", matching the app's existing wording.

**Verification (2026-11-10, final code):** `flutter analyze` clean; `dart format` clean; `flutter test` 573 passed, 24 skipped; functions format, lint and typecheck clean; 150 server tests, 77 rules tests and 15 integration tests passed on an isolated emulator. On the iOS Simulator against the local emulators: new tabs and Search icon, Library on All, create and delete a shelf (book stayed in the library), Add to shelf, Add books list view, drag in grid and list, and the order synced to the emulator. Not exercised on the simulator: Rename, and the Add books grid (covered by tests or code paths only). A very fast simulated flick on the list handle didn't register; a normal-speed drag did.

**Known limits:** sort and layout are shared by all shelf pages, while each shelf keeps its own My order. Grid dragging has no screen-reader route (list view does). The test library shows A Court of Thorns and Roses twice, as two separate entries; this predates Shelves.

## Spotify account linking plan (pre-phase record) — Tier B

**Status:** COMPLETED WITH WARNINGS. Planned 2026-11-09 at your request; you approved building it for your Spotify app's 5 allow-listed accounts the same day. AC1 to AC8 are covered by automated tests with a fake Spotify. The live part of AC9 waits on your Client ID and secret. · **Tracking IDs:** none yet.

**Git check before planning:** branch `claude/ios-simulator-dev-build-75f2e1` at `8dfa0c4`, nothing staged; two untracked `swiftpm/` folders under `app/ios` from the iOS build. Publishing NOT GRANTED.

**Objectives:** offer every user a Link Spotify button (only 5 allow-listed Spotify accounts can complete it while the app is in Development mode), so linked users can see what's playing during a reading session, and start one of their playlists, without affecting anyone else or any core reading feature.

**Scope (in), built in this order:**
1. **Link and unlink, from a Link Spotify button in Settings (the Profile tab, Account section).** Tapping it opens Spotify's own login. Once linked, the row shows the Spotify display name with Unlink, or Reconnect if the sign-in has expired. Server-side sign-in and token storage sit behind it.
2. **Now playing** on the session timer, with cover art, title, artist, Spotify attribution and a link back to Spotify.
3. **Playback:** choose one of your playlists and start it on your active device, plus pause and resume. Depends on 2, because Spotify's policy requires cover art and metadata whenever playback happens.

**Scope (out):** public release to all users (Extended Quota is not reachable, see Risks); in-app audio; listening history or music statistics of any kind; curated playlists (TD-43); changes to Audible or Kindle.

**Expected implementation:**
- **Server (`functions/src/spotify/`):** callables `spotifyStatus`, `spotifyBeginLink`, `spotifyDisconnect`, `spotifyNowPlaying`, `spotifyListPlaylists`, `spotifyPlay`, `spotifyPause`, using the existing pattern (`requireUid`, App Check outside the emulator, `REGION`, zod validation). One public HTTPS function, `spotifyOAuthCallback`, is the redirect target. New secrets `SPOTIFY_CLIENT_ID` and `SPOTIFY_CLIENT_SECRET`.
- **Sign-in flow:** `spotifyBeginLink` creates a single-use `state` bound to the uid (10-minute expiry) and returns the authorize URL. The app opens it with the existing `url_launcher`. The callback checks `state`, exchanges the code server-side, checks the account with one API call, stores the tokens and shows a "return to Chapter" page. The app re-reads `spotifyStatus` when it resumes. No new app dependency, URL scheme or manifest change.
- **Storage:** tokens under `private_integrations/{uid}`, which clients can't reach (docs/05) and `deleteAccount` already removes. The device only ever receives status and now-playing data.
- **Who sees the button (your decision, 2026-11-09):** Link Spotify is shown to every signed-in user, with no Chapter-side allow-list or feature flag. The owner's Spotify app is in Development mode, so only the 5 accounts on Spotify's allow-list can complete linking. Anyone else gets a clear message after Spotify's login and no tokens are kept.
- **App:** a `SpotifyIntegration` behind the existing `Integration` boundary; the Link Spotify row in `ProfileScreen`'s Account section, the only place to link or unlink; now-playing card in `_TimerView`; polling every 15 s only while the timer is visible, stopped when backgrounded; new strings in `app_en.arb`; `musicBody` and `integrationSpotifyBody` replaced only for linked users.
- **Docs:** docs/04 §4, docs/05, `docs/store/data-safety.md` and the privacy policy.

**Proposed decisions (become TD entries on approval):**
- Use Spotify's Authorization Code flow with the client secret, server-side, instead of the PKCE named in docs/04. The exchange never happens on the device, and a leaked stored refresh token is then useless without the secret, which docs/05 already keeps in Secret Manager.
- Redirect through HTTPS and loopback only. Spotify's redirect rules require HTTPS except for explicit loopback addresses and don't list custom schemes.
- Playlists come from the user's own library, needing `playlist-read-private` and `playlist-read-collaborative`, because no curated playlists exist.
- Scopes are otherwise limited to `user-read-currently-playing`, `user-read-playback-state` and `user-modify-playback-state`.
- Spotify data is never written to sessions, the local database, insights, analytics or logs. Spotify's policy forbids derived listening metrics and requires deletion on disconnect.

**Acceptance criteria:**
- AC1: An allow-listed user taps Link Spotify in Settings, logs in on Spotify's page and returns to a row showing their Spotify name. Tests prove tokens never reach the client and that rules deny client access to the new paths.
- AC2: Every signed-in user sees Link Spotify in Settings. Users who haven't linked keep today's Spotify links and wording elsewhere in the app.
- AC3: A Spotify account missing from the developer allow-list gets a clear message and no tokens are kept (Spotify returns 403 for these accounts).
- AC4: Now playing shows cover art, title, artist, Spotify attribution and a link back. Polling stops when the timer isn't visible.
- AC5: Start, pause and resume work on an active device. No active device and no Premium each show their own message.
- AC6: Unlink in Settings deletes the tokens immediately, and account deletion removes all Spotify data (test).
- AC7: An expired or revoked sign-in (`invalid_grant`) shows Reconnect in Settings and nothing else breaks.
- AC8: Spotify errors, `QUOTA_EXCEEDED` and offline time affect only the music card. Sessions still start and save.
- AC9: `flutter analyze`, format, `flutter test`, functions lint, typecheck, unit, rules and integration tests pass, and a real Spotify account works end to end on the iOS simulator and the Android emulator.

**Dependencies (owner items):**
- A Spotify developer app on a Premium account, with its Client ID and secret set by you as local and production secrets.
- Redirect URIs registered in that app: `http://127.0.0.1:5001/demo-chapter/asia-south1/spotifyOAuthCallback` for development, and the production function URL once deployed. The Android emulator also needs `adb reverse tcp:5001 tcp:5001`.
- The Spotify email and Firebase account of each person to enable (5 at most), with each added to the Spotify allow-list by you.
- Separate approval for any functions deploy.

**Risks:**
- **Button is public, linking is not.** Extended Quota is open only to registered organizations with at least 250k monthly active users, so linking fails for everyone beyond the 5 allow-listed accounts. In a store release most users would hit that message, and an app reviewer could too, so this needs a decision before release (docs/07).
- **Reconnecting every 6 months.** Spotify's refresh tokens last 6 months from authorization, and refreshing doesn't extend them.
- **Premium can't be detected in advance.** Spotify removed `product` from the profile in February 2026, so playback failures are handled when they happen.
- **Unpublished quotas.** Development quotas are shared per developer account and their limits aren't published; the 15 s polling interval may need adjusting.
- **Monetization.** Spotify's policy bars selling access, e-commerce, ads or sponsorships in an app with streaming control. If Chapter ever charges or shows ads, playback (item 3) must be reviewed first.
- **Public callback endpoint.** `spotifyOAuthCallback` can't use App Check, so single-use `state` is its protection. It gets dedicated tests.

**Existing blockers:** the owner items above. Unverified until implementation: the exact callback URL format in production, and how Spotify's sign-in page behaves when opened from the app.

## Phase 8 plan (pre-phase record) — Quality & Release

**Started:** 2026-11-05 · **Sprint:** S7 `SPR-01414265` · **Epic:** `EPIC-07850843` · **Stories:** Export and deletion `US-04422663`, Release hardening `US-80940502`

**Git check before starting:** branch `main`, no commits, nothing staged; Phase 1–7 work untracked. Publishing NOT GRANTED.

**Objectives:** let readers take their data and leave for good; find what breaks under load, offline time and assistive settings; get everything into the repo that a store release needs, and list exactly what only you can do.

**Scope (in):**
1. **Export:** complete JSON and readable CSV files, built locally from Drift and handed to the share sheet. Works offline. No reauthentication, because the export carries no account email.
2. **Account deletion:**
   - `deleteAccount` callable: requires a sign-in within the last 5 minutes, deletes `users/{uid}` recursively, revokes tokens and deletes the Auth user. Safe to retry.
   - App: typed `DELETE`, reauthentication, sync stopped first, session and Do Not Disturb cleaned up, local database wiped. Needs a connection, and says so.
3. **Offline soak:** a randomized multi-device test with a flaky network, which must converge and lose nothing.
4. **Full rules audit:** every collection, allowed and denied, recorded in a table.
5. **Performance:** measure with 2,000 books (library queries, statistics, progress save, list scrolling); fix what misses. Cold start measured on the emulator as a rough figure only.
6. **Accessibility:** automated tap-target, label and contrast checks on the main screens in both themes; 200 % text with no overflow; fix what fails.
7. **Telemetry and security audit:** prove no content reaches analytics or crash reports; scan for secrets; dependency audit; check emulator-only code can't ship.
8. **Release readiness:** real app icon and splash in place of Flutter's, Android release signing from an uncommitted key file, R8, a prod build that compiles or a precise list of why not, privacy policy draft and in-app screen, licences, store listing drafts, Data safety answers, a release runbook.
9. **Carry-overs:** W25 (wrong year in search), W34 (calendar opens on December), W31 if measurement shows a problem.

**Scope (out):**
- Wishlist UI and edition override and calibration UI (W18): I recommend v1.1, since none blocks release.
- Instrumenting success metrics: Analytics has no events today, so nothing is sent even with consent. Adding events is a product decision.
- Background import (W36) and Spotify Tier B.

**Only you can do these, so they stay BLOCKED (B1, B2, new B3):**
- Real Firebase projects, Blaze billing, deployed functions and rules, Secret Manager values (B1).
- Play Console and Apple Developer accounts, release keystore, App Check registration, submission (B3).
- Legal review and hosting of the privacy policy, and the contact email in it.
- Real-device checks: cold start on a Pixel 6a class phone, TalkBack and VoiceOver by a person, iOS through CI (`SPIKE-29567026`), crash-free rate (needs real users).

**Acceptance criteria:**
- AC1: Format, analyze and all tests green (app and functions); rules suite green.
- AC2: Export works offline and contains every user collection, with a test that fails if a new collection is left out. CSV escapes correctly.
- AC3: Emulator test: no user documents and no Auth user remain after deletion; deleting twice is safe; another user's data untouched; stale sign-in, no sign-in rejected.
- AC4: After deletion on the device: signed out, local database file gone, no session or DND left behind.
- AC5: Soak converges with no lost events across hundreds of randomized steps and several seeds.
- AC6: Rules audit table complete, with a test for each allowed and denied case.
- AC7: Measured 2,000-book figures recorded. Local progress save < 50 ms in the test environment.
- AC8: Accessibility checks pass on the main screens in light and dark; no overflow at 200 % text.
- AC9: No content in telemetry, shown by inspection and a test; no secrets in the repo.
- AC10: Release build compiles with the config in the repo, or each missing input is named.
- AC11: Manual on the Android emulator: export while offline, delete an account end to end.

**Risks:**
- **A second device can bring data back.** Its token stays valid up to an hour, so it could write again after deletion. Revoking tokens doesn't stop an already issued one. Will be measured against the cost of a rule check on every write.
- **Emulator numbers aren't phone numbers.** NFR targets for cold start and crash-free rate can't be claimed from here, and I won't claim them.
- **The privacy policy is a draft by an AI, not legal advice.** It needs your review before publishing.
- Machine has 8 GB; long builds and emulators run one at a time.

**Blockers:** B1, B2, new B3 (store accounts and signing), `SPIKE-88083021`, `SPIKE-29567026`. They block release, not this phase's code.

## Phase 7 plan (pre-phase record) — Integrations

**Started:** 2026-11-05 · **Sprint:** S6 `SPR-71995979` · **Epic:** `EPIC-20596928` · **Stories:** Audible and Kindle `US-28320381`, CSV import `US-14073275`, Spotify `US-88150897`

**Git check before starting:** branch `main`, no commits, nothing staged; Phase 1–6 work untracked. Publishing NOT GRANTED.

**Objectives:** bring your reading history with you and connect to other services, only in ways those services actually allow, with each integration able to fail without touching anything else.

**Scope (in):**
1. **Framework:** an `Integration` interface (declared capabilities, status) and Profile → Connected services, one card each. A failure shows only on its own card.
2. **Goodreads and StoryGraph CSV import**, parsed on the device:
   - Preview before anything changes.
   - A persistent queue resolves each book through the catalog (ISBN, then a strict title-and-author match) and adds it. The server allows 30 ISBN lookups a minute and a first lookup can take about 7 s, so a large import runs in the background, survives restarts and shows progress.
   - Shelves, ratings, reviews, read dates and owned copies are mapped. Books already in the library are never overwritten; only an empty rating or review is filled.
   - Rows that can't be matched are listed, not dropped. Reimporting creates no duplicates.
   - Imported dated reads count in statistics on their own dates, like any other dated read (TD-38).
3. **Kindle `My Clippings.txt`:** parsed on the device into quotes and notes with page and location, matched to books in the library. Unmatched books are listed. Reimporting creates no duplicates and doesn't bring back deleted or overwrite edited notes.
4. **Audible (manual):** add an audiobook edition with its duration, h:mm:ss progress, sessions labelled as listening, an open-Audible link, and plain copy that automatic sync isn't possible.
5. **Spotify Tier A:** "Music for reading" links on the Read tab. They open Spotify's own search through `url_launcher`, with no account or API. If they fail, only that card is affected.

**Scope (out):**
- **Spotify Tier B** (Web API, OAuth, currently playing): not built. It needs a Spotify developer app, a Premium owner account and server-side secrets from you, and Development Mode allows only 5 users. Nothing for it ships in the app.
- **Curated Spotify playlists:** search links instead, because I won't invent playlist IDs. Real curated URLs can replace them when you choose some.
- **Unofficial Audible or Kindle APIs:** never.
- Kindle location entry in the progress sheet; automatic Kindle or Audible sync (impossible); exporting (Phase 8).

**Acceptance criteria:**
- AC1: Format, analyze and all tests green (app and functions).
- AC2: CSV and clippings parsers tested on quoting, BOM, CRLF, `="..."` ISBNs, bad dates, missing columns and malformed files, including randomized input that must never throw.
- AC3: A 1,000-row import completes through the queue with fakes, survives a restart mid-way, and pauses and resumes on rate limits and network failure.
- AC4: Reimporting (CSV and clippings) creates no duplicates, including on a second simulated device.
- AC5: Unmatched rows are reported, never silently dropped. Existing library data is never overwritten.
- AC6: Fault injection: each integration failing leaves other cards, Home and Library working.
- AC7: Rules tests for the new note `location` field; migration test v5 → v6.
- AC8: Manual on the Android emulator: import a CSV and a clippings file, add an audiobook edition and log time, open the Spotify and Audible links.
- AC9: No private API or scraping anywhere; copy never claims automatic sync.

**Dependencies:** Phase 3 catalog, Phase 4 library, Phase 6 notes and statistics; `url_launcher` and `file_picker` (new, resolved without conflicts).

**Risks:**
- **Real export formats:** no real Goodreads, StoryGraph or device `My Clippings.txt` file is available here, so fixtures are written from public descriptions of the formats. Parsers match by header name and report what they can't read. Please try your own files.
- **Metadata quality:** many rows may not match because Hardcover and Google Books are disabled (W9, W10) and Open Library data varies. Matching is strict on purpose: a missed book is listed, a wrong book would corrupt your history.
- **Time:** large imports take a while (at best about 34 minutes per 1,000 rows at the current limit).
- iOS can't be built here (`SPIKE-29567026`); `file_picker` and `url_launcher` are untested on iOS.

**Existing blockers:** B1, B2, `SPIKE-88083021`, `SPIKE-29567026`. None block Phase 7 on Android.

## Phase 6 plan (pre-phase record) — Goals & Insights

**Started:** 2026-11-05 · **Sprint:** S5 `SPR-77033075` · **Epic:** `EPIC-36313679` · **Stories:** goals `US-98201131`, insights `US-92210602`, notes and ratings `US-22523306`, carry-overs `US-06658059`

**Git check before starting:** branch `main`, no commits, nothing staged; Phase 1–5 work untracked. Publishing NOT GRANTED.

**Objectives:** show readers what they've read without pressure or misleading numbers, and let them keep their thoughts on a book.

**Scope (in):**
1. **StatsEngine (pure domain):** computed from read-throughs, sessions and progress events, never stored. Books finished, pages, hours, average session, pages per hour, books per month, monthly trend, yearly summary, top authors and genres, streaks (current and longest), weekday activity, per-day heatmap data.
   - Every statistic has a minimum-data threshold and returns "not enough data" below it; never NaN or Infinity.
   - Pages come from forward movement in the progress log (sessions write events, so nothing is counted twice). Audio positions don't count as pages. Unknown-length books contribute no pages.
   - Sessions bucket by their stored local date, so a later time-zone change doesn't move them.
2. **Goals:** metric (books, pages, minutes), period (year, month, custom). Create, edit, delete; ended goals stay as history. Progress is computed, never stored. Shown gently on Home and in a Goals screen, with no streak-loss or "behind" language.
3. **Insights screen:** yearly summary, calendar heatmap, monthly trend, weekday activity, top authors and genres, streaks shown neutrally. Charts drawn with design tokens (replacing `fl_chart` from docs/02 unless it proves necessary, to avoid another dependency conflict).
4. **Notes:** note, quote or observation, with optional page anchor. Add, edit, delete offline on the book page. Concurrent edits on two devices keep both texts: the older one becomes a conflict-copy note. Copy ids are deterministic so devices can't create duplicates.
5. **Ratings and reviews:** half-star rating 0.5–5 and an optional review, on the book page. Validated in the client and the rules.
6. **Carry-overs:** library filters by author, genre and series; sort by progress; pages remaining; delete a saved session (append-only tombstone, excluded from statistics); Read and Update progress on the Continue Reading card.
7. **Sync and rules:** `goals`, `notes` (per-field LWW with tombstones), `sessionTombstones` (create-only), rating and review on `library`; schema-checked rules with tests. Drift schema v5.

**Scope (out):** editing a saved session's numbers (delete and re-log instead); notes search or an all-notes screen; series organization beyond Phase 3 pages (`SPIKE-88083021`); calibration, edition override and wishlist UI (W18, remaining); server-side anything; exports (Phase 8).

**Acceptance criteria:**
- AC1: Format, analyze and all tests green (app and functions).
- AC2: StatsEngine tests cover empty, sparse and dense data, including randomized input: no NaN, Infinity or negative values, and nothing shown below its threshold.
- AC3: Day bucketing tested across midnight and time-zone offsets; DST-safe streaks.
- AC4: Goal progress matches the underlying sessions and events (tests), works offline, and edits keep history.
- AC5: Two devices editing one note offline: both texts survive, devices converge, no duplicate copies (tests).
- AC6: Rating validated in the client and rules; rules tests for all new collections (owner-only, schema-checked, tombstones create-only).
- AC7: A deleted session disappears from lists and statistics on both devices, regardless of sync order.
- AC8: Migration test v4 → v5.
- AC9: Manual end to end on the Android emulator: goal, sessions, Insights, note, rating, filters.

**Dependencies:** Phases 4–5 data (read-throughs, progress events, sessions).

**Risks:**
- Misleading statistics are the main product risk. Mitigated by thresholds, plain definitions and randomized tests.
- The note conflict logic is new sync behaviour; detection relies on each edit recording which version it was based on.
- Recomputing statistics on large histories can be slow; memoized per input, not profiled here.
- 8 GB machine: emulator instability (W20, W23).

**Existing blockers:** B1, B2, `SPIKE-88083021`, `SPIKE-29567026`. None block Phase 6 on Android.

## Phase 5 plan (pre-phase record) — Reading Experience

**Started:** 2026-11-04 · **Sprint:** S4 `SPR-95482499` · **Epic:** `EPIC-67485420` · **Stories:** timer `US-40867577`, summary and history `US-45232030`, focus mode `US-10916362`

**Git check before starting:** branch `main`, no commits, nothing staged; Phase 1–4 work untracked. Publishing NOT GRANTED.

**Objectives:** the core loop *Pick a book → Read → Record a session → Update progress*. A timer that can't lose time (killing the app, rebooting the phone or moving the clock doesn't corrupt it), a summary you can edit before saving, and an optional focus mode that always gives your Do Not Disturb setting back.

**Scope (in):**
1. **Session clock (domain, pure):** elapsed time = time running minus pauses, from timestamps only; a ticker only repaints. Clock moved backwards → elapsed is clamped and the session is flagged in the summary.
2. **Active session durability:** a singleton `active_session` Drift row written on every transition (start, pause, resume, end). On launch:
   - before the planned end → resume the timer screen;
   - past the planned end → the session ends *at* the planned end (`completion = recovered`) and the summary opens;
   - an ended-but-unsaved session (killed during the summary) → the summary reopens.
3. **Timer UI:** Read tab (pick a book you're reading, presets 15/20/30/45/60/90/120 min or custom, recent sessions); full-screen timer (remaining, elapsed, current progress, pause/resume/end); active session bar above the nav bar; "Read" on Continue Reading starts the timer with your last duration.
4. **End notification:** scheduled at the planned end with `flutter_local_notifications`, rescheduled on pause/resume, cancelled on end; plus an ongoing notification while a session runs. Android 13+ notification permission is asked when you start your first session.
5. **Summary:** time read, pages read, pages per hour, old → new progress, editable minutes and end position; Save writes the session, a progress event (`source: session`) and the status change in **one** local transaction / outbox batch; Discard leaves nothing behind.
6. **Sessions sync:** `users/{uid}/sessions/{id}`, append-only (create-if-absent, like progress events); Firestore rules with schema checks and rules tests; pulled into a local `sessions` table.
7. **History:** recent sessions on the Read tab and per book on the book page.
8. **Focus mode:**
   - Android: Kotlin `FocusModeChannel`. Explanation screen first, Notification Policy Access only after you tap, previous interruption filter stored and restored on end, cancel, crash recovery and permission denial. Off by default; a Profile switch.
   - iOS: in-app focus screen (screen kept awake, nav hidden) and a short guide to setting up a Reading Focus. No copy claims Chapter controls DND.

**Scope (out):** reading statistics, streaks and goals (Phase 6); editing or deleting saved sessions (Phase 6, with tombstones); a stopwatch mode with no planned duration; iOS Focus Filter (v2).

**Acceptance criteria:**
- AC1: Format, analyze and all tests green (app and functions).
- AC2: Session clock unit tests: exact elapsed over 2 h with pauses (fake clock, ±1 s), backwards clock clamped and flagged.
- AC3: Recovery: a new app instance over the same database resumes a running session with the correct elapsed time, ends an overdue one at its planned end as `recovered`, and reopens an unsaved summary (tests) — plus a manual kill-and-relaunch on the emulator.
- AC4: Summary save is atomic (session + progress event + status in one batch); edited values persist; Discard writes nothing.
- AC5: Rules tests: sessions owner-only, schema-checked, create-only.
- AC6: Focus mode: the previous DND state is restored on end, cancel, recovery and denied permission (Dart tests with a fake channel; manual Android emulator check of the Kotlin side). Never changed without consent.
- AC7: The end notification is scheduled at the planned end, moved on pause/resume and cancelled on end (tests with a fake notifier) and fires on the emulator.
- AC8: Manual end to end on the Android emulator: start a session, kill the app, relaunch → recovered; finish → summary → save → progress and history updated.

**Dependencies:** Phase 4 library/progress and the batch outbox; `flutter_local_notifications` + `timezone`, `wakelock_plus` (new packages).

**Risks:**
- Exact alarms: Google Play restricts `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM` for non-alarm apps. Plan: exact scheduling only when the system already allows it, otherwise inexact (the notification may be a little late; *the recorded time is still exact* because it comes from timestamps).
- Android 15 changed DND for apps: `setInterruptionFilter` now creates an implicit system rule. Plan: use `setInterruptionFilter` on all versions (the system shows it as a Chapter rule on 15+), instead of building our own `AutomaticZenRule` with a condition provider. Recorded as a deviation from docs/04 §5 if it holds.
- The Kotlin channel and notifications can't be unit-tested; they're covered by fakes in Dart plus manual emulator checks. iOS can't be built here (`SPIKE-29567026`).
- Emulator instability on this 8 GB machine (W20).

**Existing blockers:** B1 (real Firebase), B2 (Android licenses), `SPIKE-29567026` (iOS CI). None block Phase 5 on Android.

## Phase 4 plan (pre-phase record) — Library, Editions & Progress

**Started:** 2026-11-04 · **Sprint:** S3 `SPR-37736430` · **Epic:** `EPIC-56567522`

**Objectives:** a personal library you can add to from anywhere, honest progress tracking across editions and formats, and Continue Reading on Home. Everything works offline and syncs without losing a progress update.

**Scope (in):**
1. **Sync engine:**
   - User *collections* with cursor-based pull (`updatedAt > cursor`).
   - Per-field LWW documents for `library`, `readThroughs` and `userEditions`.
   - Append-only `progressEvents` (create-if-absent; never updated or deleted by clients).
   - Firestore rules with schema checks for all four collections, plus rules tests.
2. **Library:**
   - Statuses: Want to Read, Reading, Read, Did Not Finish; Wishlist and Favorite flags.
   - Add from book detail and from the scanner (default Want to Read, TD-10).
   - Duplicate detection: already in the library → show the status and offer "I own this edition".
   - Remove from the library.
3. **Library tab:** status tabs, grid/list toggle, sort (title, author, date added, progress, recently read), filters (author, genre, series), in-library search.
4. **Editions:**
   - Owned editions (`userEditions`) and switching the active (reading) edition.
   - Per-user overrides of page count and audio duration (never written to the catalog, D6).
5. **Read-throughs:** starting Reading opens one; Read or DNF closes it; "Read again" opens a new one, and earlier history is kept.
6. **Progress:**
   - Append-only `ProgressEvent` log; progress sheet by page, percent, slider, or audio time for audiobooks.
   - `ProgressMapper`: proportional, calibrated and unknown-length.
   - Approximate label whenever formats differ.
   - Offer "Mark as read" at 100 %; pages remaining.
   - Estimated completion date only with enough history (≥ 3 reading days in the last 30).
7. **Home:** Continue Reading carousel ordered by latest activity, with "Update progress".

**Scope (out):** reading timer and sessions (Phase 5); ratings, reviews and notes (Phase 6); calibration-point editing UI (the mapper supports it; UI later); the offline pending-ISBN-lookups queue (stays deferred — it needs a background resolver; tracked as a known limitation).

**Acceptance criteria:**
- AC1: Format, analyze and all tests are green (app and functions).
- AC2: Forced-conflict sync test: two devices edit the same book offline (status on one, progress on the other, same field on both), and they converge with zero lost progress events.
- AC3: Unified progress across formats is correct in unit tests (e.g. Kindle p.187/400 → 46.75 % → about 5 h 18 m of an 11 h 20 m audiobook), and is labelled approximate.
- AC4: Rules tests: owner-only, schema-checked, events immutable.
- AC5: Adding the same work twice (search or scan) never creates two library entries.
- AC6: Rereading keeps the previous read-through and its progress events.
- AC7: Continue Reading is ordered by latest activity (widget test).
- AC8: Library sort, filter and search work (unit and widget tests); a 2k-book list scrolls smoothly (build-time check only — no profiler on this machine; see risks).
- AC9: Manual end to end on the Android emulator: add a book, update progress, see it on Home and in Library.

**Dependencies:** Phase 2 sync engine; Phase 3 catalog (`CatalogWork`, editions).

**Risks:** the sync engine's collection pull is the most data-critical code so far (mitigated by tests with two simulated devices); the estimated-completion statistic must not mislead (threshold plus "approximately"); performance with 2k entries can't be profiled here.

**Existing blockers:** B1 (real Firebase), B2 (Android licenses), `SPIKE-88083021` (Hardcover; doesn't block Phase 4).

## Phase 3 plan (pre-phase record) — Discovery

**Started:** 2026-11-04 · **Sprint:** S2 `SPR-98903782` · **Epic:** `EPIC-18960125`

**Objectives:** find any book reliably, regardless of which metadata provider is up. Show normalized book, author and series details. Look up a book by scanning its ISBN barcode.

**Scope (in):**
1. Server (Cloud Functions, TypeScript): the `BookMetadataProvider` interface and the Hardcover (GraphQL), Open Library and Google Books providers with mappers; the orchestrator (fallback chain, per-provider timeout, circuit breaker, Hardcover budget); field-level merge with provenance; identity/dedupe on hard identifiers only (ISBN, provider id); catalog persistence (`catalog_works/editions/authors/series/isbn/providerIndex`) in transactions; 24 h search cache; per-user rate limit; callables `catalogSearch`, `catalogLookupIsbn`, `catalogGetWork`, `catalogGetAuthor`, `catalogGetSeries`, `catalogTrending`; input validation with zod; App Check enforced in production only.
2. App: `CatalogRepository` (domain) with a callable data source and a Drift cache (catalog tables, search cache, recent searches); Search tab (debounce, suggestions from recents, pagination, loading/empty/error/offline states, Open Library trending); Book detail; Author screen; Series screen (by position, primary vs. novellas); ISBN scanner (camera permission, ISBN-10/13 detection, checksum validation, lookup, confirmation sheet).
3. Shared: ISBN validation and normalization in both Dart and TypeScript, with tests.

**Scope (out, moved with reasons):**
- **"Add to library" and duplicate detection against *your library* move to Phase 4.** The library entity doesn't exist until then. Phase 3 does catalog-level dedupe (the same ISBN or provider id resolves to the same work), and the confirmation sheet shows the book with the add action disabled and labelled as coming next.
- Editions browser UI beyond listing editions on the detail screen (Phase 4, with the active-edition switch).

**Acceptance criteria:**
- AC1: Format, analyze and all tests are green (app and functions).
- AC2: Each provider's mapper is tested against recorded fixtures. Open Library and Google Books fixtures are recorded from the live public APIs. Hardcover fixtures are built from its documented schema, because there's no token yet (`SPIKE-88083021`).
- AC3: Fault-injection tests show search still works with Hardcover (or any single provider) down or timing out, and the circuit breaker opens after 5 failures.
- AC4: Merge tests: series comes from Hardcover and page count from the ISBN-matched edition; provenance is recorded; user-space data is never written; fuzzy title matches never auto-merge.
- AC5: ISBN-10/13 checksum and 10→13 conversion tests pass in Dart and TypeScript.
- AC6: Callables reject unauthenticated callers and invalid input, and enforce per-user rate limits (tests). Catalog rules still deny client writes.
- AC7: App widget tests cover search (debounce, pagination, empty/error/offline), the detail/author/series screens, and the scanner confirmation flow against fakes.
- AC8: Manual end to end on the Android emulator: search a real title through the Functions emulator (live Open Library) → open the detail screen.
- AC9: Scanning a physical book to its detail in under 10 s. **Expected to stay unverified** in this environment (the Android emulator camera can't read a real barcode); needs a device test.

**Dependencies:** Phase 2 foundation; Functions emulator; network access to Open Library and Google Books (public, read-only); new packages: `zod` (functions), `cloud_functions` and `mobile_scanner` (app).

**Risks:**
- Hardcover's schema changes or access is denied (beta API, no token yet). Mitigated: the provider is disabled when no secret is set, and the fallback chain covers it.
- Google Books keyless quota is low. A key can be added later as a secret.
- Provider data quality (series, page counts).
- `mobile_scanner` native build issues on Windows.

**Existing blockers:**
- `SPIKE-88083021`: no Hardcover token or permission, so Hardcover can't be verified live.
- B1: real Firebase projects (the dev flavor uses emulators).

## Phase 2 plan (pre-phase record) — Foundation

**Objectives:** a runnable, tested app skeleton that every later phase builds on: the project structure, design system, authentication, navigation shell, local database and sync engine core, security rules, functions scaffold, and CI.

**Scope (in):**
1. Monorepo: `app/` (Flutter), `functions/` (TypeScript), `firebase/` (rules, indexes), `firebase.json`, `.gitignore`, CI workflow.
2. Flutter app with `dev` and `prod` entry points and flavor config, strict lints, codegen (Freezed, json_serializable, Riverpod generator, Drift), l10n scaffold.
3. Core: `Result`/`Failure`, `Clock`, UUIDv7 IDs, hybrid logical clock (HLC), logger.
4. Design system: tokens (color, type, spacing, radius, elevation, motion), light and dark themes, core components (button, text field, book cover, book cards, progress bar/ring, nav bar, sheet, dialog, empty/error/loading states, rating stars, sync and approximate badges).
5. Auth: domain interface, Firebase implementation (Google via `google_sign_in` v7, Apple on iOS), auth state, sign-out, profile bootstrap.
6. Router: GoRouter with redirect guard (splash, sign-in, onboarding) and a 5-tab `StatefulShellRoute` (Home · Library · Read · Search · Profile) with proper empty-state screens.
7. Drift: per-uid database, profile/preferences tables, outbox, sync_state, migrations harness.
8. SyncEngine core: transactional outbox, push (batched), pull (cursor), per-field LWW `ConflictPolicy`, sync status. First synced entity: profile and preferences.
9. Firestore rules (users/profile + catalog read-only, user collections deny-by-default until their phase) with emulator-based rules tests.
10. Functions project skeleton (TypeScript, lint, test runner). There are no deployed functions yet.

**Scope (out):** catalog and providers (Phase 3), library, progress and sessions entities (Phases 4–5), account deletion and export (Phase 8), real store signing.

**Acceptance criteria:**
- AC1: `flutter analyze` is clean; `dart format` makes no changes; all unit and widget tests pass.
- AC2: Domain is unit-tested: HLC ordering, Result, conflict policy, outbox atomicity.
- AC3: Design-system components render in light and dark themes and at 2× text scale (widget tests).
- AC4: The router guard sends signed-out users to sign-in and keeps tab state (widget tests).
- AC5: A preference change made offline is queued in the outbox and pushed when online, and two simulated devices converge (tests with a fake remote).
- AC6: Firestore rules tests pass on the emulator (owner allowed, other users denied, catalog read-only).
- AC7: The functions project builds, lints and tests.
- AC8: The app builds for Android (dev flavor).
- AC9: Real Google/Apple sign-in on a device against real Firebase projects. **Expected to be BLOCKED** until you create the Firebase projects (see blockers).

**Dependencies:** approved docs 02, 03 and 05; Flutter 3.41.9 / Dart 3.11.5; Java 21 (emulators); Node (functions).

**Risks:** package-version churn (google_sign_in v7 API, Riverpod 3, Drift); Android licenses not accepted on this machine (may block AC8); no iOS build locally (`SPIKE-29567026`).

**Existing blockers:**
- **B1 (partly done 2026-11-06, see history):** production is `chapter-reads-prod`; Blaze, Auth and function deployment remain. Original note: Firebase projects `chapter-dev` and `chapter-prod` don't exist. Creating them needs you: billing (Blaze), OAuth consent screen, SHA-1 fingerprints, Apple developer setup. Until then, `dev` runs against the Firebase Emulator Suite with the offline project ID `demo-chapter`, and the real `firebase_options_*.dart` files are generated after setup.
- **B2:** Android SDK licenses are not accepted. Fix with `flutter doctor --android-licenses` (interactive, so you need to run it).

## E. Development history

### 2026-12-05 — Standalone admin website (COMPLETED WITH WARNINGS)

- **Built:** `admin-web/`, a standalone website with the tools from Profile → Admin: At a glance (`adminStats`, open reports highlighted); Add a book and Edit book (`adminUpsertWork`, same fields and checks as the app: an edit sends only changed fields and clears emptied ones; "Nothing changed" when nothing did; an ISBN adds an edition with its format); Find and edit (`catalogSearch`; a result only a provider knows is added to the catalog with `catalogGetWork` when opened; pasting a book id opens it); Merge duplicates (`adminMergeWorks`, both books previewed, refuses the same book twice or an already-merged record, confirmation dialog); Reported issues (`adminListReports` by Open/Fixed/Dismissed, Mark fixed / Dismiss with `adminResolveReport`, Merge… straight from a duplicate report). Google sign-in; accounts without the `admin` claim see only an "Admins only" card. Hash routes so links can be shared (`#/edit/<id>`, `#/merge?keep=&dup=`, `#/reports?status=`). Light and dark themes from the app's tokens; phone layout below 800 px.
- **Files created:** `admin-web/{package.json, package-lock.json, tsconfig.json, vite.config.ts, eslint.config.mjs, .prettierrc.json, .gitignore, .env.example, .env.emulators, index.html, README.md, public/favicon.svg}`; `admin-web/src/{main.ts, api.ts, bookForm.ts, dom.ts, firebase.ts, gate.ts, ids.ts, routes.ts, types.ts, styles.css, vite-env.d.ts}`; `admin-web/src/views/{context.ts, overview.ts, bookForm.ts, find.ts, merge.ts, reports.ts}`; tests `admin-web/src/{api, bookForm, dom, gate, routes}.test.ts`.
- **Files modified:** `firebase.json` (new `hosting` entry: `admin-web/dist`, build as predeploy, SPA rewrite, no-framing/nosniff/noindex headers, long cache for hashed assets); `docs/02` §3 and §7; this file (TD-65).
- **Dependencies added (admin-web only):** `firebase` 12; dev `vite` 7, `vitest` 4, `happy-dom` 20, `typescript` 5.9, `eslint` 9, `typescript-eslint` 8, `prettier` 3. Nothing added to the app or functions.
- **Tests:** in `admin-web/`: `npm run format:check` clean, `npm run lint` clean, `npm run typecheck` clean, `npm test` 49 passed (5 files), `npm run build` OK (148 kB JS, 46 kB gzipped). `npm ci` from the lockfile works (a fresh `npm install` hit an npm 10.9 resolver bug once; the lockfile avoids it). **In the browser against the emulators** (Auth, Firestore, Functions, with a scratch copy of the admin functions from `claude/book-app-features-roadmap-778c05`): a reader sees the lock card and the server answered `adminStats` with 403 "Admins only"; the admin saw live stats; added a book (bad pages refused first, field highlighted); edited it (title changed, series cleared); an unchanged save said "Nothing changed"; a second book with a taken ISBN got "Another book already has this ISBN"; two reader reports listed, with the reader's `<b>` shown as text; merged from the duplicate report (both previews, confirmation), and the kept book then had 2 editions and both ISBNs; the merged record shows "merged into another book" with a link; Mark fixed moved a report to Fixed; pasting an id into Find opened the book; light and dark, desktop and phone widths checked.
- **Warnings:** not tried against production: that needs a registered Web app, a reCAPTCHA Enterprise key in App Check, and the `admin` claim on your account (all owner items). Search was only seen in its "services aren't answering" state, because the emulator can't reach Hardcover. `catalogSearch` searches the providers, not Chapter's own catalog, so a book added by an admin and unknown to Hardcover is found only by its id (same as in the app). The site depends on admin callables whose code is still only on `claude/book-app-features-roadmap-778c05`; if their inputs change there, `admin-web/src/api.ts` must follow. Both branches change `firebase.json` (different keys). No Content-Security-Policy header yet (Firebase Auth and reCAPTCHA need several origins; worth adding once it runs live). CI doesn't run the admin-web checks yet. Hosting not deployed.
- **Next:** your review; then, once you've done the owner items, a Hosting deploy (`firebase deploy --only hosting --project chapter-reads-prod`, not authorized) and a live check.

### 2026-12-02 — Home reading features (COMPLETED WITH WARNINGS)

- **Built:** (1) Series progress on Home and In progress on View all are ordered by completion (books read plus the share read of the book being read, out of the books released so far), highest first; series caught up with every released book read sort below those still partway through. Unreleased books stay on the bar as an empty slot, and when the next book isn't out the card says "Comes out 2027: …". Only a book being read is drawn in the accent colour; the next book is shown by its bold number (it used to get an accent outline and looked like it was being read). (2) "Up next" is replaced by **Continue your series**: up to 3 next books, with cover and "Book N · Series". After the latest book read or being read, a later book you own comes first (changed at your request after the phone check); only when none is yours, the next book from the catalog, noted "Not in your library" with a "+" icon, opening its catalog page. Books whose release year is after the current year are never offered. Shown as stacked cards in the same style as Recommended for you (shared `HomeBookCard`), each noting "In your library" or "Not in your library". (3) **Recommended for you**: one of your own Want to Read books (released, by year) that best fits your taste in authors and genres (changed after the phone check, at your request; it first searched the catalog for books you don't have); skips books shown in Continue your series and books past #1 of a series; shows why; hidden when no Want to Read book matches. (4) **Cover colours**: the featured Continue Reading card (tinted) and the whole book page, including its app bar, take colours generated from the cover; normal theme while loading, on failure or with no cover. On the tinted card the muted fill (progress track, secondary button) is the card shaded with 20 % ink: the scheme's own fill measured 1.01–1.06 against the card, invisible (fixed after the phone check).
- **Files created:** `lib/features/catalog/presentation/cover_palette.dart`, `lib/features/home/domain/recommendation.dart`, `lib/features/home/presentation/recommendation_section.dart`, `continue_series_section.dart`, `home_book_card.dart`; tests `test/features/catalog/cover_palette_test.dart`, `test/features/home/recommendation_test.dart`, `test/features/home/home_sections_test.dart`, `test/features/series_progress/continue_series_test.dart`.
- **Files modified:** `chapter_colors.dart` (`fromScheme`), `chapter_theme.dart` (`fromColors`), `book_detail_screen.dart` (edition choice extracted so the page theme can use it), `home_screen.dart`, `series_progress.dart` (`completion`, `upcoming(year)`, cover, link and release year per book, `continueYourSeries`), `series_progress_section.dart` (sort, segment styles, unreleased slot, "Comes out" line), `app_en.arb` (8 strings; `homeUpNext` replaced); tests `contrast_test.dart` (24 cover-palette cases), `book_page_sections_test.dart` (2 new), `test_app.dart` (`coverLoader`, no network by default), `fake_catalog.dart` (`seriesById`). Docs `docs/01` (two feature rows), `docs/02` (home now has a domain layer), TD-57, TD-58. No files deleted; no dependencies added or removed.
- **Tests:** `dart format --set-exit-if-changed` clean, `flutter analyze` no issues, `flutter test` 704 passed, 24 skipped after all seven changes (65 new: 24 cover-palette contrast cases, now also checking ink on the muted fill, progress fill on track and track on card; 16 series, 9 recommendation, 11 Home, 3 cover theme, 2 book page).
- **Deviations:** colours switch in without a fade: `AnimatedTheme` can't interpolate the app's localized theme with a fresh one (caught by a test). The recommendation now draws only from the library, at your request after the phone check. An earlier version as a provider over the library tripped the known sign-out "markNeedsBuild during build" assertion (account tests); it's now computed in the widget like series progress.
- **Phone check (your Samsung, production, debug build installed in place):** cover colours on Home's featured card and on book pages (blue, emerald, warm orange-brown), series order by completion with ACOTAR now showing, Continue your series with ACOSF, The Two-Body Problem and The Goal. After the changes: the progress track on the tinted Shatter Me card is visible; Continue your series shows ACOSF and The Goal (owned) and The Two-Body Problem with the "+" badge (not owned); Recommended for you shows The Assassin's Blade, a Want to Read book, "Because you like Sarah J. Maas". After the card restyle and the release filter: Continue your series shows ACOSF, The Goal and The Gate of the Feral Gods as cards noted "In your library"; The Two-Body Problem is gone (its page says "Comes out 2 Feb 2027"). After the bar fixes: The Love Hypothesis leads Series progress (book 1 of 1 released read), book 2 an empty slot with "Comes out 2027: 2 · The Two-Body Problem"; ACOTAR book 5 is outlined green like book 6, not orange. After moving caught-up series down: Home's top 3 are ACOTAR, Off-Campus and Dungeon Crawler Carl; The Love Hypothesis is below them.
- **Warnings:** release filtering is by year only, because Hardcover series entries carry `release_year`: a book due later this year still shows; the summary line still counts all books ("1 of 2 read"); preferring an owned later book can skip a book you don't own (e.g. book 4 before book 3), as you asked; books with no authors or genres recorded can't be matched; Home's cover-colour test checks the wiring only, because real cover URLs need image-cache plugins that tests lack (the colours themselves are tested directly and on the book page). Ties in completion fall back to the most recently touched series.
- **Next:** try it on the emulator with your library; decide whether the recommendation should show more than one book.
- **Git:** all changes unstaged on local branch `claude/home-screen-reading-features-589203`. Git publishing authorization: NOT GRANTED.

### 2026-12-01 — Choose a cover, part 2: every cover (COMPLETED WITH WARNINGS)

- **Built (server):** callable `catalogGetCovers({workId})` → `{covers, partial}`: every Hardcover edition of the book with a cover (up to 200, most read first, new provider capability `editions`, query checked live: 26 covers for book 96575), then the saved editions' covers, once each, each with format, publisher, date, language, ISBN-13 and Chapter's edition id when known. Cached a day; if Hardcover can't be reached it returns the saved covers with `partial: true` and isn't cached. An ISBN lookup whose full edition list failed with an outage is saved as due for refresh instead of fresh for 30 days ("not found" still counts as an answer).
- **Built (app):** the cover sheet loads that list (spinner while loading), merged with the saved editions, your edition first, then its language, then the rest; a partial list says "Showing the covers already saved…". A book added by hand isn't fetched. Codex finding on #15 fixed: switching back to an edition whose cover you chose keeps that cover in Library and Home (`setActiveEdition` prefers the saved cover).
- **Files:** functions `providers/BookMetadataProvider.ts`, `providers/hardcover.ts`, `orchestrator.ts`, `service.ts`, `callables.ts`, `index.ts`, tests `service.test.ts`, `providers/providers.test.ts`. App new `catalog/domain/catalog_covers.dart`; changed `catalog_repository.dart`, `catalog_repository_impl.dart`, `cover_choices.dart`, `library_sheets.dart`, `lww_library_repository.dart`, `app_en.arb`; tests `cover_choice_flow_test.dart`, `cover_choices_test.dart`, `lww_library_repository_test.dart`, `helpers/fake_catalog.dart`.
- **Tests:** functions format, lint, typecheck, 173 unit tests (7 new); emulators 78 rules and 16 integration tests. App `dart format`, `flutter analyze`, `flutter test` 670 passed (4 new).
- **Warnings:** needs a functions deploy (your approval) before the phone gets the full list; until then the sheet shows saved covers with the "partial" note. Not tried on the phone.
- **Git:** unstaged on `cover-choice` (PR #15). Git publishing authorization: NOT GRANTED.

### 2026-12-01 — Choose a cover (COMPLETED WITH WARNINGS)

- **Ticket:** `US-38614224`.
- **Built:** a "Change cover" button under the cover on the book page of a book in your library. It opens "Choose a cover": every distinct cover among the book's editions, once each, labelled format · publisher · year · language, your edition's first, then the same language, then the rest by popularity; the current one is marked. Choosing one saves it on your active edition (`userEditions/{id}.coverUrl`, creating that record from the catalog edition if needed) and on the library entry (`coverUrl`), so the book page, Library and Home all show it. If the catalog has no covers, it says so. New `LibraryRepository.setCover`, `coverChoices` (`library/domain/cover_choices.dart`).
- **Files:** new `cover_choices.dart`, `test/features/library/cover_choices_test.dart`, `cover_choice_flow_test.dart`; changed `book_detail_screen.dart`, `library_sheets.dart`, `library_repository.dart`, `lww_library_repository.dart`, `app_en.arb` (+ generated), `lww_library_repository_test.dart`. No dependencies, rules or functions changed.
- **Tests:** `dart format` (no changes), `flutter analyze` (no issues), `flutter test` 666 passed (6 new: 2 for the cover list, 2 for the repository, 2 widget tests).
- **Warnings:** not tried on the phone; only covers of editions Chapter has stored (the 25 most-read per book, plus ones you scanned); switching to another edition later replaces the cover with that edition's.
- **Git:** unstaged on local branch `cover-choice`. Git publishing authorization: NOT GRANTED.

### 2026-12-01 — Add it yourself (COMPLETED WITH WARNINGS)

- **Built:** "Can't find a book? Add it yourself" at the top of Search (and in its empty state); "Add it yourself" next to Scan when a name search finds nothing; the scanner's and empty ISBN search's button now says "Add it yourself" too, with the ISBN filled in and fixed. The form: title (required), subtitle, authors (comma-separated), ISBN (optional, ISBN-10 or -13, checked and stored as ISBN-13), format, pages (print/ebook) or hours and minutes (audiobook), publisher, year first published (1450 to next few years), series name and number (decimals allowed), genres (comma-separated), cover link (https), reading status (finish date asked for Read, as before) and "I own this copy" (on by default). Saved as `manual-<isbn13>` / `isbn-<isbn13>` with an ISBN, or `manual-<uuid>` / `own-<uuid>` without; details go on the library entry and the edition. `showManualBookSheet` takes an optional ISBN.
- **Files:** `library_sheets.dart` (form, `ManualBook`, `splitNames`), `search_screen.dart`, `scan_screen.dart`, `app_en.arb` (+ generated); new `test/features/library/manual_add_flow_test.dart`. No dependencies, rules or functions changed.
- **Tests:** `dart format` (no changes), `flutter analyze` (no issues), `flutter test` 664 passed (4 new: every field saved, no-ISBN audiobook, bad ISBN and year refused, entry point after a failed name search).
- **Warnings:** not tried on the phone; a typed series isn't linked to the catalog's series, so it doesn't count in Series progress; a book added by hand stays separate from the same book in the catalog. This branch and #15 both change `library_sheets.dart`; whichever merges second needs `main` merged in.
- **Git:** unstaged on local branch `manual-add`. Git publishing authorization: NOT GRANTED.

### 2026-12-01 — Series progress loading (COMPLETED WITH WARNINGS)

- **Built:** `seriesCatalogProvider` returns the series and the ids that failed; failures (other than "not found") are retried after 3 s and 10 s; Home and View all show "Couldn't load N series." with Try again when any are still missing; View all shows Loading while series load.
- **Files:** `series_progress_section.dart`, `app_en.arb` (+ generated), `test/features/series_progress/series_progress_flow_test.dart` (3 new tests), `test/helpers/fake_catalog.dart` (`seriesFailures`).
- **Tests:** `dart format` (no changes), `flutter analyze` (no issues), `flutter test` 659 passed.
- **Warnings:** not tried on the phone; not confirmed that loading failures are what hid ACOTAR for you. If its books 1 to 4 have no series link (added by hand, or via an ISBN Hardcover files under a different book), it still won't show; that needs your data to check. Pre-phase record written late.
- **Git:** unstaged on local branch `series-progress-all`. Git publishing authorization: NOT GRANTED.

### 2026-12-01 — Hardcover reliability for scans and imports (COMPLETED WITH WARNINGS)

- **Built (server):** ISBN lookups throw `unavailable` instead of `not-found` when a provider failed and none answered (a saved copy is still served first); an ISBN typed into search comes back `degraded` in that case instead of empty. One Hardcover budget for every catalog function and instance: `SharedBudget` leases 3 tokens at a time from a Firestore bucket (`ops_rateLimits/global:hardcover`, 55 a minute), leased tokens expire after 10 s, and concurrent callers in one instance share a refill; if Firestore fails the budget refuses. A spent budget or a 429 (`rateLimited`) no longer counts toward the circuit breaker.
- **Built (app):** the scanner and typed ISBN show "Couldn't reach the book catalog. Try again in a moment." for network, outage and rate-limit failures (was "Something went wrong."). An empty search that came back degraded shows that message with Retry instead of "No books found", and an ISBN is no longer offered for adding by hand then. The importer keeps a row queued (retrying with backoff) when its title search came back degraded, instead of marking it unmatched.
- **Files:** functions `rateLimiter.ts`, `store.ts`, `firestoreStore.ts`, `orchestrator.ts`, `service.ts`, `providers/hardcover.ts`, `callables.ts`; tests `rateLimiter.test.ts` (new), `orchestrator.test.ts`, `service.test.ts`, `test/integration/firestoreStore.test.ts`. App `scan_screen.dart`, `search_screen.dart`, `import_runner.dart`, `app_en.arb`; tests `scan_flow_test.dart`, `discovery_flow_test.dart`, `import_test.dart`. Docs `docs/04-integrations.md` §1.2, `docs/03-data-architecture.md`, TD-56. No dependencies added or removed; no rules change (the collection is server-only).
- **Tests:** functions format, lint, typecheck, 166 unit tests (12 new) pass; on the emulators 78 rules and 16 integration tests (1 new) pass. App `dart format` (no changes), `flutter analyze` (no issues), `flutter test` 660 passed (4 new). Flutter 3.47.9 (current stable).
- **Deviations:** the search-screen and ISBN-in-search fixes weren't in the original scope; they're the same false "nothing found" on another path, and the ISBN case could lead the reader to add a known book by hand.
- **Warnings:** not deployed, so production still has the old behaviour; not tried against live Hardcover or on the phone; the shared document's contention under real load is untested (the lease keeps it to about one write per 3 Hardcover calls); "Type ISBN" in the add sheet still keeps an ISBN as the reader's own edition when the catalog can't be reached (intended, unchanged).
- **Next:** `SPIKE-67231590` (quota fallback) and `SPIKE-88083021` (Hardcover production permission and limits), as you asked. "Scan many" is a later phase.
- **Git:** all changes unstaged on local branch `hardcover-budget-fix`. Git publishing authorization: NOT GRANTED.

### 2026-11-29 — ISBN-first editions (COMPLETED WITH WARNINGS)

- **Built:** the add sheet asks which edition you have and shows each one's ISBN; Add stays disabled until you choose. Scan ISBN and Type ISBN check the copy in hand: a listed ISBN is selected, an unlisted one becomes your own edition (`isbn-<isbn13>`, format and pages typed in), and one that belongs to another book is refused. Print editions without an ISBN aren't offered; Kindle/Audible ones show "No ISBN". Scanning, or opening a book from an ISBN search, adds exactly that edition, owned; if the book is already in the library, that edition becomes the active one. An ISBN no catalog knows can be added by hand (title, author, pages, optional https cover link, format, shelf) from the scanner or an empty ISBN search, as `manual-<isbn13>`; its book page is built from the library. The book page shows the reader's active edition first (then the ISBN asked for, then the tapped edition), and the library summary takes its page count from the chosen edition.
- **Also fixed (your report):** catalog dates with impossible years (e.g. `0027` for 2027) are ignored on the book page and in the library; the loading skeleton now matches the page (cover, title, author, pages line, button, About).
- **Files:** new `library/domain/isbn_editions.dart`, `test/features/library/isbn_editions_test.dart`, `isbn_add_flow_test.dart`; changed `library_sheets.dart`, `library_providers.dart`, `book_detail_screen.dart`, `catalog_detail_providers.dart`, `scan_screen.dart`, `search_screen.dart`, `routes.dart`, `app_router.dart`, `book_card.dart`, `app_en.arb` (+ generated), `library_flow_test.dart`, `scan_flow_test.dart`, `published_date_test.dart`. No new dependencies; no rules or functions changes.
- **Tests:** full check script: functions format/lint/typecheck/tests, emulator rules and integration tests, `flutter analyze` (no issues), `dart format` (no changes), `flutter test` 630 passed, 24 skipped.
- **Production:** with your approval, deleted `library`, `readThroughs`, `userEditions`, `progressEvents`, `sessions`, `sessionTombstones`, `notes`, `goals`, `shelves`, `shelfBooks` for every account (1 account). Re-queried: all empty. Accounts and settings kept.
- **Warnings:** not yet tried on the phone; the phone keeps its local copy until app data is cleared; books added by hand have no description, series or author page, and the cover is a link rather than a photo; CSV/Goodreads imports still pick editions as before.
- **Phone:** clearing the app data on the Samsung created a new App Check debug token; registered in production with your approval ("Samsung S911B (after data clear)"). The old "Samsung S23" token is unused.
- **Git:** committed on `claude/isbn-first` and opened as a PR on your request ("Create PR"). Merge NOT GRANTED.

### 2026-11-09 — Editions on the book page (COMPLETED WITH WARNINGS)

- **Reported by you:** a scanned or searched ISBN showed the right cover, then the book page showed a different edition and ISBN. The page listed every catalog edition. You want English shown by preference.
- **Done:** the book route carries the edition (`?edition=`), and ISBN search returns `matchedEditionId` with that edition's cover. The page uses the requested edition, then your library's edition, then an English default, and Add to library starts from it. The list is now "Your editions": owned copies only, while the book is in your library. `CatalogWork.defaultEdition` and the server's new `preferredEditionId` both prefer English.
- **Files:** `functions/src/catalog/{merge,service,types}.ts`, `functions/src/catalog/preferredEdition.test.ts`, `app/lib/app/router/{routes,app_router}.dart`, `app/lib/features/catalog/domain/catalog_models.dart`, `app/lib/features/catalog/presentation/book_detail_screen.dart`, `app/lib/features/library/presentation/library_sheets.dart`, `app/lib/features/scanner/presentation/scan_screen.dart`, `app/lib/features/search/presentation/search_screen.dart`, `app/lib/l10n/app_en.arb`, `app/test/features/catalog/{default_edition,book_page_sections}_test.dart`, `app/test/features/library/library_flow_test.dart`, `functions/src/catalog/providers/hardcover.ts`.
- **Also added at your request:** "In this series" and "About the author" on the book page; the book-level subtitle is no longer shown because providers can store it in any language (it read "Flammen und Finsternis" on an English book); edition language now comes from Hardcover (`language { code3 }`), so the English preference works on Hardcover data.
- **One edition everywhere (your request, 2026-11-09):** the series row scrolls sideways. A scanned, searched or owned edition is the one shown; otherwise the book page keeps the cover that was tapped and describes the matching edition. Adding a book or changing its edition saves that edition's cover to the library. Library entries added earlier keep their old cover until the edition is changed or the book re-added.
- **Author page:** Hardcover lists translations as separate books, so the author query now keeps books whose main edition is English, most popular first (`functions/src/catalog/providers/hardcover.ts`). Authors with no English main edition show no books; box sets still appear.
- **Later requests:** author pages hide box sets and bundles, matched by title because Hardcover's `compilation` flag marks single books such as The Assassin's Blade. The Library sort has "Series order": each series together in reading order, books outside a series last.
- **Editions and dates (your request):** a book can have any number of owned editions (paperback, hardcover, Kindle, Audible) through Add edition under "Your editions", and each can be removed. Change edition lists hand-added editions too. Every read shows a Started date you can set or correct, including while reading; choosing a finish before the start moves the start back to match, and a start date can't follow the finish. Your editions scrolls sideways. Start and finish dates sit side by side, and rating and review are at the bottom of the book page. The title appears in the app bar once it scrolls away, the heart and menu are app bar actions, and Remove from library sits after reading progress. Home and Insights bars show pages read rather than minutes, so manual progress moves them; total reading time remains in Insights. Home keeps the full card for the latest book only; other books in progress are a sideways row. Change edition is a sideways row too, English editions only when any exist, with the current one first. The Add to library sheet uses the same row. Up next on Home and What are you reading? on the Reading tab are sideways rows. The This week card opens Insights, and the Continue reading card shows pages. These rows grow with text size, and sheets scroll when they get too tall. Books not yet started have no dates. Add edition lists the catalog's editions of the chosen format (English only when any exist), and picking one fills in its pages or length and saves its publisher, ISBN and cover; The editions appear in a sideways row of covers. "Not listed here" is for entering one by hand. ISBN lookups now fetch all of a book's editions instead of saving one, books already saved with one edition refresh themselves, and editions Hardcover leaves unlabelled appear under Paperback and Hardcover.
- **Verified live on the iOS simulator, through Hardcover:** ISBN 9781526641168 opens with its own cover, ISBN and publisher, and the English series name.
- **Known limits:** series names and descriptions come from the provider and aren't translated. Production's saved catalog can still hold Open Library data until it is cleared or refreshed. Search results aren't filtered by language. Barcode scan was checked by code reading and tests, not by scanning on the simulator (no camera). The server part needs a functions deploy (NOT GRANTED).

### 2026-11-09 — Spotify account linking (COMPLETED WITH WARNINGS)

- **Built:** Link Spotify in Profile, Account section (moved to Connected services on 2026-11-10), for every signed-in user once the secrets are set (Link, Reconnect, Unlink). Server-side login with single-use `state`, tokens only under `private_integrations/{uid}/services/`. Now playing on the timer, with cover art, title, artist, attribution and link back. Playlist picker, play, pause and resume.
- **Files created:** `functions/src/spotify/{api,service,store,callables,service.test}.ts`, `functions/test/integration/spotifyStore.test.ts`, `app/lib/features/integrations/domain/spotify.dart`, `app/lib/features/integrations/data/spotify_remote.dart`, `app/lib/features/integrations/presentation/spotify_widgets.dart`, `app/test/features/integrations/spotify_test.dart`.
- **Files modified:** `functions/src/index.ts`, `functions/src/catalog/http.ts` (PUT), `functions/src/catalog/callables.ts` (fallback switches), `functions/package.json` (integration tests run serially), `functions/test/rules/firestore.rules.test.ts`, `functions/test/integration/deleteAccount.test.ts`, `app/lib/app/providers.dart`, `app/lib/app/app.dart` (keyboard), `app/lib/l10n/app_en.arb`, `app/lib/features/integrations/presentation/{integrations_providers,integrations_screen}.dart`, `app/lib/features/profile/presentation/profile_screen.dart`, `app/lib/features/reading/presentation/session_screen.dart`, `app/assets/legal/privacy_policy.md`, docs/04, docs/05, docs/07, `docs/store/data-safety.md`. No dependencies added.
- **Also changed at your request:** Open Library and Google Books are off through `FALLBACK_PROVIDERS` in `functions/src/catalog/callables.ts`. Takes effect in production only after a functions deploy, which is NOT GRANTED. Tapping empty space now closes the keyboard.
- **Verification:** see the final report for the last run. Live on the iOS simulator: keyboard dismissal; emulator search with providers off (no provider, known ISBNs still answer from the saved catalog); `spotifyStatus` reports unavailable without secrets.
- **Not verified:** any real Spotify login, now playing or playback, because no Client ID or secret exists yet (AC9). The Link Spotify row itself hasn't been seen on a device, since it stays hidden without secrets. The production callback URL is unconfirmed.
- **Deviations:** scope `user-read-playback-state` dropped as unused. No Chapter-side allow-list, your decision.
- **Known limitations:** W59: Spotify requires its logo (Spotify Marks) for attribution; the card uses the text "On Spotify" until the official asset is added. W60: functions won't deploy until `SPOTIFY_CLIENT_ID` and `SPOTIFY_CLIENT_SECRET` exist (docs/07). W61: with both fallbacks off, local development needs `HARDCOVER_TOKEN` in `functions/.secret.local` (set 2026-11-09, local catalog cleared so books refetch from Hardcover). Hardcover has no trending source. W62 fixed the same day: see the Editions entry.
- **Next:** your Spotify credentials and live testing.

### 2026-11-09 — Series page content (COMPLETED WITH WARNINGS, in review)

- **Objective:** `BUG-25548037`. Series pages list translations, box sets and companion books.
- **Scope:** the Hardcover series query and how saved series refresh. Functions code and tests only.
- **Acceptance criteria:** one entry per position, excluding duplicates, partial books and collections; companions at position 0 come after the main books; saved series pick up the new list; *Dune* starts with *Dune*, *Dune Messiah*, *Children of Dune*.
- **Risks:** the query can only be proven against live Hardcover after a deploy, and a deploy needs approval.
- **Done:** Hardcover series query returns one book per position, the most-read first, excluding duplicates, partial books and collections, per Hardcover's docs. Position 0 companions come last and are not counted. Unnumbered books are fetched separately, most-read first, and capped at 20, so any beyond that are not shown. Saved series refresh once through `entriesVersion` when the query succeeds.
- **Checks:** functions lint, build, typecheck and Prettier pass; 85 of 85 unit tests.
- **Not verified:** the query against live Hardcover, which needs a deploy. If it fails, `getSeries` keeps serving a saved non-empty list, so the old entries can stay visible after the deploy. Position-0 prequels in other series also move to the end.
- **Files:** `functions/src/catalog/providers/hardcover.ts`, `service.ts`, `types.ts`, `providers.test.ts`, `service.test.ts`.
- **Git publishing authorization:** commit, push and PR approved by the owner ("Approved, open a PR"). Merge and functions deploy NOT GRANTED.

### 2026-11-09 — Bug-fix round: merged and deployed

- **Merged** by the owner as `4902a65` (PR #7). CI passed on `main`. Review fixes on the PR: a failed series retry waits a day (Codex), and it can no longer overwrite a concurrent refresh (CodeRabbit). Functions unit tests: 83 of 83.
- **Deployed** all 8 functions to `chapter-reads-prod` at the owner's instruction.
- **Checked on the emulator against production:** a Title search for "dune" lists *Dune* first; an uncached All search for "foundation" lists exact titles first; a book opened fresh from Hardcover reached its Series page, the first time that page has run on a device.
- **Still open:** the cached All search for "dune" keeps its old order for up to a day. *Chapterhouse Dune* still has no series link, cause unconfirmed. The Series page lists translations, box sets and wrong-author entries. Both are logged in Chronicle.
- **Git publishing authorization:** covered PR #7 and this deploy only.

### 2026-11-09 — Bug-fix round (COMPLETED WITH WARNINGS)

- **Objectives:** four open issues the owner asked to fix: repeated notification prompt (`BUG-83003235`), "dune" ranking (`BUG-02975591`), missing series link (`BUG-42344944`), no pixel golden tests (`BUG-30759161`).
- **Scope:** app and functions code and tests only. No new dependencies, no schema change.
- **Acceptance criteria:** the permission is requested at most once per signed-in account on Android; exact title matches rank first, without reordering unrelated results; a book with a name-only series regains its link on its next refresh when Hardcover knows its ISBN; golden tests cover the design system in light, dark and 200 % text.
- **Risks:** goldens are generated on Windows and CI runs on Linux, so font rendering may differ. Search and series changes need a functions deploy, which is not authorized, so they can only be tested locally.
- **Done:** Android asks for notification permission at most once per signed-in account, and a system-settings change is honoured (`notification_permission.dart`, `AppDatabase.hasFlag`/`setFlag`). Search puts exact title matches first, then titles starting with the query, ignoring case, accents, punctuation and a leading article; other results and author or series searches keep their order. A work with a name-only series and no Hardcover id now refreshes at most daily and enriches through ISBN, so it can gain its series id. 24 pixel golden images, generated on Linux, cover buttons and fields, book cards, progress and badges, states, surfaces and the nav bar, in light and dark at 100 % and 200 % text.
- **Checks:** `flutter analyze` clean; 510 of 510 app tests (481 before, 5 permission, 24 golden); after the final test-only lint fix, analyzer and golden tests re-run and pass. Functions: lint and build pass, 81 of 81 unit tests, Prettier clean. Golden images inspected by eye.
- **Device check (notification prompt):** on the Android emulator with a production debug build, the prompt appeared on the first session and was declined. There was no prompt on a second session or on a third after a full app restart, while Android still allowed one. After granting through the system, a session showed its ongoing notification with no prompt. All test sessions were discarded, so nothing reached production.
- **Not verified:** the permission change on a physical phone; the search and series changes on production (they need a functions deploy, not authorized); whether Hardcover knows an ISBN for *Chapterhouse Dune*; golden images generated on Windows failed on Linux CI, so the reference images are now generated on Linux and compared exactly, with real fonts. The golden tests run only on Linux and are skipped on Windows. Cached searches keep their old order for up to a day after a deploy.
- **Files:** modified `app/lib/app/providers.dart`, `app/lib/core/database/app_database.dart`, `app/lib/features/reading/data/local_session_notifications.dart`, `functions/src/catalog/service.ts`, `functions/src/catalog/service.test.ts`. New `app/lib/features/reading/application/notification_permission.dart`, `app/test/features/reading/notification_permission_test.dart`, `app/test/goldens/design_system_golden_test.dart`, 24 images in `app/test/goldens/images/`. No dependencies or schema changes.
- **Git publishing authorization:** commit, push and PR approved by the owner ("Approved, open a PR"). Merge and functions deploy NOT GRANTED.

### 2026-11-09 — Stitch design integration: merged (PR #5)

- **Commit:** `df4f0aa` on local branch `stitch-design-integration`, from `main` at `33eedec`. 112 files changed as Git counts them (114 paths with 2 renames), 2,343 insertions, 904 deletions. Owner's instruction: "Commit the changes".
- **Pushed and opened as [PR #5](https://github.com/MatrimPathak/chapter/pull/5)** at the owner's instruction ("Push and open a PR").
- **Merged** by the owner on 2026-11-09 at 08:44 UTC as `aca4b9f` on `main`. The merged tree is identical to the reviewed branch at `0bab1c4`. The CI run on `main` had not finished when this was written.
- **CI on `df4f0aa`:** all four required jobs passed. Codex reported no findings. CodeRabbit requested changes with two findings in `tool/apply_icon.ps1`, both confirmed.
- **Review fix `0bab1c4` (Auto-fix):** icons are now written as 24-bit RGB, because App Store Connect rejects icons with an alpha channel (all 15 iOS icons were RGBA), and the script now stops on errors. 21 regenerated PNGs compared pixel by pixel: identical. All four required CI jobs passed on this commit. Both CodeRabbit threads were answered and resolved; its change request still showed at merge.
- **Git publishing authorization:** covered this work only. Merged by the owner. Nothing further is authorized.

### 2026-11-09 — Stitch design integration: Phase F refinement (COMPLETED WITH WARNINGS)

- **Done:** Barcode Scanner in a rounded frame with help below; onboarding, Connected services, About and Delete account on cards; global card theme; overflow tests for every listed screen on a small phone (320x568) and tablet (800x1280), in light and dark.
- **Checks:** `flutter analyze` clean; 481 of 481 app tests. On the emulator with real data, in light and dark: goal, progress, saved session, quote; Home, Insights with calendar, Goals, Notes and Scanner render correctly.
- **Chronicle:** brought up to date on 2026-11-09 at your instruction. It had fallen behind: Stitch work was recorded only here. New epics `EPIC-77959018` and `EPIC-36571515`, 24 new bug tickets, docs 16 to 26, register and status updated. Stories, sprints and release links were missed at first and added the same day: 16 stories, Sprint 8 (completed), Sprint 9 (completed after the merge), all linked to release v1.0.0. As read from Chronicle after the merge: 168 tickets, 27 open, of which 18 are bugs. No release is marked released because nothing has shipped.
- **Release bundle:** `app-prod-release.aab`, 79.8 MB, signed with the upload key, built on the third attempt after the Gradle crash (W52). Never run.
- **Not verified:** a release build on a device, Play Integrity, a real phone, TalkBack by a person, the Series page on a device, iOS. CI has not run this work. Tablet checked for overflow only.
- **Left on production:** the test account holds *Chapterhouse Dune*, a 12-book goal, one session and one test quote.

### 2026-11-09 — Stitch design integration: Phase E secondary screens (COMPLETED WITH WARNINGS)

- **Done:** Goals with ring and cards; Insights with a two-column stat grid and sections on cards, including the calendar; Author with a centred portrait and works on cards; Series on cards; new Notes screen (`/notes`, `NotesScreen`) listing every note with search and type filters, opened from Profile and Home; Profile with a centred header, totals and grouped settings; Splash and Sign-in with the Stitch logo (`assets/images/chapter_logo.png`, `ChapterLogo`).
- **Checks:** `flutter analyze` clean. Full test run 424 passed, 1 failed (the theme test looking up a heading that had scrolled away); fixed and that file passes, full suite not re-run after that test-only fix. New test covers the Notes screen. Seen on the emulator: Android launch screen with the new icon (the in-app Splash and Sign-in were not caught), Profile, empty Notes, empty Goals, empty Insights, Author, in light or dark. Phase D's dark timer and summary now also seen. Session recovery worked on the device: an abandoned session came back as a summary.
- **Not seen with real data on a device:** Goals with a goal, Insights with reading history and the calendar, Notes with notes (covered by tests), and the Series page (this book had no Hardcover series link, so its series name opens a search).
- **Not restyled beyond the theme:** Barcode Scanner, onboarding consent, Connected services, imports, About, Delete account. They pick up the new colours and type only.
- **Differences from Stitch, on purpose:** no archetype, peak hour, format breakdown, tags, Obsidian, cloud backup, follow author, or series progress. Author's works are listed without per-book add buttons.
- **Emulator:** had to be cold-booted after going offline twice with a stale snapshot.

### 2026-11-09 — Stitch design integration: Phase D reading experience (COMPLETED WITH WARNINGS)

- **Done:** focus timer with the book on a card, a thin terracotta ring, sans-serif digits, Pause as the main action; session summary with the book card, stat pills and the position form on a card; Reading tab sections on cards; reading history on cards; update-progress sheet with new -10, -1, +1, +10 page buttons. Session, recovery and Do Not Disturb logic unchanged.
- **Checks:** `flutter analyze` clean; 421 of 421 app tests, plus 3 new page-button tests (added after that run). Built with the upload key; timer, end, summary and discard exercised on the emulator in light. Dark: only the Reading tab was seen.
- **Differences from Stitch, on purpose:** no soundscapes, dimming, page-turn sounds or photo capture. The session summary keeps the editable minutes field, which Stitch doesn't show. Summary has no large "Session completed" hero; Stitch's stat tiles are pills, which fit real values and large text.
- **Not tested:** the timer and summary in dark mode (Android's notification prompt blocked the run, then the emulator went offline with little memory free; moved to Phase F); saving a session on production in this phase; the Do Not Disturb flow on the new layout on a device.
- **Left on the emulator:** one unsaved test session, and the app set to Dark. Local to the emulator; the session can be discarded next time it's opened.
- **Noticed:** Android asks for notification permission at each session start after being declined, until it stops asking on its own. Existing behaviour.

### 2026-11-08 — Stitch design integration: Phase C primary screens (COMPLETED WITH WARNINGS)

- **Home:** larger current-book card with Read and Update, other books in progress, goal rings, this week's reading bars with streak, up next, latest note, sync status, and an empty state with Search, Scan and Import. Real data only; empty sections are hidden. New `allNotesProvider`, on a new `watchAllNotes`.
- **Library:** shelves as pills with counts, list view on cards as the default (grid still one tap away), Add book button, empty state with Search, Scan and Import. Filters, sort and favourites unchanged.
- **Search:** results on cards, "Have a book in hand?" scan card, section headings. Controller and providers unchanged.
- **Book Details:** centred large cover and title, actions before progress, progress, About and details on cards. Library logic unchanged.
- **Checks:** `flutter analyze` clean; 421 of 421 app tests. Five tests assumed the old layout (buttons above the fold, grid default) and now scroll first or look for the list. Built with the upload key; compared with Stitch on the emulator in light and dark with a real book. Not pixel-perfect.
- **Differences from Stitch, on purpose:** other in-progress books stack vertically instead of a side-scrolling row, so they keep their Read and Update actions and large text still fits. No quote banner, no per-item delete on recent searches (no backend). Trending stays a cover row; per-book "add" buttons in search results are left to the book page.
- **Observed:** a production search for "dune" now ranks *Chapterhouse: Dune* first; that's the order the catalog returned, and I haven't looked into why. Left on production: *Chapterhouse Dune* on the test account's Reading shelf.

### 2026-11-08 — Stitch design integration: Phase B navigation (COMPLETED)

- **Done:** tabs are Home, Library, Search, Reading, Profile, with only the current tab highlighted; the always-on Read disc is gone. Filter chips and selectors use forest green; explicit page transitions. Launch screen matches the paper colour in light and dark.
- **App icon from Stitch, as real adaptive layers:** `tool/apply_icon.ps1` splits `tool/icon_source.png` into a transparent foreground (book and ribbon, inside the 66dp safe circle), a separate background (the green gradient) and a monochrome layer for Android 13 themed icons. iOS, legacy Android and store graphics come from the same file. Replaces `tool/generate_icons.py`.
- **Checks:** `flutter analyze` clean; 421 of 421 app tests. Built with the upload key; tab order, labels and selection seen on the emulator. A Gradle JVM crash ("GC Thread", access violation) stopped one build; the same build then passed, W52 again.
- **Not yet:** the icon's look on a launcher with themed icons on. A hairline of the ribbon's edge remains in the monochrome layer.

### 2026-11-07 — Stitch design integration (IN PROGRESS: Phase A foundation done)

- **Second Stitch run:** 65 screens listed, 44 new. **Of 13 screens named "(Dark)", only "Add to Library Sheet (Dark)" renders dark;** the others use the light palette, and their HTML has no dark tokens. Some are mislabelled ("Barcode Scanner (Dark)" shows an author page). The new screens also include excluded features: soundscapes, photo text capture, voice, tags, haptics. No screens came back by name for: Reading tab, reading history, notes and insights empty states, new Profile, sync states, connected services, imports, export, delete account, sign out, About, privacy policy, component sheet. Dark mode therefore follows the tokens and the one real dark sheet.
- **Phase A done:** Newsreader and Plus Jakarta Sans bundled (static files from Google Fonts, SIL OFL), Literata and Inter removed; colours, type scale, radii and shadows from Stitch, light and dark; theme remapped; new shared `ChapterCard`, `ChapterSectionHeader`, `ChapterStatTile`, `ChapterQuote`, `ChapterPill`; contrast test extended to the new colours.
- **Phase A checks:** `flutter analyze` clean. Full test run 419 passed, 2 failed, both my new test's own finder, fixed: design-system tests then 47 of 47. Full suite not re-run after that test-only fix. Built with the upload key and seen on the emulator in light and dark: fonts load, tokens apply, no crash.
- **Phase A leftovers:** app icon not replaced yet. Filter chips and the appearance selector still use terracotta where Stitch uses forest green. The Read tab still has its always-on disc (Phase B). Screens keep their old layouts until phases C to E.

### 2026-11-07 — Stitch design integration: inspection

- **Objective:** apply the Stitch project "Chapter Reading Companion UX/UI" (`11303033065343118952`, your choice) to the existing app. Integration, not a rewrite: repositories, providers, sync, Firebase and tests stay.
- **Retrieved:** all 21 listed screens (20 designs and the app icon) with screenshots and HTML, the theme and its design brief. 17 hidden instances are icon concepts. The older "Book Tracker Flutter App" project is not used.
- **Phases:** A foundation, B navigation, C primary screens, D reading, E secondary screens, F refinement. Each gets its own checks.
- **Acceptance:** every implemented screen compared with its Stitch reference on a rendered device; real data only; `flutter analyze` clean; all tests pass; Android build works; light and dark checked.
- **Findings:** the design brief's palette (`#F7F4EE`, `#405B4B`) differs from what the screens render (`#FCF9F8`, `#294335`). The "Quiet Reading Room (Dark Theme)" screen renders light, so **no dark design exists**. The header logo is a broken image in the exports. Many designed features have no backend.
- **Risks:** about 6,800 lines of screen code and 43 test files depend on it; widget tests find text, so copy changes break them. New fonts must be bundled. Colour changes must pass the contrast test.
- **Dependencies:** your decisions on features with no backend, wording and dark theme.

### 2026-11-07 — Next steps after Firebase production

- **Published and deployed:** PR #4, head `c19682e`, merged by you as `33eedec`; all four CI checks and CodeRabbit passed on the head commit. All 8 functions deployed from `main`. Open Dependabot alerts: 0. Review also caught a breaker gap, fixed before merge: a malformed search counted as healthy.
- **W9 verified through the app after the deploy:** series searches for "wheel of time" and "hunger games" return the right books in order, which only Hardcover can answer. Title, author and ISBN searches return results too, though the app can't show which provider answered those. "stormlight archive" and "harry potter" still showed no results by series: empty responses cached before the fix, which expire within a day (`SEARCH_TTL`).
- **Sweep:** logs show `sweepDeletedAccounts` starting on schedule; what it did wasn't checked.
- **Sign-in on a fresh emulator boot failed once,** from Google's service timing out; the retry worked. Not seen on a phone.
- **Left on production:** a new, empty Chapter account for your Google account, from this test.

- **Account deletion tested on production (W50):** at your request, your account on `chapter-reads-prod` through the app: the server asked for a recent sign-in, you were re-picked in Google's dialog, the app returned to sign-in, its local database file was gone, and the Auth export no longer listed an account. Both calls logged `auth` and `app` VALID. One run. Firestore documents not yet seen from outside the app; the sweep hasn't been observed.
- **Dependabot alerts:** all 8 were development-only; deployed functions use `@grpc/grpc-js` 1.14.7, and `npm audit --omit=dev` was already clean. Fixed: `vitest` 3 to 4.1.12, which drops `tinypool`; overrides for `@grpc/grpc-js` under `@firebase/firestore`, which pins `~1.9`, and `minimatch` under `@typescript-eslint/typescript-estree`, which asks for `^10`. Both overrides go past what those packages declare; tests pass, but revisit when upstream moves. `npm audit` reports 0. Lint, typecheck, build, 67 unit, 67 rules and 9 integration tests pass. No redeploy needed. Local only, not published.
- **Hardcover bug found live (W9):** every search narrowed to title, author, ISBN or series got `results: null` with status 200, because we sent fewer fields without our own `typos`. Our code read that as "0 results": series search always came back empty, and the other three silently fell through to Open Library. Fixed in `hardcover.ts`: one `typos` value per field, and a response with no hits list now counts as failed. 5 new tests; 72 unit tests pass. Confirmed with direct calls using your token: all four narrowed searches return results when `typos` is sent.
- **Google Books (W10):** your key works: a direct ISBN lookup returned status 200 and 1 result. Not observed through the app.
- **Release bundle:** `app-prod-release.aab`, version `0.1.0+1`, signed with the upload key, 79.6 MB, on the second try: the first died with "daemon disappeared" while other work was running. Built but never run. `release_check.py` still fails on the privacy policy (3 markers) and the 0.x version. Local build output only.

### 2026-11-06 — Firebase production, B1 (COMPLETED WITH WARNINGS)

- **Objective:** a production Firebase project the release build can sign in to and sync with.
- **Decisions by you:** a new project, leaving the existing `chapter-booktracker` untouched (it uses package `com.matrimpathak.chapter`, one user account, database in nam5). Database and functions in Mumbai, `asia-south1`.
- **Scope:** create the project and apps; create the database; set the functions and client region; generate production config; deploy rules, indexes and functions; add secrets if provided.
- **Acceptance:** a release build signs in with a real Google account, adds a book and shows "All changes saved".
- **Depends on you:** Blaze billing, enabling Google sign-in, App Check registration, the Hardcover token and Google Books key.
- **Done:** project `chapter-reads-prod` (`chapter-prod` was taken globally), Android and iOS apps as `com.chapterreads.chapter`, Firestore in `asia-south1` with delete protection, security rules live, production config in `firebase_options_prod.dart`, functions and client set to `asia-south1` with a test that they match.
- **Deployed after you turned on Blaze and Google sign-in and set both secrets:** TTL policies on `catalog_searchCache` and `ops_rateLimits`; all 8 functions in `asia-south1`. `sweepDeletedAccounts` failed the first time with a 409 on the build bucket, while the deploy still exited 0, and succeeded on a second deploy.
- **Live check:** an anonymous call to `catalogSearch` gets 401 UNAUTHENTICATED. That shows the function is reachable and refuses anonymous callers, not that providers, App Check or sign-in work.
- **Tested on the emulator against production (debug build, your upload key, App Check debug token):** real Google sign-in; server logged `auth: VALID, app: VALID` after failing correctly with `app: INVALID` before the token was added; search returned real results; *Project Hail Mary* added; Profile shows "All changes saved".
- **Seen from outside the app:** you confirmed the book in the Firestore console under `users/…/library`.
- **Acceptance not fully met:** this was a debug build; the release-build check waits for Play internal testing.
- **Upload key:** created and registered in Firebase, kept outside the repo with `key.properties` git-ignored. Production debug builds sign with it on machines that have `key.properties`; dev stays on the debug key, so existing dev installs keep their local data. Flutter's migrator added two flags to `gradle.properties`.
- **Not yet verified:** a release build, Play Integrity, account deletion, the sweep firing, which providers served the results.
- **Verification:** functions lint, build, 67 tests. App analyze clean, 406 tests. **One full app run before that stopped early** ("did not complete", 105 tests not finished), right after clearing `build/test_cache`; the rerun passed with no changes in between, cause unknown (W54 reopened). Nothing has signed in or synced yet.
- **Published:** PR #3 from `chore/firebase-production`, head `0704ca8`, merged by you as `5a083e8` on 2026-11-06. All four CI checks and CodeRabbit passed on the head commit. Review found one real bug, fixed before merge: signing all debug builds with the upload key would have broken dev installs.
- **API keys:** `firebase_options_prod.dart` holds the real keys, which identify the project and aren't secrets. GitHub opened 2 secret scanning alerts for them; they stay open until you restrict the keys and dismiss them.
- **Open from the push:** 8 Dependabot alerts in `functions/package-lock.json`, 2 critical.
- **App Check:** Play Integrity needs the app known to Play, so "adds a book" on a release build may have to wait for internal testing or use a debug token.
- **Risks:** the database location is permanent. Functions in a different region from the client's setting would fail every call. App Check is enforced on every callable, so nothing server-side works in a release build until it's registered.

### 2026-11-06 — Public repository and first CI

- **Published:** `MatrimPathak/chapter`, public, all rights reserved. Secret scanning, push protection, Dependabot alerts and private vulnerability reporting on. `main` requires the four CI checks, no force pushes or deletion.
- **CI green on PR #1:** Flutter app, functions and rules, Android release with R8, and an unsigned iOS build. **iOS compiles for the first time; it has never run.**
- **Fixes:** format check limited to tracked files; Auth emulator in CI; iOS target 15.0; Firebase pinned to 12.19.0 in `app/ios/Podfile`, because FirebaseAnalytics 12.19.3 isn't on CocoaPods. Stopgap: Firebase stops publishing to CocoaPods from October 2026, so iOS should move to Swift Package Manager.
- **Build trouble was this PC:** R8 crashes and hangs never appeared on CI. Use CI for release builds.
- **Done in PR #2 (merged as `28b44b1`):** iOS moved to Swift Package Manager; CocoaPods and the Firebase pin are gone; Firebase on iOS is 13.1.1; Flutter upgraded to 3.47.9 (TD-52). Still compile only: iOS has never run.
- **Timing:** iOS took about 23 minutes on CI under CocoaPods, 11 minutes on the last Swift Package Manager run.

### 2026-11-06 — Backlog work

- **W37 measured through the app:** real 214-book Goodreads export on the emulator, release build, live Open Library: 206 added, 8 listed as not found (96 %). One library. Wrong matches weren't audited; 147+ were by ISBN. About 30 books a minute, the server limit.
- **Offline recovery seen for real:** the Firebase emulators stopped mid-import, cause not found. The import paused with nothing lost, and resumed by itself after they returned.
- **W35 partly closed:** a real StoryGraph export (21 rows, shared publicly by its owner on an open-source project's issue, kept out of the repo) parsed exactly as an independent count: 17/2/2 by shelf, 3 rated, 4 dated, including a two-read row and quarter stars. Real Kindle files remain untested.
- **W58 fixed:** Audible links use the device country's store. `audible.co.uk` and `audible.de` kept the search in a script check; `audible.in` answered 503 to that script, so India is unconfirmed.
- **W11 fixed for now:** without a series page, tapping the series name searches for it. No dedicated test.
- **W52 evidence:** one more release build failed with "daemon disappeared", then passed on retry. Supports low memory, still unproven.

### 2026-11-06 — Warning round after Phase 8 (your request: finish all warnings and issues)

**Every warning's current status is in Chronicle doc 15, Issues & Bugs Register (`DOC-15970246`).** That register replaces the "Warnings" lists below where they disagree.

**Fixed:** W4 fonts, W5 second-device onboarding, W8 Kotlin caches (root cause: different drives), W15, W16, W17 (measured), W18 wishlist and edition details, W28, W30, W32, W34, W45, W46, W47 sweep, W49, W53, W56, W57.
**Written but never run:** W48 iOS code.
**Your decisions (2026-11-06):** W36 large imports stay foreground-only; W51 crash reports stay on by default, with the switch at setup. Both closed.
**Still open:** W35, W37, W48, W50, W52, W54, W58. **Yours:** W1, W2, W3, W7, W9–W12, W22, W38, W55. **Machine or Android limits:** W6, W14, W20, W23, W24, W27, W33. **Closed with reasons:** W13, W19, W25, W26, W31.

**New decisions:** TD-50 the device wipe never depends on signed-in providers. TD-51 `kotlin.incremental=false` and Gradle heap 4 GB, after the cross-drive cache failures and a 45-minute R8 hang; a clean release build then took 84 s, one sample only.

**Bug tickets:** at your request, every warning and every earlier bug now has a BUG ticket in Flowboard under its phase's epic, listed in Chronicle doc 15 (80 tickets; see doc 15 for current status). This replaces the earlier "no BUG tickets" notes in the history below.

**Verification:** app 404 tests; functions 67; emulator 67 rules + 9 integration (before the last, font-only change). Checked on the emulator: second-device onboarding, wishlist, page override, timer at 200 % text with Do Not Disturb, delete with a live session (DND restored, nothing left), account deleted elsewhere wipes the device (debug build); final release build signs in and syncs with the new fonts.

### 2026-11-05 — Phase 8: Quality & Release (COMPLETED WITH WARNINGS — approved by you)

**The code is finished. The app is not released and can't be from here:** that needs your accounts, keys and a legal review (B1, B3), and iOS has never been compiled. docs/07 lists every remaining step.

**Implemented**
- **Export:** Profile → Export my data. One complete JSON file and three CSV files (library, sessions, notes), built on the device and handed to the share sheet. Works offline. The account email is left out, so it needs no reauthentication. CSV cells can't run as spreadsheet formulas.
- **Account deletion:** Profile → Delete account. Typed `DELETE`, sign-in within 5 minutes (reauthenticates once if not), sync halted first, server delete, session and Do Not Disturb cleaned up, database and temporary files removed, finishing on next launch if killed.
- **Offline soak:** three devices, 400 random steps, flaky server and network, skewed clocks, 5 seeds.
- **Rules audit:** table in docs/05 §1.7; matrix tests for every collection.
- **Performance tests** with 2,000 books, 10,000 events and 3,000 sessions.
- **Accessibility tests:** tap targets, labels and contrast on 14 screens in light and dark (plus sign-in), and no overflow at 200 % text.
- **Release:** real icon and splash colour, release signing from an uncommitted key file, R8 shrinking, privacy policy draft and in-app screen, About and licences, store listing and Data safety drafts, release runbook, CI jobs for an Android release build and an unsigned iOS build.

**Files**
- **Created:**
  - App: `lib/app/crash_scrubber.dart`, `lib/features/profile/application/{data_exporter,account_actions}.dart`, `lib/features/profile/data/account_ports.dart`, `lib/features/profile/presentation/{delete_account_screen,about_screen}.dart`, `assets/legal/privacy_policy.md`, `tool/generate_icons.py`, generated icons, `android/key.properties.example`, `android/app/proguard-rules.pro`, `android/app/src/main/res/{xml/data_extraction_rules,values/colors,mipmap-anydpi-v26/ic_launcher}.xml`
  - App tests: `test/features/profile/account_test.dart`, `test/soak/offline_soak_test.dart`, `test/performance/large_library_test.dart`, `test/accessibility/accessibility_test.dart`, `test/privacy/telemetry_audit_test.dart`
  - Functions: `src/account/deleteAccount{,.test}.ts`, `test/integration/deleteAccount.test.ts`
  - Docs: `docs/07-release-runbook.md`, `docs/store/{listing,data-safety}.md`, `docs/store/assets/*`
- **Modified:**
  - App: `pubspec.yaml`, `pubspec.lock`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, launch backgrounds, `ios/Runner/Info.plist`, iOS app icons, `lib/bootstrap.dart`, `lib/app/{providers,telemetry}.dart`, `lib/app/router/{app_router,routes}.dart`, `lib/core/database/app_database.dart`, `lib/core/sync/{hlc,sync_engine}.dart`, `lib/features/auth/{data/firebase_auth_repository,domain/auth_repository}.dart`, `lib/features/insights/presentation/reading_calendar.dart`, `lib/features/library/presentation/library_screen.dart`, `lib/features/profile/presentation/profile_screen.dart`, `lib/features/reading/presentation/{session_screen,active_session_bar}.dart`, `lib/l10n/app_en.arb`, test helpers and sync, reading, insights and app-flow tests
  - Repo: `functions/src/index.ts`, `functions/src/catalog/firestoreStore.ts`, `functions/package.json`, `functions/test/rules/firestore.rules.test.ts`, `firebase/firestore.indexes.json`, `.github/workflows/ci.yml`, `docs/04`, `docs/05`, `PROJECT_STATUS.md`

**Verification (executed 2026-11-05)**

| Check | Result |
|---|---|
| App: format / analyze / `flutter test` | ✅ 0 changes / no issues / **391 passed** |
| Functions: lint / typecheck / `npm test` | ✅ / ✅ / **67 passed** |
| Firestore and Auth emulators: rules + integration | ✅ **67 + 8 passed**, on the last two runs. One run just before failed 32 rules tests with nothing changed in the rules; cause not captured (W54) |
| Dev release APK with R8 (83 MB) | ✅ Built and run on the emulator |
| Prod app bundle (55 MB) | ✅ Builds, debug-signed. It can't start until `firebase_options_prod.dart` exists: this shows it compiles, not that it runs |
| CI jobs | ⚠️ Written, never run: there is no remote |

**Measured with 2,000 books** (this PC, in-memory database, not a phone):

| What | Result | Target |
|---|---|---|
| Progress save | median 0.7 ms, p95 0.9 ms | < 50 ms ✅ here |
| Library entries | 53 ms | |
| Latest progress | 186 ms | |
| Statistics input + engine | 338 + 23 ms | |
| Export | 798 ms | |
| Time to first frame, release build, Android emulator | 3.3 s first launch, then 1.6–1.8 s | < 2.0 s to interactive on a Pixel 6a: **not shown** |

List scrolling with 2,000 books was **not measured**; the plan's "library queries, statistics, progress save" were. W31 needs no change on these numbers, though a phone will be several times slower.

Checked on the emulator, in the release build with R8: fresh sign-in; CSV import with live lookups; launcher icon; export in airplane mode reaching the share sheet with all four files; delete in airplane mode refused with nothing removed; delete online. That run reauthenticated when the sign-in had gone stale, and afterwards there were 0 user documents, 0 Auth users and 0 rate-limit documents, the local database and temp folders were empty, and the shared catalog was untouched. It landed on the sign-in screen.

**Not checked on a device** (tests only): deleting with a session running and Do Not Disturb on; a kill between the server deleting and the wipe; the server's new retry; opening an exported file in a real app; About, privacy and licences screens beyond the accessibility tests; the fixes to the timer layout at 200 % text. **Not checked at all:** TalkBack or VoiceOver by a person; iOS (nothing compiled); a real device; real Firebase, Google sign-in or App Check; TTL policies (emulators ignore them); crash-free rate; a store upload.

**Acceptance criteria**
- ✅ AC1–AC6, AC9, AC11.
- ⚠️ AC7: figures recorded and save target met in tests, but list scrolling wasn't measured, and none of this is a phone.
- ⚠️ AC8: automated checks pass after fixes. They check sizes, labels and contrast, not real screen-reader use.
- ⚠️ AC10: both builds compile. Missing inputs for a real release: Firebase prod config, signing key.
- ❌ From the story: "NFR targets met" can't be claimed for cold start or crash-free rate. "Builds accepted by Play Console and App Store Connect" is BLOCKED on B3.

**Bugs found and fixed during the phase** (before any commit, so no BUG tickets)
1. **One phone with a wrong clock could stop sync on all others, permanently (found by the soak test; the worst bug of the project so far).** A remote clock over an hour ahead made `Hlc.receive` throw, which rolled back that document, abandoned the rest of its batch and never advanced the cursor, so it failed again every launch. All silent. Remote clocks are now always adopted, and a failing document no longer holds back the others (TD-46). Since Phase 2.
2. **Crash reports could carry reading content.** A SQLite error message lists its parameters, which can be note text, and layout errors can quote on-screen text, despite the consent screen's promise. Now only the error type and stack go (TD-47). Nothing was ever sent, because telemetry has never run in production.
3. **Android cloud backup would have restored a deleted account's database.** Backup is now off.
4. **Rate-limit documents survived deletion.** They're keyed by uid. They're now deleted, with a test.
5. **Those same documents and the search cache would never have expired:** TTL policies were missing from the index config.
6. **Telemetry had a brief window on at startup,** before Dart turned it off. Now off in the manifest and Info.plist.
7. **HLC counter overflow** would have blocked all writes while clocks run ahead. It now moves on a millisecond.
8. **Timer screen overflowed at 200 % text** in three places, and by 10 px at normal size with my replacement button; the session bar overflowed too. Library's search field had a 24 dp tap target.
9. **My own mistakes, caught by tests:** a bad splice duplicated the timer block; a test tap was missing because a message covered the button (Phase 7).

**Deviations from the plan**
- W25 closed without a code change: Open Library itself reports 2000 for that work (checked live). Hardcover would correct it once enabled.
- W34 fixed: a past year opens on its last active month. Tested only through existing calendar tests, with no dedicated test or device check.
- W31 left alone, on the measurements above.
- Export omits the account email, a deliberate choice to keep it offline (docs/05 §1.1).
- Docs said reauthenticate only for some actions; the server enforces the 5 minutes rather than trusting the client.
- Offline deletion isn't possible, by design.

**Warnings / known limitations**
- W47: **A second device online during deletion could recreate documents** under the deleted uid for up to an hour (an issued token stays valid). Unreachable by anyone, but they'd remain until removed by hand. Fixing it costs an extra read on every write or a delayed sweep. The privacy policy states this.
- W48: **iOS gaps known in advance:** Sign in with Apple token revocation isn't built (guideline 5.1.1(v)), and iCloud backup isn't excluded. Details in docs/07 §4.
- W49: Other devices keep their local copy after deletion until signed out or uninstalled. Stated on the delete screen and in the policy.
- W50: **Unexplained, once:** the first server deletion failed with gRPC code 1 (cancelled), and the retry a minute later worked. The app handled it correctly, nothing was lost, and the server now retries once by itself. The cause wasn't found, so watch for it on real Firebase.
- W51: Crash reports default to on with a switch at setup, per docs/05. Some regions prefer opt-in: your call (docs/store/data-safety.md).
- W52: **Release Gradle builds failed within seconds twice** in about seven attempts, each time soon after stopping the daemon, and passed on an immediate retry with no change. The error wasn't captured. Looks like this machine, but unproven.
- W53: `npm audit`: 9 moderate advisories through `uuid` in Firebase's dependencies. Fixing needs a breaking downgrade via `--force`, so left alone. The advisory is about a caller-supplied buffer, which this code doesn't use, by my reading of it.
- W54: **Two intermittent test failures, causes not found:** the accessibility run hung once in about six runs, and the rules suite failed 32 tests once. Both passed on rerun, on a busy 8 GB machine, which may be why. If CI flakes, look there first.
- W55: The privacy policy is an AI-written draft, with placeholders and a visible "DRAFT" line **that the app displays as is**. It must be reviewed and completed before release.
- W56: Functions files are a mix of quote styles; only ESLint is enforced. Cosmetic.
- W57: Analytics has no events, so the success metrics in docs/01 §7 can't be measured yet.
- Still open from before: W18 (wishlist and edition override UI, proposed for v1.1), W28, W30, W32, W35, W36, W37, W38.

**Remaining tasks:** everything in docs/07, starting with Firebase production and your real export files.

**Recommended next step:** Git publishing decision, then the runbook. This is the last roadmap phase.

### 2026-11-05 — Phase 7: Integrations (COMPLETED WITH WARNINGS — approved by you)

**Implemented**
- **Connected services** (Profile): one card per service, saying what it does and doesn't do. A failure shows only on its own card.
- **Goodreads and StoryGraph CSV import:** parsed on the device, previewed before anything changes, then a persistent queue resolves each book (ISBN, then a strict title-and-author match). It resumes after a restart and pauses on rate limits and lost connections. Shelves, ratings, reviews, read dates and owned copies are mapped. Unmatched books are listed.
- **Kindle `My Clippings.txt`:** quotes and notes with page and location, matched to books in the library. Unmatched books are listed.
- **Audible (manual):** book menu → Add audiobook edition (Audible or other, length as h:mm:ss), `h:mm:ss` progress, "listened" on the timer and summary, Find on Audible, and plain copy that automatic sync isn't possible.
- **Spotify Tier A:** Music for reading on the Read tab, opening Spotify search links. No account or API.
- **Data:** Drift schema v6 (`import_rows`); note `location` field, allowed by the rules; imported dated reads count on their own dates.

**Files**
- **Created (app):**
  - `lib/features/integrations/domain/{integration,csv_parser,reading_import,kindle_clippings}.dart`
  - `lib/features/integrations/data/{import_queue,platform_ports}.dart`
  - `lib/features/integrations/application/{import_runner,clippings_importer}.dart`
  - `lib/features/integrations/presentation/{integrations_providers,integrations_screen,import_screens}.dart`
  - Tests: `test/features/integrations/{parsers,import,integrations_flow}_test.dart`
- **Modified:**
  - App: `pubspec.yaml`, `pubspec.lock`, `android/app/src/main/AndroidManifest.xml`, `lib/core/database/{tables,app_database}.dart`, `lib/app/providers.dart`, `lib/app/router/{app_router,routes,scaffold_with_nav}.dart`, `lib/features/library/{data/lww_library_repository,domain/library_repository,presentation/library_sheets}.dart`, `lib/features/notes/{domain/note,data/lww_notes_repository,presentation/book_notes_section}.dart`, `lib/features/insights/domain/stats_engine.dart`, `lib/features/profile/presentation/profile_screen.dart`, `lib/features/reading/presentation/{read_screen,session_screen}.dart`, `lib/l10n/app_en.arb`, `test/core/database/migration_test.dart`, `test/helpers/test_app.dart`, `test/app/app_flow_test.dart`, `test/features/reading/session_flow_test.dart`, `test/features/insights/{stats_engine,insights_flow}_test.dart`
  - Repo: `firebase/firestore.rules`, `functions/test/rules/firestore.rules.test.ts`, `docs/03-data-architecture.md`, `docs/04-integrations.md`, `PROJECT_STATUS.md`

**Verification (executed 2026-11-05)**

| Check | Result |
|---|---|
| App: `dart format --set-exit-if-changed` / `flutter analyze` / `flutter test` | ✅ 0 changes / no issues / **317 passed** (after the warning fixes) |
| Functions: lint / `npm test` | ✅ / **57 passed** |
| Firestore emulator: rules + catalog store integration tests | ✅ **35 + 4 passed** |
| Dev APK build | ✅ |
| Android emulator (API 36) | ✅ See below |

Checked on the emulator: the real system file picker (`.csv` selectable, `.txt` greyed out, and the reverse for Kindle); CSV preview; import with live Open Library lookups (Dune and The Hobbit added, an invented title listed as not found); Dune with 5 stars, review, finish date and owned edition; clippings import (quote, `p. 8 · loc. 120`, unmatched book listed); audiobook edition; 2:50:00 of 11:20:00 showing 25%; timer "listened" and summary "Minutes listened"; Find on Audible and a Spotify link dispatched to the browser (confirmed in logcat).

Checked on the emulator after the warning fixes (fresh install): typing replaces the prefilled progress time; "Start a listening session"; audiobook add, then the menu offers Edit; the picker lists the audiobook once and switching away and back works; finish, remove and re-add as Read asks for no date and stays "Read 2 times"; "All changes saved" with no rule denials in the emulator log. During this run two ISBN lookups stayed pending for the full 5 minutes, then finished ("Added: 2"). The server had finished them in about 10 s and the retry took 78 ms, so the likely cause is the client's 20 s limit during a slow cold start. That is inferred, not proven. Nothing was lost.

**Not re-run on a device after the last two changes** (tests only): the shorter retry wait and the audiobook length selection. Built into the APK, not installed. (That build failed once and passed on an immediate retry with no code change; the first error wasn't captured.) Saving a changed audiobook length was also only tested in a widget test: the device run saved the same value.

**Not checked on a device** (automated tests only): restart mid-import, rate-limit and offline pauses, the 1,000-row import, reimporting, StoryGraph files, edited or deleted notes on reimport, failure injection, a second device. **Not checked at all:** the Audible and Spotify pages themselves (Chrome stopped at its first-run terms, which I didn't accept, and the Spotify app isn't installed on the emulator); that the saved audio session appears in history; imported data reaching the Firestore emulator (the new rules have tests, but the documents weren't inspected); TalkBack; iOS (nothing compiled, W38).

**Acceptance criteria**
- ✅ AC1–AC7, AC9. AC3 uses fakes for the catalog, not real lookups at scale. AC4 uses two simulated devices.
- ⚠️ AC8: run on the emulator, except that the link destinations were never seen. Links are confirmed only as far as being handed to the browser.

**Bugs found and fixed during the phase** (before any commit, so no BUG tickets)
1. **A failing integration still offered its action.** `yield*` forwards stream errors past a `catch`, so the card kept a live button instead of "unavailable". Found by the new fault-injection tests.
2. **The import runner could take down the app shell** when a dependency failed to initialise, because the shell watches it. Now contained; import is simply unavailable. Found by existing app-flow tests.
3. **Negative hex in the import key:** the 64-bit hash could go negative. Fixed before use.

4. **Failing-link test wasn't testing anything:** the message from the previous tap covered the last link, so the tap missed. The test now waits and counts attempts. The app was fine.

**Deviations from the plan**
- Search links, not curated playlists (planned: no invented playlist IDs). docs/04 updated.
- Spotify Tier B not built (planned: needs your Spotify developer app, a Premium account and server-side secrets).
- Kindle location isn't an entry option in the progress sheet (planned).
- Audiobook lengths are entered by hand. Catalog metadata rarely has them.
- `Integration` has no `connect()`/`disconnect()` as sketched in docs/04 §7: nothing connects to an account yet. Tier B would add them.
- The Music card sits on the Read tab only; a failure hides it (per docs/04), and on Connected services it shows as unavailable.

**Warnings / known limitations**
- W35: **No real export files were available.** Goodreads, StoryGraph and `My Clippings.txt` fixtures were written from public descriptions of the formats. Non-English Kindle files are untested and probably won't parse. Please try your own files.
- W36: Large imports are slow and only run while the app is open: about 34 minutes per 1,000 rows at best, at the current lookup limit. They resume on the next launch. Background running would need OS background work (Phase 8 or later).
- W37: Partly fixed: the import screen now separates added, already in library and removed earlier. Still unknown: match rate on real libraries, with Hardcover and Google Books off (W9, W10) and strict matching.
- W38: `file_picker` and `url_launcher` are untested on iOS; no iOS build exists (`SPIKE-29567026`). The iOS app may need its own URL scheme and document-type setup.
- W39: **Fixed** (TD-45): removing a book and adding it back as Read restores the earlier read, with no date prompt. To record a real extra read, use Reading then Read.
- W40: **Fixed:** progress fields and the audiobook length select their value, so typing replaces it.
- W41: **Fixed:** the book page says "Start a listening session" on audiobooks. Session notifications now say "Session", for both.
- W42: **Fixed:** a book has one typed audiobook edition to edit, and the edition picker lists it, so switching back no longer means adding it again. Two devices adding one at the same moment could still create two; both would be listed.
- W43: **Fixed:** music link labels are in the ARB file.
- W44: **Fixed:** Chronicle doc 07 refreshed as a short summary. This file stays the full record.
- W45: Re-adding a removed book follows the add sheet, so "I own this edition" is cleared unless ticked again. Seen on the emulator.
- W46: Import counts are totals across all files ever imported, because finished rows are kept to recognise reimports.
- Earlier warnings remain open (not part of this fix round): W18, W25, W28, W30, W31, W32, W34.

**Remaining tasks:** try real export files; a physical-device run; an accessibility pass (Phase 8).

**Recommended next phase:** Phase 8 — Quality & Release.

### 2026-11-05 — Phase 6: Goals & Insights (COMPLETED WITH WARNINGS — approved by you)

**Implemented**
- **StatsEngine:** totals, day activity, average session, pages per hour, books per month, monthly points, weekday activity, top authors and genres, streaks, goal progress; thresholds on every statistic that could mislead.
- **Insights screen** (Profile): year switcher, totals, month calendar with day details, monthly and weekday bars, rankings, habits. "Not enough data yet" below thresholds.
- **Goals** (Profile, and running goals on Home): create, edit target, delete; past goals kept as history.
- **Notes** on the book page: note, quote or observation, optional page; add, edit, delete; conflict copies.
- **Rating and review** on the book page.
- **Carry-overs:** library filters by author, genre and series; progress sort; pages left; delete a saved session; Read and Update on Continue Reading.
- **Sync and rules:** `notes`, `goals`, `sessionTombstones`, and `rating`/`review` on `library`; Drift schema v5 (`session_tombstones`).

**Files**
- **Created (app):**
  - `lib/features/goals/{domain/goal,data/lww_goal_repository,presentation/goals_screen}.dart`
  - `lib/features/insights/{domain/stats_engine,presentation/insights_providers,presentation/insights_screen,presentation/reading_calendar}.dart`
  - `lib/features/notes/{domain/note,data/lww_notes_repository,presentation/book_notes_section}.dart`
  - Tests: `test/features/insights/{stats_engine,insights_flow}_test.dart`, `test/features/notes/notes_sync_test.dart`
- **Modified:**
  - App: `lib/core/database/{tables,app_database}.dart`, `lib/core/design_system/components/{book_card,chapter_overlays}.dart`, `lib/app/providers.dart`, `lib/app/router/{app_router,routes}.dart`, `lib/features/home/presentation/home_screen.dart`, `lib/features/library/{data/lww_library_repository,domain/library_models,domain/library_repository,presentation/library_providers,presentation/library_screen,presentation/library_sheets}.dart`, `lib/features/profile/presentation/profile_screen.dart`, `lib/features/reading/presentation/read_screen.dart`, `lib/l10n/app_en.arb`, `test/core/database/migration_test.dart`, `test/features/reading/session_flow_test.dart`
  - Repo: `firebase/firestore.rules`, `functions/test/rules/firestore.rules.test.ts`, `docs/02-system-architecture.md`, `docs/03-data-architecture.md`, `PROJECT_STATUS.md`

**Verification (executed 2026-11-05)**

| Check | Result |
|---|---|
| App: `dart format --set-exit-if-changed` / `flutter analyze` / `flutter test` | ✅ 0 changes / no issues / **244 passed** |
| Functions: lint / `npm test` | ✅ / **57 passed** |
| Firestore emulator: rules + catalog store integration tests | ✅ **33 + 4 passed** |
| Dev APK build | ✅ |
| Android emulator (API 36) | ✅ See below |

Checked on the emulator: 4-star rating; quote note with a page; Read and Update on Continue Reading; session saved at p.150 (30 pages); Insights with sparse data (real totals; "Not enough data yet" elsewhere); empty Goals; pages goal on Home matching Insights (150 of 1000); deleting the session (goal → 120 of 1000, book still at 38%); tombstone, note, goals and rating reached the Firestore emulator through the real rules; data survived an emulator crash; custom-date goal picker; filter sheet and options.

Also checked after the finish-date fix: adding a book as Read prompts; future days disabled; a 2019 date shows on the book page, and Insights gives 2026 0 books and 2019 1 book, 392 pages; "I don't remember" stores null through the real rules.

**Not checked on a device** (automated tests only): correcting to another date, marking Read from the shelf picker, charts with dense data, a filter actually applied, editing or deleting a note, writing a review, half-star taps, editing or deleting a goal, a real second device (conflict copies and tombstone order use two simulated devices). Not checked anywhere: VoiceOver/TalkBack on the calendar and bars.

**Acceptance criteria**
- ✅ AC1–AC8. AC2 includes randomized hostile input (NaN, Infinity, negatives, duplicates, unknown works). AC5 and AC7 use two simulated devices.
- ⚠️ AC9: run on the emulator, but a library filter was only opened, not applied, and the list above wasn't covered.

**Bugs found and fixed during the phase** (before any commit, so no BUG tickets)
1. **Update progress didn't open from Home** in a widget test, when the book page hadn't been opened. The sheet waited on providers nothing was watching; it now reads the repository directly, and this works on the emulator. The cause wasn't pinned down further, and the code dates from Phase 4.
2. **Text in a note or review sheet was lost if the sheet was dismissed.** Found by accident on the emulator. It now asks first (tap outside, back), and swiping the sheet away is off for these two. Fixed and covered by a widget test; not rerun on a device.
3. **`conflictOf` limit too short:** found on review, not by a failure. A copy of a copy could have an id over the 64 characters the rules allowed, so the limit is now 300.

**Deviations from the plan**
- Bars use plain widgets, not `fl_chart` (TD-37).
- Goals' metric and period can't be changed after creation, only the target; delete and re-add for the rest.
- Goals and Insights live under Profile, per docs/02; there is no new tab.

**Warnings / known limitations**
- W28: Deleted-session pages come back later. Deleting removes that session's pages from statistics, but the reader's next progress beyond that point counts all the movement since the last kept event, including those pages. A deleted session's time never returns.
- W30: **Fixed** (TD-38): marking an untracked book Read asks when it was finished. What remains: all of a book's pages land on its finish date, and changing or clearing a finish date moves or removes the book but not its pages, because progress events are never edited.
- W34: In Insights, a past year's calendar opens on December even if the reading was earlier in the year, and years are stepped one at a time.
- W31: Statistics recompute over the whole history on any change, on the UI thread. Not profiled with large histories (Phase 8).
- W32: A book removed from the library still counts as finished, but leaves author and genre rankings, and its pages stop counting unless an edition with a page count is on record.
- W18 (remaining): wishlist UI, edition override and calibration UI.
- W33: Android emulator crashed once more during this run (W20). Unrelated to the app as far as could be seen; no crash log was captured because the log command hung.
- W25 is still open: search shows 2000 as the year for The Deal.

**Remaining tasks:** W25 (investigate), a physical-device run, an accessibility pass (Phase 8).

**Recommended next phase:** Phase 7 — Integrations.


### 2026-11-05 — Phase 5: Reading Experience (COMPLETED WITH WARNINGS — approved by you)

**Implemented**
- **Timer:** `SessionClock` (elapsed derived from timestamps, capped at the planned duration, backwards clock clamped and flagged); `SessionService` lifecycle; `SessionController` with serialized transitions.
- **Recovery:** on launch, a running session resumes, an overdue one ends at its planned end as `recovered`, an ended-but-unsaved one reopens its summary.
- **UI:** Read tab (book, presets 15–120 min, custom, DND switch, recent sessions); full-screen timer; active session bar; summary (editable minutes and position, pages read, pages per hour, old → new progress, Save, Discard); "Read" on Continue Reading; "Start a reading session" and session history on the book page.
- **Notifications:** ongoing countdown and end alert.
- **Focus:** Kotlin `FocusModeChannel`, explanation before settings, DND chip on the timer (turn on or off mid-session); iOS channel (screen wake only) and a Focus setup guide.
- **Sync:** `users/{uid}/sessions` create-only with schema-checked rules; Drift schema v4 (`active_sessions`, `sessions`).

**Files**
- **Created (app):**
  - `lib/features/reading/domain/{session_clock,reading_session,session_ports}.dart`
  - `lib/features/reading/application/{session_service,session_controller}.dart`
  - `lib/features/reading/data/{drift_active_session_store,local_session_notifications,channel_focus_mode}.dart`
  - `lib/features/reading/presentation/{session_flow,session_screen,active_session_bar}.dart`
  - `android/app/src/main/kotlin/com/chapterreads/chapter/{FocusModeChannel,FocusRestore}.kt`
  - Tests: `test/features/reading/{session_clock,session_service,session_flow}_test.dart`, `test/core/database/migration_test.dart`, `test/helpers/fake_session_ports.dart`
- **Modified:**
  - App: `lib/features/reading/presentation/read_screen.dart`, `lib/core/database/{tables,app_database}.dart`, `lib/app/providers.dart`, `lib/app/router/{app_router,routes,scaffold_with_nav}.dart`, `lib/features/home/presentation/home_screen.dart`, `lib/features/library/{data/lww_library_repository,domain/library_repository,presentation/library_providers,presentation/library_sheets}.dart`, `lib/features/profile/{domain/profile_repository,data/lww_profile_repository}.dart`, `lib/l10n/app_en.arb`, `pubspec.yaml` (+flutter_local_notifications, timezone), `android/app/build.gradle.kts` (desugaring), `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/com/chapterreads/chapter/MainActivity.kt`, `ios/Runner/AppDelegate.swift`, `test/helpers/test_app.dart`, `test/features/library/lww_library_repository_test.dart`
  - Repo: `firebase/firestore.rules`, `functions/test/rules/firestore.rules.test.ts`, `docs/03-data-architecture.md`, `docs/04-integrations.md`, `PROJECT_STATUS.md`

**Verification (executed 2026-11-05)**

| Check | Result |
|---|---|
| App: `dart format --set-exit-if-changed` / `flutter analyze` / `flutter test` | ✅ 0 changes / no issues / **181 passed** |
| Functions: lint / build / `npm test` | ✅ / ✅ / **57 passed** |
| Firestore emulator: rules + catalog store integration tests | ✅ **24 + 4 passed** |
| Dev APK build | ✅ (one build failed with Gradle "Truncated class file", W23) |
| Android emulator (API 36) | ✅ See below |

Checked on the emulator: custom duration; DND on (`zen_mode` 1, system rule shown) and back off (0) after End and after recovery; kill mid-session and relaunch → timer continues; timer expiring while dead → recovered summary with the page count; Save → Home, Read history, Firestore emulator (session `recovered`, 25 pages, 60 s, progress event); Discard; end alert with the app backgrounded and with the process killed (`kill -9`); ongoing notification clears itself after process death; access-denied explainer changes nothing.

Also checked after the W21 fix: DND restored with the process dead (`zen_mode` 1 → 0, no app running) and after a reboot mid-session without opening the app; DND the reader already had on stays on after End and leaves no Chapter rule behind; DND chip on and off; Pause and Resume (time frozen while paused).

**Not checked on a device** (unit or widget tests only): Discard with DND on, a second device receiving a session, the end alert being rescheduled after a reboot, the `Sessions` list on the book page, and resuming after the 1-hour pause limit. The native restore can't be unit-tested; the Dart side uses a fake that mirrors it.

**Acceptance criteria**
- ✅ AC1–AC8. AC6 was partial until W21 was fixed; DND is now restored on end, cancel, recovery, denied access, with the process dead and after a reboot. One exception: see W27.

**Bugs found and fixed during the phase** (before any commit, so no BUG tickets)
1. Red-screen crash after Custom duration: the text controller was disposed during the dialog's closing animation. Found on the emulator only.
2. Summary said "no page count" for a 392-page book: the form chose its mode before the edition loaded.
3. Running out in the background cancelled the end alert, so the reader was never told.
4. The ongoing notification stayed after process death.
5. The end alert could be silenced by our own DND (it fired before the restore).
6. Each relaunch of an unsaved session re-applied the old DND filter, overwriting later changes by the reader.
7. A notification error could stop DND being restored.
8. `SessionScreen.dispose` used `ref` after unmount.
9. DND stayed on until relaunch if the app was dead when the timer ended (W21, fixed with TD-33).

**Deviations from the plan**
- Focus mode is a per-session switch on the Read tab, not a Profile setting.
- Continue Reading has one action, "Read" (starts the timer). Update progress is on the book page. `US-57758694` asked for both on the card.
- Screen wake uses our own channel (TD-32); DND uses `setInterruptionFilter` (TD-28).
- `US-45232030` asks for one Firestore WriteBatch on save. Save is one local transaction, but pushes are ordered and per-operation (TD-23), so another device can briefly see the session before its progress event (W19).

**Warnings / known limitations**
- W21: **Fixed** (TD-33).
- W27: Android cancels an app's alarms on Force stop (Settings or `am force-stop`), so in that one case DND stays on until Chapter is next opened. The restore alarm is inexact (about 45 s late on the emulator, possibly later in Doze), and the end alert can fire just before it and be silenced.
- W22: The iOS Swift code (`AppDelegate.swift`, focus channel, notification delegate) has **never been compiled**; no macOS here (`SPIKE-29567026`). It could break the iOS build.
- W23: Gradle reported "Truncated class file" on one build and failed once more without a captured log; retries succeeded. Stop the Gradle daemon before running the emulator on this 8 GB machine (it caused ANRs).
- W24: With inexact alarms the end alert can be late when the app is dead (the API 36 emulator gave a window of about 44 s). Recorded time is unaffected.
- W25: Search results showed "2000" as the year for The Deal, which looks wrong (Phase 3 metadata). Not investigated.
- W26: Saved sessions can now be deleted (Phase 6); editing their numbers is out of scope.

**Remaining tasks:** an iOS build once CI exists, a physical-device run.

**Recommended next phase:** Phase 6 — Goals & insights.


### 2026-11-04 — Phase 4: Library, Editions & Progress (COMPLETED WITH WARNINGS — approved by you)

**Implemented**
- **Sync engine:**
  - `SyncRemote.createIfAbsent` and `watchCollection(since)`, with `RemoteDoc`.
  - `LwwStore.batch`: atomic multi-document writes plus append ops sharing one outbox batch; `watchCollection` / `readCollection`.
  - `SyncEngine.watchCollection` with a cursor persisted in `sync_meta`; create ops are pushed as create-if-absent.
  - Firestore rules for `library`, `readThroughs`, `userEditions` (per-field LWW, schema-checked, no deletes) and `progressEvents` (create-only, immutable).
- **Domain:** `ReadingPosition` (Freezed union), `ProgressMapper`, `ProgressEvent`, `CompletionEstimator` (≥ 3 reading days in 30), `LibraryEntry`, `BookSummary`, `ReadThrough`, `UserEdition`.
- **Data:** `LwwLibraryRepository` with the status rules (TD-26), duplicate-safe add, edition switching, ownership, favourite, tombstone removal, and remote progress applied insert-or-ignore. Drift schema v3 adds `progress_events`.
- **UI:**
  - Book detail: Add to library sheet (shelf, edition, "I own this edition"), status picker, favourite, change edition, remove, progress bar with approximate badge, finish estimate, read count.
  - Progress sheet: page / percent / audio time, slider, validation, "Mark as read" at 100 %.
  - Scanner: "Add to library" on the found sheet (owned by default).
  - Library tab: shelves with counts, grid/list, sort (recent, title, author, date added), favourites filter, in-library search.
  - Home: Continue Reading, ordered by latest activity, with Update.

**Files**
- **Created (app):**
  - `lib/features/progress/domain/{reading_position,progress_mapper,progress_event,completion_estimate}.dart`
  - `lib/features/library/domain/{library_models,library_repository}.dart`, `lib/features/library/data/lww_library_repository.dart`
  - `lib/features/library/presentation/{library_providers,library_sheets,progress_format}.dart`
  - Tests: `test/features/progress/{progress_mapper,completion_estimate}_test.dart`, `test/features/library/{lww_library_repository,library_flow}_test.dart`
- **Modified:**
  - App: `lib/core/database/{tables,app_database}.dart`, `lib/core/sync/{sync_remote,firestore_sync_remote,lww_store,sync_engine}.dart`, `lib/app/providers.dart`, `lib/features/{home/presentation/home_screen,library/presentation/library_screen,catalog/presentation/book_detail_screen,scanner/presentation/scan_screen}.dart`, `lib/l10n/app_en.arb`, `test/helpers/fake_sync_remote.dart`, `test/features/catalog/discovery_flow_test.dart`
  - Repo: `firebase/firestore.rules`, `functions/test/rules/firestore.rules.test.ts`, `docs/03-data-architecture.md`, `PROJECT_STATUS.md`

**Verification (all executed 2026-11-04)**

| Check | Result |
|---|---|
| App: `dart format --set-exit-if-changed` / `flutter analyze` / `flutter test` | ✅ 0 changes / no issues / **144 passed** |
| Functions: lint / build / `npm test` | ✅ / ✅ / **57 passed** |
| Firestore emulator: rules tests + catalog store integration tests | ✅ **21 + 4 passed** |
| Dev APK build | ✅ |
| Manual end to end on the Android emulator (Auth, Firestore and Functions emulators; live Open Library) | ✅ search → The Deal → Add (Reading, owned paperback) → progress p.187 → "p. 187 of 392 · 48%" → Home Continue Reading 48 % → Library "Reading (1)". The Firestore emulator holds the library entry, read-through, user edition and progress event (page 187, fraction 0.477). Data survived an app restart. |

**Acceptance criteria**
- ✅ AC1, AC3 (Kindle p.187/400 → 19,074 s of 40,800 s, approximate), AC4, AC5, AC6, AC7, AC9.
- ✅ AC2: two simulated devices. Offline edits to different fields merge; the same field on both resolves to the later edit even when pushed out of order; all progress events from both devices are kept; pushing an event twice creates it once.
- ⚠️ AC8: sort and search are tested. Filters by author/genre/series are **not built** (only favourites), and 2k-book scrolling is **not measured** (W17, W18).

**Bugs found and fixed during the phase** (before any commit, so no BUG tickets)
1. Riverpod "markNeedsBuild during build" when signing out with Home/Library mounted (TD-27).
2. Library grid cards overflowed (5.4 px at 1×, more at larger text) because of a fixed aspect ratio. Replaced with self-sizing rows, plus a 2× text-scale regression test.

**Deviations from the plan**
- Not built (W18): author/genre/series filters, "progress" and "recently read" sorts ("recently updated" covers the latter), wishlist UI, page-count/duration override UI, calibration UI, "pages remaining" text.

**Warnings / known limitations**
- W17: Performance with ~2k entries is unmeasured (no profiler here). First sign-in on a device downloads the whole collection.
- W18: The UI scope gaps listed under Deviations.
- W19: Another device can briefly see half of a multi-document change while the outbox drains (TD-23).
- W20: The Android emulator is unstable on this 8 GB machine (ANR on cold boot; the emulator process died once). After an Auth emulator restart the app keeps a stale session (`INVALID_REFRESH_TOKEN`); clear app data.
- W5 (onboarding shown again on a second device before the profile arrives) is still open.

**Remaining tasks:** the W18 UI items (suggested for Phase 6, alongside organization), a 2k-book performance check on a real device, and B1/B2 as before.

**Recommended next phase:** Phase 5 — Reading experience (timer, sessions, recovery after the app is killed).


### 2026-11-04 — Phase 3: Discovery (COMPLETED WITH WARNINGS — approved by you)

**Implemented**
- **Server (`functions/src/catalog/`):**
  - `BookMetadataProvider` interface and three providers: Open Library (live), Hardcover GraphQL and Google Books (both secret-gated).
  - `MetadataOrchestrator`: priority fallback, per-provider timeouts, circuit breakers, parallel ISBN lookups.
  - `mergeWork`: field-level priorities, provenance per field, ISBN-matched page count with a print-edition fallback, genre normalization, earliest publication year, editions deduplicated by ISBN.
  - `CatalogService`: identity on hard identifiers only, 30-day freshness, serves stale data when providers are down, 24 h search / 6 h trending cache, per-user rate limits.
  - `FirestoreCatalogStore`: transactional saves; an ISBN is never re-pointed to another work.
  - Six callables (`catalogSearch`, `catalogLookupIsbn`, `catalogGetWork`, `catalogGetAuthor`, `catalogGetSeries`, `catalogTrending`) with zod validation, typed errors, and App Check enforced in production.
- **App:**
  - Catalog models (Freezed).
  - `CatalogRepositoryImpl`: network-first with a Drift cache (schema v2 migration adds `catalog_cache_entries` and `recent_searches`), offline search over cached books, recent searches.
  - Search tab: 350 ms debounce, field filters, pagination, recents, trending, offline/degraded banners.
  - Book detail (clickable authors and series, description, details, editions), Author screen, Series screen (reading order, novellas marked).
  - ISBN scanner: `mobile_scanner`, Bookland EAN-13 only, manual entry, confirmation sheet.
  - Routes `/book/:key`, `/author/:key`, `/series/:id` and `/search/scan` on the root navigator. Camera permission strings for Android and iOS.
- **Shared:** ISBN validation in Dart and TypeScript with mirrored tests.

**Files**
- **Created (functions):**
  - `src/catalog/{types,isbn,http,ids,rateLimiter,merge,orchestrator,store,firestoreStore,service,callables}.ts`
  - `src/catalog/providers/{BookMetadataProvider,openLibrary,googleBooks,hardcover}.ts`
  - Tests: `src/catalog/*.test.ts`, `src/catalog/providers/providers.test.ts`, `test/integration/firestoreStore.test.ts`, `test/helpers/fixtures.ts`
  - Fixtures: `test/fixtures/*.json` + `README.md`
  - `.secret.local` (gitignored, empty values)
- **Created (app):**
  - `lib/features/catalog/{domain,data,presentation}/…`, `lib/features/scanner/{domain/isbn.dart, presentation/scan_controller.dart, presentation/scan_screen.dart}`
  - `build.yaml`
  - Tests: `test/helpers/fake_catalog.dart`, `test/features/catalog/*`, `test/features/scanner/*`
- **Modified:**
  - Functions: `functions/src/index.ts`, `functions/package.json` (+zod, scripts), `functions/eslint.config.mjs`
  - App: `app/lib/{app/providers.dart, app/router/app_router.dart, app/router/routes.dart, bootstrap.dart, core/database/{tables,app_database}.dart, core/firebase/firebase_options_dev.dart, features/search/presentation/search_screen.dart, l10n/app_en.arb}`, `app/pubspec.yaml` (+cloud_functions, mobile_scanner; dev +fake_async, sqlite3), `app/android/{gradle.properties, app/src/main/AndroidManifest.xml}`, `app/ios/Runner/Info.plist`, `app/test/helpers/test_app.dart`
  - Repo: `.github/workflows/ci.yml` (integration tests), `docs/03-data-architecture.md`, `docs/04-integrations.md`, `PROJECT_STATUS.md`
- **Deleted:** `functions/test/fixtures/openlibrary_author_works.json`, replaced by `openlibrary_author_search.json`.

**Verification (all executed 2026-11-04)**

| Check | Result |
|---|---|
| App: `dart format --set-exit-if-changed` / `flutter analyze` / `flutter test` | ✅ 0 changes / no issues / **106 passed** |
| Functions: lint / typecheck / build / `npm test` | ✅ / ✅ / ✅ / **57 passed** |
| Firestore emulator: rules tests + catalog store integration tests | ✅ **12 + 4 passed** |
| Live smoke of callables (Functions emulator → live Open Library) | ✅ unauthenticated callers rejected; invalid input rejected with field errors; search ~3.3 s; first ISBN lookup ~7.4 s (merged, 16 editions, provenance), repeat 0.2 s; trending OK |
| Dev APK build | ✅ |
| Manual end to end on the Android emulator | ✅ live trending covers → search "the deal elle kennedy" → book detail (cover, author link, "Part of Off-Campus", 392 pages, description, genres) → author screen (photo + credit, dates, clean bio, books ordered by popularity with covers) |

**Acceptance criteria:**
- ✅ AC1–AC8.
  - AC2: Hardcover and Google fixtures are schema-built; see W9 and W10.
- ⚠️ AC9 (physical barcode scan under 10 s) **unverified**: no camera device here. The flow is covered by widget tests through a camera seam, and the server lookup takes about 7 s on first lookup.
- "Add to library" and duplicate detection against the library are deliberately moved to Phase 4 (TD-21).

**Bugs found and fixed during the phase** (before any commit, so no BUG tickets):
1. Manual ISBN entry: the entry sheet's `pop()` dismissed the "found" sheet opened above it.
2. The Android Functions SDK rejected the demo API key format.
3. Riverpod 3's default auto-retry looped failed callables, which would burn rate limits.
4. The Gradle `-Xmx8G` template default got the daemon killed on this 8 GB machine.
5. Open Library bios showed raw HTML and Markdown.
6. The author "Books" list showed recent translations without covers.
7. No page count when a work was opened from search.

**Warnings / known limitations**
- W9: Hardcover is implemented from its documentation but not verified live (`SPIKE-88083021`).
- W10: Google Books is disabled until a key exists; its fixtures are schema-built.
- W11: Without Hardcover there are no series entities, so the series name isn't tappable.
- W12: AC9 needs a physical-device scan test.
- W13: The first ISBN lookup takes about 7 s, because Open Library needs chained calls (cached afterwards).
- W14: On this machine the Functions emulator needs `FUNCTIONS_DISCOVERY_TIMEOUT=60`, and the Firestore emulator must run outside the sandbox.
- W15: Firestore TTL policies for `catalog_searchCache` and `ops_rateLimits` (`expiresAt`) must be configured in the console after B1.
- W16: The "Popular this week" heading is fixed text but uses Open Library's *daily* trending feed.

**Remaining tasks:** `SPIKE-88083021` (Hardcover token and permission), a Google Books key, a device scan test, and the TTL policies after B1.

**Recommended next phase:** Phase 4 — Library, Editions & Progress (includes "Add to library" and library duplicate detection).

### 2026-11-04 — Phase 2: Foundation (COMPLETED WITH WARNINGS — approved by you)

**Implemented**
- Monorepo: `app/` (Flutter 3.41.9, Android + iOS, `dev`/`prod` flavors), `functions/` (TypeScript), `firebase/` (rules, indexes, storage rules), `firebase.json`, `.firebaserc` (`demo-chapter`), root `.gitignore`, `.github/workflows/ci.yml`.
- Core: `Result`/`Failure`, `Clock`, UUIDv7 `IdGenerator`, HLC, per-field `LwwDocument`.
- Local persistence: Drift `AppDatabase` (one file per uid) with `lww_documents`, `outbox_entries`, `sync_meta`.
- Sync: `LwwStore` (local write and outbox entry in one transaction), `SyncEngine` (ordered single-flight push, backoff with jitter, dead-letter queue, pull-merge, status stream), `FirestoreSyncRemote` (server-side LWW merge in a transaction; `permission-denied` goes to the dead-letter queue).
- Design system: colour, type, spacing, radius, motion tokens; light and dark `ChapterTheme`; ChapterButton, ChapterTextField, BookCover (monogram fallback), BookGridCard, BookListTile, ContinueReadingCard, progress bar and ring, ChapterNavBar (emphasised Read), sheet and confirm dialog, Empty/Error/Loading states, RatingStars (half stars), SyncBadge, ApproximateBadge. English l10n (ARB).
- Auth: `AuthRepository` + `FirebaseAuthRepository` (Google via google_sign_in 7 → Firebase credential; Apple via `AppleAuthProvider`; emulator-only test account), sign-in controller, splash, sign-in, onboarding (analytics consent off by default).
- Profile: `UserPreferences` (Freezed, tolerant parsing), `LwwProfileRepository`, Profile screen (identity, sync badge, theme, consents, sign-out with an unsynced-changes warning).
- Navigation: GoRouter with a pure, unit-tested `redirectFor` guard (splash, sign-in, onboarding, deep-link `from`), 5-tab `StatefulShellRoute` (Home · Library · Read · Search · Profile). Library, Read and Search show honest empty states until their phases.
- Bootstrap: flavor entry points, emulator wiring, Firestore persistence off, App Check (prod), telemetry disabled until consent (prod builds only).
- Rules: owner-only `users/{uid}` with field allow-list, types and ranges, required `fieldClock` and server `updatedAt`, no client delete; sub-collections denied; catalog read-only; everything else denied.
- Functions: TypeScript project (strict, ESLint, Vitest), `requireUid` helper, emulator rules test suite. No deployed functions yet.

**Files**
- Created: `.firebaserc`, `.gitignore`, `.github/workflows/ci.yml`, `firebase.json`, `firebase/{firestore.rules, firestore.indexes.json, storage.rules}`, `functions/{package.json, package-lock.json, tsconfig.json, tsconfig.build.json, eslint.config.mjs, src/index.ts, src/shared/auth.ts, src/shared/auth.test.ts, test/rules/firestore.rules.test.ts}`, and the `app/` project: `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `l10n.yaml`, `README.md`, Dart sources under `lib/` (incl. `l10n/app_en.arb`), 14 test files under `test/`, Android flavor config (`android/app/build.gradle.kts`, `android/settings.gradle.kts`, `src/main/AndroidManifest.xml`, `src/dev/AndroidManifest.xml`, `src/dev/res/xml/network_security_config.xml`), plus `flutter create` platform scaffolding (android/ios).
- Modified: `docs/02-system-architecture.md` (TD-12, TD-13), `docs/03-data-architecture.md` (TD-14), `PROJECT_STATUS.md`.
- Deleted: template `app/lib/main.dart`, `app/test/widget_test.dart` (never committed).
- Dependencies (app): flutter_riverpod 3.3, go_router 17.5, freezed_annotation 3.1, json_annotation, firebase_core 5.1, firebase_auth 7.0, google_sign_in 7.2, cloud_firestore 7.1, firebase_app_check 0.5, firebase_analytics 13, firebase_crashlytics 6, drift 2.34, drift_flutter 0.3, meta, uuid 4.6, intl 0.20.2, connectivity_plus 7.3, cached_network_image 3.4. Dev: build_runner, freezed, json_serializable, drift_dev, mocktail. Functions: firebase-admin 13, firebase-functions 6; dev: typescript, eslint 9, typescript-eslint, vitest 3, @firebase/rules-unit-testing 4, firebase 11.

**Verification (all actually executed on 2026-11-04)**

| Command | Result |
|---|---|
| `dart format --set-exit-if-changed lib test` | ✅ 0 changes |
| `flutter analyze` | ✅ No issues |
| `flutter test` | ✅ 75 passed (HLC, LWW, Result, sync engine with 2 simulated devices, profile repo, preferences, redirect guard, design system in light/dark at 1×/2×, WCAG contrast, full app flows) |
| `npm run lint` / `typecheck` / `build` / `test` (functions) | ✅ all pass (2 unit tests) |
| `firebase emulators:exec … test:rules` | ✅ 12 rules tests passed |
| `flutter build apk --debug --flavor dev -t lib/main_dev.dart` | ✅ `app-dev-debug.apk` (after the Kotlin 2.3.0 / compilerOptions fixes) |
| Manual end to end on the Android emulator (Galaxy S23 AVD) + Auth/Firestore emulators | ✅ sign-in screen → emulator test sign-in → onboarding → Home ("Good evening, Test", 5-tab nav). `users/{uid}` arrived in Firestore with field clocks, accepted by the real rules. |

**Acceptance criteria:** AC1 ✅ · AC2 ✅ · AC3 ✅ (widget render tests in both themes at 2× text; *no pixel golden files*, see W3) · AC4 ✅ · AC5 ✅ · AC6 ✅ · AC7 ✅ · AC8 ✅ · AC9 ⛔ BLOCKED (B1).

**Bugs found and fixed during the phase** (caught before any commit, so no BUG tickets): `SyncEngine.flush()` returned before an in-flight push finished; `ErrorState` overflowed at 2× text; user-scoped providers threw during the sign-out transition.

**Warnings / known limitations**
- W1: Real Google/Apple sign-in is unverified until the Firebase projects exist (B1). `firebase_options_prod.dart` deliberately fails fast.
- W2: iOS was not built or run (Windows host; `SPIKE-29567026`). The iOS dev bundle id and the Apple capability are not configured yet.
- W3: Design-system tests are render/overflow/semantics tests, not pixel golden files (goldens differ by host OS; to add once CI is the reference renderer).
- W4: Fonts use the platform serif/sans; bundling Literata/Inter (OFL) needs your OK to download font files.
- W5: First sign-in on a second device can show onboarding again before the server profile arrives (it converges by LWW afterwards). Revisit with the Phase 4 initial-pull work.
- W6: The Firestore emulator JVM crashes inside the Claude Code sandbox on this machine and runs fine outside it. CI is unaffected.
- W7: Android SDK licenses are still unaccepted (B2) but didn't block the debug build. Release builds may need them.
- W8: The Kotlin daemon logs "could not close incremental caches" on Windows (project on D:, Gradle cache on C:). Harmless; the build falls back and succeeds.

**Remaining tasks:** resolve B1 (create Firebase projects, run `flutterfire configure`, SHA-1s, OAuth client), the iOS CI spike, a decision on font bundling, the Hardcover permission spike before Phase 3.

**Recommended next phase:** Phase 3 — Discovery (start with the provider layer behind `SPIKE-88083021`).

### 2026-11-04 — Phase 1: Architecture (COMPLETED)
- **Work:** Phase 1 deliverables (PRD, architecture, folder structure, Firestore and Drift schema, Dart models, integration architecture, navigation, dependencies, security and offline strategy, roadmap, API-restriction analysis). Approved by you with no changes.
- **Files created:** `docs/01-product-requirements.md`, `docs/02-system-architecture.md`, `docs/03-data-architecture.md`, `docs/04-integrations.md`, `docs/05-security-and-offline.md`, `docs/06-roadmap.md`, `PROJECT_STATUS.md`.
- **Files modified:** the same docs, to record approvals and add tracking IDs.
- **Tests executed:** none. This phase was documentation only, and no code exists.
- **External records:** Flowboard workspace `WKSP-59039244`, project `PRJ-94436488`: 8 Chronicle docs (00–07), 3 releases, 8 sprints (S0 completed), 8 epics, 25 stories, 2 spikes, dependency links.
- **Known problems:** none in the code. Third-party risks R1–R8 are listed in docs/06.
- **Remaining:** Phase 2, on hold until you say to start.

### 2026-11-04 — Governance adoption
- **Work:** adopted the `chapter-phase-guard` lifecycle. Restructured this tracker into the required sections A–E and mapped the skill's 13 generic phases onto the approved 8-phase roadmap.
- **Files modified:** `PROJECT_STATUS.md`. (`.claude/skills/chapter-phase-guard/SKILL.md` was added by you.)
- **Tests executed:** none (documentation only).

---

## Project tracking IDs (Flowboard / Chronicle)

Workspace **Chapter** `WKSP-59039244` · Project **Chapter App** `PRJ-94436488`.

| Item | IDs |
|---|---|
| Chronicle docs | 00 Master brief `DOC-90691931` (Chronicle only) · 01 `DOC-36659258` · 02 `DOC-95881978` · 03 `DOC-64935784` · 04 `DOC-94477985` · 05 `DOC-12011711` · 06 `DOC-64928677` · 07 Project Status `DOC-70718024` · 08 Phase 2 report `DOC-23098336` · 09 Phase 3 report `DOC-64497171` · 10 Phase 4 report `DOC-52039370` · 11 Phase 5 report `DOC-22015742` · 12 Phase 6 report `DOC-11433631` · 13 Phase 7 report `DOC-81505952` · 14 Phase 8 report `DOC-41775005` · 15 Issues & Bugs Register `DOC-15970246` |
| Phase 8 stories | Export and deletion `US-04422663` (DONE) · Release hardening `US-80940502` (backlog: blocked on B1 and B3) |
| Phase 7 stories (DONE) | Audible and Kindle `US-28320381` · CSV import `US-14073275` · Spotify `US-88150897` |
| Phase 6 stories (DONE) | Goals `US-98201131` · Insights `US-92210602` · Notes and ratings `US-22523306` · Carry-overs `US-06658059` |
| Phase 5 stories (DONE) | Timer `US-40867577` · Summary and history `US-45232030` · Focus mode `US-10916362` |
| Phase 4 stories (DONE) | Sync collections `US-28172966` · Add + duplicates `US-82936892` · Library `US-97438512` · Work/Edition progress `US-75781175` · Progress sheet `US-62202456` · Continue Reading `US-57758694` |
| Phase 3 stories | Providers `US-52329946` · Merge/identity `US-24121525` · Search `US-89913727` · Book/author/series `US-51229985` · Scanner `US-87648119` |
| Phase 2 stories | Scaffold `US-62742777` · Firebase setup `US-11492374` · Sign-in `US-81077474` · Design system `US-65026969` · Router shell `US-22505491` · Drift/sync skeleton `US-76698562` · Rules + CI `US-54762351` |

Bugs are logged as `BUG-` tickets with a root-cause analysis (RCA) once code exists.

## Git state

| | |
|---|---|
| Branch | `main` |
| Remote | `origin`: `MatrimPathak/chapter` (public) |
| Plan (agreed 2026-11-06) | Public repo `MatrimPathak/chapter`; no licence granted, all rights reserved; author `Matrim Pathak`, GitHub noreply email |
| Publishing | Granted by you on 2026-11-06 for the first publish only. Later changes need approval again. |

## Environment notes

- Toolchain found: Dart 3.11.5, Firebase CLI 15.16.0, Node 25.9.0. Flutter is installed (an upgrade is available). Functions will target the Node 22 runtime.
- Development is on Windows, so iOS builds need macOS CI (`SPIKE-29567026`).
