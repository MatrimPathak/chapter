# Chapter — Project Status

_Last updated: 2026-12-22 (editions on the series page: COMPLETED, in review on `claude/book-parts-details`; parts and collections on the book page: COMPLETED, in review on `claude/book-parts-details`; scanning another edition of a shelved book: COMPLETED, in review on `claude/scan-other-edition`; home screen widgets HW7 Goals widgets COMPLETED WITH WARNINGS, in review; HW4 COMPLETED WITH WARNINGS, in review; HW1, HW2 and HW3 COMPLETED, in review on Android, spec in docs/10; Library status on every book, and scans Chapter lacks can't be added: COMPLETED, PR MatrimPathak/chapter#43 open; books that collect other books, Find Me holding Shatter Me 4.5 and 5.5: COMPLETED WITH WARNINGS, in review, functions deployed; Chapter's catalogue for every reader: COMPLETED WITH WARNINGS, in review; library book shows Buy from a series: fixed, deployed and confirmed on the phone; series order: parts entered as main books, novellas counted in place, in review)_

This is Chapter's **central development tracker**. It is governed by the `chapter-phase-guard` skill (`.claude/skills/chapter-phase-guard/SKILL.md`): every phase gets a pre-phase and a post-phase update here, and all changes stay unstaged until you explicitly approve Git publishing. It is mirrored to Chronicle (`DOC-70718024`). The detailed specs live in `docs/` (canonical). There is deliberately no separate `CHAPTER.md`, to avoid duplicate trackers.

## Current state

| | |
|---|---|
| Last phase | **Chapter's catalogue, previews and cover colours: merged and deployed** as `fdc2d7a` (PR MatrimPathak/chapter#23, 2026-12-06): functions and the admin website on `chapter-reads-prod`. Before that: bug-fix round `4902a65` (PR #7, 2026-11-09). All 8 roadmap phases are complete. |
| Active phase | **Chapter's catalogue for every reader (2026-12-12): COMPLETED WITH WARNINGS, in review** on `claude/chapter-catalog-only-141985` from `main` at `a0a9a95`; functions deployed to production 2026-12-12 with your approval; Git publishing NOT GRANTED. Before that: **Skeletons that match what they stand in for (2026-12-11): COMPLETED, in review** on `claude/skeleton-loading-consistency-b70d59` from `main` at `c09edb4`. Before that: **Continue reading and Update progress redesign (2026-12-10): COMPLETED, in review (PR to `main`)** on `claude/continue-reading-redesign-e29b90` from `main` at `b342d32`. Before that: **Audiobook covers keep their shape, language names and illustrators in the admin (2026-12-10): COMPLETED WITH WARNINGS, in review** on `claude/busy-ellis-da6204` from `main` at `be68d96`. Before that: **Book page tidy-up, Use Chapter's catalogue, and ASIN and audiobook length (2026-12-07): in review** on `claude/book-details-redesign-4a68d3` from `main` at `28a70ba`. Before that: **The app's admin matches the website (2026-12-06): COMPLETED WITH WARNINGS, in review** on `claude/book-form-inconsistencies-ef4b6e` from `main` at `423ba73`. Before that: **Admin website Hosting target: in review** on `claude/admin-hosting-target` from `main` at `fdc2d7a`. Previously **Chapter's catalogue, previews and cover colours: merged as `fdc2d7a` and deployed 2026-12-06 (PR MatrimPathak/chapter#23)**, with `main` merged in (book subtitle #22 and admin website Dependabot #21 are on `main`). **Chapter's catalogue part 4, the book form (2026-12-05): COMPLETED WITH WARNINGS, in review**, on top of **Staging environment (2026-12-05): COMPLETED WITH WARNINGS, in review; BLOCKED on you creating the project**, on top of **Chapter's catalogue part 3, the open items (2026-12-05): COMPLETED WITH WARNINGS, in review**, on top of **Chapter's catalogue part 2, authors, series and editions (2026-12-05): COMPLETED WITH WARNINGS, in review**, on top of **Chapter's own catalogue (2026-12-05): COMPLETED WITH WARNINGS, in review** on `claude/isbn-conflict-admin-panel-cfa5fc` from `main` at `7c680af` (see the pre-phase record). **Dependabot alerts on `main` (2026-12-05): COMPLETED, in review**, committed onto this PR's branch (functions lock file only; not deployed). **Discover, wishlist and admin (2026-12-04): COMPLETED WITH WARNINGS, in review** on `claude/book-app-features-roadmap-778c05` from `main` at `71bcf12`. See the pre-phase record below. Previously: **Home reading features (2026-12-02): COMPLETED WITH WARNINGS, in review** on `claude/home-screen-reading-features-589203` from `main` at `37405c4`. Earlier: **two phases in review (2026-12-01, both COMPLETED WITH WARNINGS):** Hardcover reliability for scans and imports (branch `hardcover-budget-fix`) and Series progress loading (branch `series-progress-all`, stacked on it). Both from `main` at `b008660`; functions not deployed. Release is BLOCKED on owner items: docs/07 Also in review: Choose a cover, parts 1 and 2, on `cover-choice` (PR #15). Also in review: Add it yourself on `manual-add` (PR #17). Also on `main`: **Standalone admin website (2026-12-05): COMPLETED WITH WARNINGS, in review** on `claude/standalone-book-admin-site-e82aaf` from `main` at `71bcf12`. Previously: **Home reading features (2026-12-02): COMPLETED WITH WARNINGS, in review** on `claude/home-screen-reading-features-589203` from `main` at `37405c4`. Earlier: **two phases in review (2026-12-01, both COMPLETED WITH WARNINGS):** Hardcover reliability for scans and imports (branch `hardcover-budget-fix`) and Series progress loading (branch `series-progress-all`, stacked on it). Both from `main` at `b008660`; functions not deployed. Release is BLOCKED on owner items: docs/07 Also in review: Choose a cover, parts 1 and 2, on `cover-choice` (PR #15). Also in review: Add it yourself on `manual-add` (PR #17). |
| Last Spotify work | **Spotify card: artwork backdrop and more controls (2026-12-13): COMPLETED, in review (PR to `main`); the three functions deployed.** Before that: **Spotify card: track progress and instant play/pause (2026-12-13): COMPLETED, in review (same PR); `spotifyNowPlaying` deployed** on `claude/spotify-widget-progress-playback-f7f807`. Before that: **Spotify account linking (Tier B): COMPLETED WITH WARNINGS, in review.** Built and tested with fakes. Live testing waits on your Spotify Client ID and secret. See the pre-phase record below. |
| Git publishing authorization | Granted 2026-12-13 to commit and push `claude/spotify-widget-progress-playback-f7f807` (both Spotify card phases) and open a PR to `main` ("Push these changes and open a PR"). Merge NOT GRANTED. Earlier: Granted 2026-12-11 to commit and push the session screen and Spotify work into MatrimPathak/chapter#36 ("Push these changes", "Use this"). Merge NOT GRANTED. Earlier: Granted 2026-12-10 to commit and push `claude/continue-reading-redesign-e29b90` and open a PR to `main` ("Approved, open PR"). Merge NOT GRANTED. Earlier: Granted 2026-12-03 to commit and push `claude/home-screen-reading-features-589203` and open a ready-for-review PR to `main` ("Create PR"). Merge NOT GRANTED. Earlier: granted 2026-12-01 to commit and push `hardcover-budget-fix` and `series-progress-all` and open draft PRs ("Push the branches"). Merge and functions deploy NOT GRANTED. |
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
| 2 | Book discovery & search | 3 | COMPLETED WITH WARNINGS | Hardcover is primary and was verified live on production 2026-11-07 (W9, `BUG-06768893`), with Open Library then Google Books as fallbacks. Your Google Books key worked in a direct test but hasn't been seen through the app (W10). Discover tab and an in-app admin catalog (add, edit, merge, reports, stats) added 2026-12-04, in review; admin needs a functions deploy. |
| 3 | Personal library | 4 | COMPLETED WITH WARNINGS | Add (detail + scanner), statuses, favourite, remove (tombstone), Library tab with shelves, grid/list, sort, favourites filter and search. Author/genre/series filters and progress sort added in Phase 6. Wishlist (want to buy) with country store links added 2026-12-04, in review; Shelves now a segment inside Library. |
| 4 | Book & edition management | 4 | COMPLETED WITH WARNINGS | Owned editions, active-edition switch, overrides in the model. Override and calibration editing UI deferred (W18). |
| 5 | ISBN barcode scanning | 3 | COMPLETED WITH WARNINGS | Scan, validation, lookup and confirmation done. Physical-device test pending (W12). "Add to library" (owned by default) and duplicate detection added in Phase 4. |
| 6 | Reading progress | 4 | COMPLETED WITH WARNINGS | Append-only events, ProgressMapper (proportional, calibrated, unknown length), page/percent/time sheet, Mark as read at 100 %, honest finish estimate, Continue Reading on Home. |
| 7 | Reading sessions & focus timer | 5 | COMPLETED WITH WARNINGS | Durable timer, recovery, end alert, editable summary, history, Android DND. Verified on the Android emulator. iOS code is written but has never been compiled (W22). |
| 8 | Reading goals | 6 | COMPLETED | Year, month, custom; books, pages, minutes; history kept; progress computed, never stored. |
| 9 | Reading calendar & insights | 6 | COMPLETED WITH WARNINGS | StatsEngine with thresholds, calendar, bars, rankings, neutral streaks. Unprofiled on large histories (W31). |
| 10 | Author & series management | 3 (pages), 6 (organization) | IN PROGRESS | Author and series pages done (Phase 3). Series entities come from Hardcover, connected in production since 2026-11-07. Library can filter by author and series (Phase 6). Series numbers shown as a cover badge and "Series #N" text (2026-12-04, in review). |
| 11 | Personal notes & ratings | 6 | COMPLETED WITH WARNINGS | Notes with page anchors and conflict copies; half-star rating and review. |
| 12 | Audible integration | 7 | COMPLETED WITH WARNINGS | Manual only, because there is no public API: audiobook edition, time progress, listening labels, store link. Goodreads, StoryGraph and Kindle clippings imports are also in this phase; none tested with real export files (W35). |
| 13 | Spotify integration | 7 | COMPLETED WITH WARNINGS | Search links, plus Web API account linking (Tier B). Tier B is deployed; linking and now playing are confirmed with a real account through the local emulators, production linking is untested (see "Spotify account linking" pre-phase record). |
| 14 | Offline synchronization | 2 (core) → 8 | COMPLETED WITH WARNINGS | Soak-tested across three simulated devices in Phase 8. Phase 2 core done (outbox, HLC, per-field LWW, SyncEngine, Firestore transaction push). Phase 4 adds collection pull with persisted cursors, atomic multi-document batches and append-only creates. |
| 15 | Profile & settings | 2 (prefs), 8 (export/deletion) | COMPLETED WITH WARNINGS | Export and deletion done in Phase 8. Phase 2 part done: identity, theme, consents, sync status, sign-out. Export and deletion in Phase 8. |
| 16 | Home screen widgets | follow-up to 5, 6 | IN PROGRESS | Continue reading, Continue reading card (Home's card) and Shelf widgets, live session timer acting in place, iOS widgets and Live Activity. Spec: [docs/10](docs/10-home-screen-widgets.md). HW1 (foundation), HW2 (Android Continue reading and the card) and HW3 (Android Shelf) completed and in review; HW4 (timer in place, Android) completed with warnings, in review; HW7 (Android Goals widgets) completed with warnings, in review; HW5–HW6 (iOS) planned. |

Open blockers and spikes: **B3 store accounts, release key and App Check registration** (yours; docs/07) · Hardcover production-use permission `SPIKE-88083021` (token is set and Hardcover is live; written permission or a documented terms position is still open before public release) · iOS build pipeline `SPIKE-29567026` · B1 Firebase projects · B2 Android licenses.

## D. Technical decisions

| # | Date | Area | Decision | Ref |
|---|---|---|---|---|
| TD-1 | 2026-11-04 | Metadata / Firebase | Providers implemented in Cloud Functions (TypeScript); Blaze plan accepted; secrets in Secret Manager | docs/02 D1 |
| TD-2 | 2026-11-04 | Auth | Android + iOS for v1; Sign in with Apple on iOS (App Store 4.8) | docs/01 §8 |
| TD-3 | 2026-11-04, changed 2026-11-10 and 2026-12-04 | Navigation | Home · Library · Discover · Reading · Profile, with Search as a top-bar icon on every tab. Shelves moved into Library as a Books / Shelves segment (2026-12-04, your decision) | docs/02 §6 |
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
| TD-59 | 2026-12-04 | Wishlist | "Wishlist" means want to buy, separate from Want to Read. A wishlist-only book is a library entry with status `none` + `isWishlist`, hidden from Library, Home and stats; no new collection or sync path | docs/03 §12 |
| TD-60 | 2026-12-04 | Store links | Buy opens each store's public search for the ISBN (else title + author), no affiliate tags or prices. Stores picked by `storeCountry`, else the phone region; India: Amazon.in, Flipkart, Bookswagon, Crossword; fallback Amazon.com + AbeBooks | bookstores.dart |
| TD-61 | 2026-12-04 | Admin / catalog | Admin is in-app behind the Firebase `admin` custom claim (set by `functions/scripts/set-admin.mjs`), and every admin callable checks it. Admin edits are stored in `catalog_overrides` and applied after every provider merge (provenance `chapter`), so refreshes can't undo them. Merging keeps the duplicate as `mergedInto` and repoints its ISBNs and provider ids | docs/03 §2.1, §12 |
| TD-63 | 2026-12-04 | Design system | Loading shows skeletons, not spinners: `LoadingState` is now skeleton book rows (still announced as "Loading"), plus `SkeletonCardRow`, `SkeletonCoverRow`, `SkeletonCoverGrid`, `SkeletonBookTile`. One shared gentle pulse (`SkeletonPulse`), still when the system asks for reduced motion and in tests (`test/flutter_test_config.dart`). Home, Discover, Reading, Shelves and the scanner's lookup use them instead of flashing an empty state. Spinners stay only inside buttons, where they show an action in progress | states.dart |
| TD-64 | 2026-12-04 | Catalog cache | (Cause superseded by TD-66; the caching changes stay.) Catalog calls share a per-user budget of 60 a minute (`detail`). Home and Discover load every series in the library, so a cold start could use it up, and the series retry made it worse; a book page opened then got `resource-exhausted` and showed "Something went wrong". Now a series fetched in the last 12 hours is reused without a call, a saved copy is served on `resource-exhausted` as it already was offline, and the book page says "Couldn't reach the book catalog" for offline/busy. The cause is inferred (not reproduced on the phone afterwards; there is no server log access here) | catalog_repository_impl.dart |
| TD-65 | 2026-12-04 | Discover | Discover is built from your own reading. Seed books: up to 2 being read (newest first), then finished books you liked (taste weight as TD-58, plus a boost for the last 60 days), rotated daily among the best 6, one per series, never a book rated 2 or less. Each seed gets a row of Hardcover's `cached_similar_book_ids` (callable `catalogSimilar`, cached 7 days on the server and 2 days on the phone; not cached when Hardcover is busy), else that book's author's books. Themes: Hardcover tropes and genres of the seed books (moods left out, they don't name a kind of book) plus genres saved on your read/reading books, needing a weight of at least 2, broad genres and catalogue subject headings dropped; each gets a `subject` search (Hardcover `genres,tags,moods`; Open Library `subject`; Google `subject:`). No book shows twice on the page; books you own and the seed's own series are left out | discover_taste.dart, hardcover.ts |
| TD-66 | 2026-12-04 | App Check | Root cause of "Something went wrong" on book pages (replaces TD-64's guess): release builds installed by hand ask Play Integrity for an App Check token, and Play Integrity only vouches for Play Store installs, so once the token left by a debug run expires (about an hour) every catalog call is refused and the book page showed the generic error. Seen on the Samsung: the failure at 22:39 came with a Play Integrity call in the device log; the same book opened in a debug build. Fix: hand-installed test builds pass `--dart-define=APP_CHECK_DEBUG=true` and use the device's registered debug token; store builds keep Play Integrity. Catalog screens (book, author, series, scanner) name each known failure (`catalogErrorMessage`), with a new message when the server refuses the app; release builds log the failing callable's error code (no book data) | bootstrap.dart, catalog_error.dart |
| TD-62 | 2026-12-04 | Home | Recommended for you shows up to 5 picks (same scoring as TD-58) as a swipeable row; the order rotates by day so the first card changes daily. Continue your series uses the same row (up to 5 series) | recommendation.dart |
| TD-11 | 2026-11-04 | Process | Tracked in Flowboard/Chronicle; `docs/` canonical; lifecycle governed by `chapter-phase-guard`; no Git staging or publishing without explicit approval | this file |
| TD-67 | 2026-12-05 | Admin website | The catalog admin tools also run as a standalone website in `admin-web/` (Vite + TypeScript + Firebase JS SDK, no UI framework), served by Firebase Hosting. It has no backend: it calls the same callables as the app's Admin page, which check the `admin` claim; the site's own gate only decides what to show. App Check uses reCAPTCHA Enterprise on the web; emulator mode skips it. Strings are only ever inserted as text nodes, and covers load only over https | admin-web/, firebase.json |
| TD-68 | 2026-12-05 | Catalog | Chapter's own catalogue is a separate pair of collections, `chapter_works` and `chapter_isbn`, with its own ISBN uniqueness; the provider catalog (`catalog_works`, `catalog_isbn`) is left exactly as it is. Admin-only until a switch-over phase points readers at it; the books added before stay in the provider catalog. Reason: you're building your own database to replace the Hardcover API eventually, and adding a book whose ISBN Hardcover had cached was refused as a duplicate. | docs/03 §2.1, §13 |
| TD-69 | 2026-12-05 | Catalog | Chapter's catalogue keeps authors (`chapter_authors`) and series (`chapter_series`) as their own records, linked from books by id and by an exact (accent- and case-blind) name match when a name is typed; an author's books and a series' books are queried from the books (`authorIds`, `seriesIds`), not stored twice. Editions are managed one by one, and the ISBN index follows them. Reason: author pages, series pages, genre pills and multiple editions need the same data the app reads from the provider catalog, kept consistent by construction. | docs/03 §2.1, §13 |
| TD-70 | 2026-12-05 | Catalog | In Chapter's catalogue, names are not unique: authors and series are identified by id, and a typed name that matches several is refused with the choices rather than guessed. Narrators, illustrators and translators are plain names on each edition, not linked records. Deleting is permanent and refused for an author or series a book still names. The app's in-app Add a book writes to this catalogue. Reason: the open items left by part 2. | docs/03 §13 |
| TD-71 | 2026-12-05 | Release | A staging Firebase project, `chapter-reads-staging` (alias `staging`), mirrors production; every change is deployed and tried there before production and the merge. The admin website's Hosting build takes its settings from the project being deployed to and refuses others or empty settings; the app has a `staging` flavor (Android `com.chapterreads.chapter.staging`, no telemetry) whose options stop start-up until filled in. Reason: a test environment before deploying and merging. | docs/08-staging.md |
| TD-72 | 2026-12-05 | Data | Descriptions and bios in Chapter's catalogue are stored as a checked rich-text document (`descriptionRich`, `bioRich`: paragraph, two heading levels, quote, bulleted and numbered lists whose items are `{content}` objects because Firestore can't hold a list inside a list, rule, line break; bold, italic, underline, strikethrough, https/mailto links; alignment), never HTML, with the plain text derived into `description`/`bio`. Tags split into `tropes` and `moods`. Editions carry their own title, subtitle and description, and a new book can be added with several (`editions[]`). Reason: a rich-text editor without an HTML sanitizer dependency (refused), so nothing unchecked is ever stored or shown. | docs/03-data-architecture.md |
| TD-73 | 2026-12-07 | Release | Merging a change to the admin website deploys it to production: a GitHub workflow checks it, builds it and deploys Hosting only. An exception to TD-71; functions and rules stay manual. GitHub signs in without a stored key (Workload Identity Federation, limited to that workflow on `main`) as a service account with only Firebase Hosting Admin. Reason: the owner's request; the site is small, quick to check and easy to roll back. | docs/09-admin-web-deploy.md |
| TD-74 | 2026-12-07 | Catalog | An admin can use Chapter's own catalogue in their own app, with the existing one as fallback and a notice on books Chapter doesn't have. The setting is per admin and kept on the server (`admin_settings`), and the server applies it only with the `admin` claim, so readers can't reach the catalogue and no rules change is needed. A book already on the shelves from the existing catalogue isn't swapped for Chapter's copy. Reason: the owner's choice (2026-12-07): only their account, fall back with a warning. **Superseded by TD-77 (2026-12-12).** | docs/03 §13 |
| TD-75 | 2026-12-10 | Progress | Each edition read in a read-through keeps its own position (its newest progress event), and the book's progress is the **furthest** of them, ties to the newest; before, it was simply the newest event in any edition. Saving progress in an edition makes it the active one, in the same write. A session starts from its edition's own position, or the furthest one if it's new to that edition. An edition removed with Remove edition (its `owned` set to false after it was added, told apart by the field clocks) no longer counts unless it's the one being read; its events stay. No schema, rules or sync change: events already carry `editionId`. Reason: your Continue reading design (2026-12-10): independent editions, the furthest shown everywhere. | docs/03 §4 |
| TD-76 | 2026-12-12 | Stats | Pages read are counted per read-through and edition, each from its own high-water mark, so pages read in one edition count even while another edition of the same book is further along. Pages read in two print editions of the same book both count. Reason: TD-75 made editions independent; a shared mark hid your pages from page goals. | stats_engine.dart |
| TD-77 | 2026-12-12 | Catalog | Chapter's own catalogue is every reader's only catalogue; the admin switch (TD-74) is removed. Book pages, series, authors, covers and shelves read only `chapter_*`. The providers (Hardcover) only find books: Search, Discover's lists, and an ISBN scan after a miss in Chapter's catalogue; a book only they have opens read-only (no library or wishlist). A shelf book saved under the existing catalogue's id keeps that id and is matched to Chapter's from its saved copy (Chapter id, then title+author, then ISBN), never by a provider call. Shelf books Chapter lacks (and books once added by hand) are hidden everywhere, their data kept, until an admin adds them. "Add it yourself" is removed. Imports match Chapter's books only. Reason: the owner's decisions (2026-12-12), with scans Chapter-first then the providers (owner, 2026-12-12, during the phase). | docs/03 §14 |
| TD-78 | 2026-12-13 | Catalog | A book can collect other books (`contains`, ids, set on the collection: Find Me holds Shadow Me and Reveal Me). Readers get the reverse on series entries (`collectedIn`), computed per series page with one `array-contains-any` query rather than stored on the collected books, so it is never stale. In series progress the reader's copy of a collection stands for each collected book in its own place; it is not a segment of its own. Different from parts (one book also sold split): collected books keep their own numbers. |
| TD-79 | 2026-12-18 | Data | Signed-in readers can read `chapter_works` directly (rules; still no client writes; `chapter_authors`, `chapter_series`, `chapter_isbn` stay closed), so Prologue, which has no App Check for the reader callables, can use Chapter's catalogue. Same rule as the shared-backend work. |
| TD-80 | 2026-12-18 | Catalog | An audio edition can list Google Drive file ids (`driveFileIds`, in playing order, at most 300), pasted as "Anyone with the link" share links in the admin website. Prologue streams them. Stored on the edition, so any signed-in reader can read them (owner's decision, 2026-12-18). Dropped from every other format. |

## Editions on the series page (phase record)

- **Request (2026-12-22):** on the admin website's Series page, show each book's available editions; hovering one shows a small card with its cover, title, ISBN/ASIN and edition. Show the same in the phone preview and in the app, as chips.
- **Phase:** Phase 10 follow-up (series pages). **Status: COMPLETED**, in review on `claude/book-parts-details` (same branch as the parts and collections phase below).
- **Acceptance criteria:** AC1 the series page's data carries each book's editions (format, title, ISBN-13/10, ASIN, cover, date); AC2 the admin Series page shows a chip per edition under each book, and hovering or focusing a chip shows its cover, title, ISBN or ASIN and format; AC3 the phone preview shows the same chips; AC4 the app's series screen shows the chips, and tapping one shows the same details; AC5 functions, admin and app tests, analyze and format pass.
- **Built:** functions `chapterCatalog/service.ts` `SeriesEntry.editions` (`EditionSummary`: id, format, title (its own, else the book's), ISBN-13/10, ASIN, cover (its own, else the book's), date, language), so `chapterGet` (admin) and `catalogGetSeries` (readers, through `reader.ts` `ownSeries`) both carry them; `catalog/types.ts` `CatalogSeries` entries `editions?`. Admin website: new `views/editionChips.ts` (`editionChips`, `editionChipLabel` "Hardcover · 2011", `editionCodes` ISBN-13 else ISBN-10, then ASIN); the Series page's "Books in order" rows show the chips, each with a CSS hover and keyboard-focus card (`role="tooltip"`, `aria-describedby`); the phone preview's series cards show them as the app's pills with the same card; "No editions yet" on the page, nothing in the preview. App: `SeriesEdition` model on `SeriesEntry.editions`; the series screen's book cards show a `ChapterPill` per edition; tapping one opens a sheet with the cover, title, format, ISBN or ASIN (selectable) and date. New strings `seriesEditions`, `seriesEditionIsbn`, `seriesEditionAsin`.
- **Files created:** `admin-web/src/views/editionChips.ts`, `admin-web/src/views/editionChips.test.ts`, `app/test/features/catalog/series_screen_editions_test.dart`. **Modified:** `functions/src/chapterCatalog/service.ts`, `functions/src/chapterCatalog/service.test.ts`, `functions/src/catalog/types.ts`, `admin-web/src/types.ts`, `admin-web/src/styles.css`, `admin-web/src/views/chapterPeople.ts`, `admin-web/src/views/peoplePreview.ts`, `app/lib/features/catalog/domain/catalog_models.dart`, `app/lib/features/catalog/presentation/series_screen.dart`, `app/lib/l10n/app_en.arb`, this file. Generated files regenerated (not tracked). No dependency, rules or index change.
- **Verification:** functions `npm test` 317 passed (one test extended), lint and prettier clean; admin `tsc`, lint, prettier clean, `vitest` 179 passed (3 new), `npm run build` passed; the chips and both hover cards checked in the browser on a scratch page built from the real module and stylesheet (sample data, no network, so covers showed their placeholder). App `flutter analyze` no issues, `dart format --set-exit-if-changed` clean, catalog tests 113 passed (3 new), full `flutter test` 1081 passed, 24 skipped.
- **Deployed (your approval, "Deploy them", 2026-12-22):** `firebase deploy --only functions:chapterGet,functions:catalogGetSeries --project prod` from this uncommitted branch (no `.secret.local` in the worktree; predeploy lint and build passed). Revisions `cataloggetseries-00022-xik` and `chapterget-00013-ved` ready; no warnings or errors logged in the first 10 minutes. **Warning:** production runs this branch's code before it's merged.
- **Admin website deployed (your approval, "Deploy the website", 2026-12-22):** `firebase deploy --only hosting:admin --project prod` from this uncommitted branch; release complete at https://chapter-admin.web.app. The live bundle and stylesheet contain the chips and hover cards (checked by fetching them). The live Series page was not opened: this browser isn't signed in to the admin site. **Warning:** the next admin-website deploy from `main` (any merge, TD-73) removes the chips until this branch is merged.
- **Fix after the deploy (your report, "why is the aspect ratio so weird", 2026-12-22):** an audiobook's square cover in the admin hover card had no fixed height and the card (a flex row) stretched it to its own height, a tall thin strip. The card no longer stretches its children (`align-items: flex-start`) and its cover is now the 64 px size (square for audio, 64×96 for print). The app's edition sheet drew audio art at a book's 2:3 shape; it's now square for audio editions (`BookCover.square`). Checked in the browser on the scratch page; admin 179 passed, app analyze clean, catalog tests 113 passed. **Live (your approval, "Deploy and install", 2026-12-22):** admin website redeployed with `firebase deploy --only hosting:admin --project prod` (the live stylesheet has the fix); prod release APK from this branch installed on the Galaxy S23 at 21:08 IST, data kept.
- **Owner check (2026-12-22):** you checked the chips after the fix: "Looks right".
- **Known limitations:** (1) I didn't look at the live Series page or the phone myself (browser not signed in; phone locked); you did. (2) Phones have no hover, so the app shows the details on tap. (3) Not checked on the live admin website or the phone.
- **Phone (your request, "Also install the changes on the phone", 2026-12-22):** prod release APK (`APP_CHECK_DEBUG=true`, Google client id) from this branch installed over the app on the Galaxy S23 with `adb install -r` at 20:55 IST, data kept. Not checked on the phone after the deploy: it was locked.
- **Chronicle:** story `US-07127744` (UNDER_REVIEW) under epic `EPIC-43485509`, Sprint 22 `SPR-50045930`. No new bugs.
- **Git publishing authorization:** commit and push to `claude/book-parts-details` GRANTED ("Any changes you made please push it to guthub", 2026-12-28). Merge NOT GRANTED.

## Parts and collections on the book page (phase record)

- **Request (2026-12-19):** Bound and Unbound holds two books, Bound and Unbound, each with its own audiobook. A book made of several books or parts should show them in the book details, in Chapter and in Prologue. Prologue also listed Alchemised, which isn't on your shelf.
- **Phase:** Phase 10 follow-up (book page), with Prologue P42 alongside. **Status: COMPLETED**, in review on `claude/book-parts-details` from `main` at `49143d3`. Working tree clean at start; nothing staged.
- **Acceptance criteria:** AC1 a collection's book page lists the books it holds and opens each; AC2 a book held in a collection says so and opens the collection; AC3 a book on its own shows neither; AC4 Prologue's book details show parts, contents and collections; AC5 functions and app tests, analyze and format pass.
- **Built:** functions `chapterCatalog/reader.ts` `withVersions` now also adds `contained` (the books a collection holds, in order) and `collectedIn` (the collections holding the book, at most 20, from `booksContaining`) as `BookVersion` lists beside `single`/`parts`; `catalog/types.ts` `CatalogWork.contained`/`collectedIn` (never saved). App: `CatalogWork.contained`/`collectedIn`; the book page shows, like **In this series**, a row of book cards: **In this book** on a collection (each held book's cover, title, "1 of 2" and your library badge; key `book-contained`) and **Also in** on a held book (the collections, labelled "Collection"; key `book-collected-in`). Each card opens its book. A first version with text links was replaced at your request (2026-12-19). New strings `bookInThisBook`, `bookAlsoIn`, `bookOneOf`, `bookCollection`. Split volumes keep the existing "Also published in N parts" / "Part N of M" link.
- **Prologue (its branch):** streams only books on your shelf, plus books owned through Chapter's links (a shelf part's whole book via `partOfIds`, a shelf collection's books via `contains`); book details show Part of, Also in parts, Contains and Also in rows.
- **Files modified:** `functions/src/chapterCatalog/reader.ts`, `functions/src/chapterCatalog/reader.test.ts`, `functions/src/catalog/types.ts`, `app/lib/features/catalog/domain/catalog_models.dart`, `app/lib/features/catalog/presentation/book_detail_screen.dart`, `app/lib/l10n/app_en.arb`, `app/test/features/catalog/book_page_sections_test.dart`, this file. Generated files regenerated (not tracked). No files created or deleted; no dependency, rules or index change.
- **Verification:** functions `tsc`, lint, prettier clean, `npm test` 317 passed (1 new), `npm run build` passed; app `flutter analyze` no issues, `dart format --set-exit-if-changed` clean, full `flutter test` 1078 passed, 24 skipped (3 new; rerun after the card rows). Prologue installed on your Samsung: its saved Chapter data has the right links for Bound and Unbound, Find Me, Unite Me, A Storm of Swords and A Dance with Dragons. The Chapter app's new links were not checked on the phone: they need `catalogGetWork` deployed and a new build.
- **Known limitations:** (1) the app shows the new links only in a new build. (2) `BUG-94793302`: your old shelf copies of A Dance with Dragons' two parts ("Part 1: Dreams and Dust", "Part 2 After The Feast") don't match Chapter's titles, so Prologue hides A Dance with Dragons. (3) Prologue can't record listening to Chapter for a book you own only through a part or collection (it isn't on the shelf itself); the position stays on the phone.
- **Deployed (your approval, "Deploy it", 2026-12-19):** `firebase deploy --only functions:catalogGetWork --project prod` from this uncommitted branch (no `.secret.local` in the worktree; predeploy lint and build passed). Revision `cataloggetwork-00021-viz` ready, no warnings or errors logged. **Warning:** production runs this branch's code before it's merged.
- **Phone (your approval, "Install it", 2026-12-19):** prod release APK (`APP_CHECK_DEBUG=true`, Google client id) from this branch installed over the app on the Galaxy S23 with `adb install -r` at 23:46 IST, data and token kept; again with the card rows at 23:51 IST. You checked Bound and Unbound's page on the phone: "Looks right" (2026-12-19).
- **Chronicle:** Sprint 22 `SPR-50045930`; epic `EPIC-43485509` and story `US-01113995` (UNDER_REVIEW); bugs `BUG-18642707` (DONE) and `BUG-94793302` (BACKLOG). Open: the report doc and the doc 07 and doc 15 mirrors are not updated yet.
- **Git publishing authorization:** commit and push to `claude/book-parts-details` GRANTED ("Any changes you made please push it to guthub", 2026-12-28). Merge NOT GRANTED.

## Audiobooks streamed from Google Drive, linked in the admin website (phase record)

- **Request (2026-12-18):** keep audiobook files in Google Drive and link each to a Chapter book in the admin website, so Prologue can stream them (and download them for offline listening).
- **Built (TD-79, TD-80):** `driveFileIds` on `ChapterEdition` (functions `store.ts`; validated in `callables.ts` with `drive.ts`; cleaned, de-duplicated and dropped from non-audio formats in `service.ts`). Admin website: a **Google Drive files** box on audio editions (one share link per line; `driveFileId` reads `/file/d/<id>`, `open?id=`, `uc?id=` and `drive.usercontent.google.com` links; a folder link or other site is refused with the line number), and "Streams from N Drive files" on the edition line. Rules: `chapter_works` readable when signed in. Prologue's side is phase P41 on its branch `claude/prologue-drive-streaming-linking-c3534e`.
- **Tests:** functions `service.test.ts` (kept in order once each; cleared with `[]`; dropped from paperback and ebook; bad ids refused), rules test (signed-in read, no writes, signed-out denied); admin website `chapterForms.test.ts` (link forms, per-line errors, sent only when changed).
- **Verification:** functions lint, build, `npm test` 314 passed, rules tests 81 passed on the emulator; admin website tests 175 passed, `tsc`, ESLint and Prettier clean.
- **Deployed (your request, 2026-12-18):** functions `chapterUpsertBook` and `chapterSaveEdition`, and the admin website by hand (`firebase deploy --only hosting:admin`; the live page has the Google Drive files box). Rules not deployed: production already had the same `chapter_works` read rule (released 2026-12-14). Until this branch is merged, the next admin-website deploy from `main` (TD-73) removes the Drive box; saved links stay. Prologue on your Samsung synced against production with no error.
- **Status: COMPLETED**, in review on `claude/prologue-drive-streaming-linking-e2eeea` from `main` at `51012ad`; committed and pull request opened at your request (2026-12-18).

## Scanning another edition of a book already on the shelves (bug fix record)

- **Report (your request, 2026-12-18):** with the paperback on your shelves, scanning the hardcover said "In your library" and offered nothing to add. You asked for the add sheet instead. Then, on the phone, Add to library worked but the hardcover didn't appear under Your editions.
- **Root cause 1 (`BUG-77966931`):** the scan sheet decided "In your library" from the library entry alone. The entry is per book, not per edition, so owning any copy hid Add.
- **Fix 1:** `scan_screen.dart` compares the scanned edition (its ISBN-13, the catalogue edition id, or `isbn-<ISBN>`) with your copies of the book. Another edition shows "Another edition is in your library · <status>" (key `scan-other-edition`, new string `scanOtherEditionInLibrary`), offers Add to library for exactly that edition and hides Wishlist. A book with no edition on record still counts as this one. Adding joins the existing entry under the shelf's id.
- **Root cause 2 (`BUG-17233670`):** the new copy took its `workId` from the catalogue edition (Chapter's id), but your shelf knows that book by an older id (a shelf alias). `watchEditions` filters by `workId`, so the copy was saved but never listed. `setOwned` never rewrote `workId`, so adding again couldn't repair it.
- **Fix 2:** `showAddToLibrarySheet` files the copy under the book it joins. `setOwned` moves a copy filed under another id to this one, which repairs the copy your first tap saved.
- **As before:** adding a second copy makes it the edition you're reading ("Already in your library. This edition is now the one you're reading.").
- **Tests:** `scan_flow_test`: another edition can be added (and is saved, owned); the same edition says In your library; a copy added to a book shelved under an older id is listed with it, including a misfiled earlier copy (fails without fix 2).
- **Verification:** `flutter analyze` no issues; full `flutter test` 1075 passed, 24 skipped (on this branch, from `main`); installed on your Samsung and confirmed by you (the hardcover shows under Your editions).
- **Status: COMPLETED**, in review on `claude/scan-other-edition` from `main` at `9ffb0cd`. Chronicle epic `EPIC-97946150`.
- **Git:** you asked to create PRs for both apps (2026-12-18). This PR carries only this fix; the other uncommitted work in your main checkout (reading sessions, Prologue bridge, `chapter_works` rules on `chapter/allow-chapter-works-read`) is left as it was. Merge NOT GRANTED.

## Books that collect other books: Find Me holds 4.5 and 5.5 (pre-phase record)

- **Phase:** Phase 10 follow-up (series progress) with a catalogue field. **Status: COMPLETED WITH WARNINGS, in review (not committed); functions deployed 2026-12-13** on `claude/series-progress-multi-novella-d79e3d` from `main` at `368cba6`. Working tree clean at start; nothing staged.
- **Problem (your question, 2026-12-13):** Shatter Me's *Find Me* is one book holding two novellas, *Shadow Me* (4.5) and *Reveal Me* (5.5). The catalogue has no way to say one book contains others. Series progress matches a shelf copy by its id, or by a whole series number, so a reader with *Find Me* sees both novella segments as not in the library.
- **Objective (your go-ahead, "Yes, build it", 2026-12-13):** an admin can say which books a book contains; a reader's copy of the collection then fills each contained book's segment in its own place on the series bar.
- **Scope:** functions (`chapterCatalog`: store, service, callables, reader; `catalog/types.ts`), admin website book page (a "Contains" section), the app's admin book screen (same section), app series progress (`SeriesEntry.collectedIn`, `SeriesProgress.from`). No Firestore rules change: books stay admin-written and reader access goes through functions.
- **Acceptance criteria:** AC1 an admin can add and remove the books a book contains on the website and in the app's admin; a book can't contain itself, a missing book or more than 20; AC2 a series' entries carry the Chapter ids of the books that collect them (`collectedIn`); AC3 with the collection on the shelf, each contained segment shows its state (read, in the library), in its own place; AC4 a collection being read fills its contained books in turn by its progress; AC5 the reader's own copy of a novella still wins when it is further along; AC6 a collection that is itself numbered in the series isn't also a segment of its own; AC7 analyze, format, functions and admin tests pass.
- **Dependencies:** Chapter's catalogue (TD-77); shelf aliases (`shelfAliasesProvider`) for shelf copies kept under another id.
- **Risks:** one extra Firestore query per series page (`array-contains-any` on `contains`, in groups of 30); functions must be deployed before the app sees `collectedIn`; the data for Find Me must be entered by an admin.
- **Implementation (TD-78):** a book stores `contains`, the ids of the books it collects (each once, at most 20; not itself, not a missing book, not one that collects books itself, and not when it is itself collected). `chapterGet` for a book returns `contained` (summaries; a deleted book is skipped). Series pages give every entry `collectedIn`, the books that collect it, from one `booksContaining` query (`array-contains-any`, groups of 30; single-field index, no new composite index). The reader's series pass it through to the app. Admin website and the app's admin both have a **Contains** section on a book (not on a part): list, add from search (not the book itself or one already listed), remove after confirming. In the app, `SeriesEntry.collectedIn`; `SeriesProgress.from` takes `aliases` and treats the reader's copy of a collection as a copy of each book it collects: read or in the library as the copy is; being read, its books in this series fill in turn by its progress (the first being read when progress is unknown); the furthest copy wins, so the reader's own novella still counts; a collection numbered in the series itself is left off the bar. Home watches the shelf aliases only when a loaded series has a collected book (see Known limitations).
- **Files modified:** `functions/src/chapterCatalog/{store,firestoreStore,service,callables}.ts`, `functions/src/catalog/types.ts`, tests `functions/src/chapterCatalog/{service,reader}.test.ts`, `functions/test/integration/chapterStore.test.ts`; `admin-web/src/{api,types}.ts`, `admin-web/src/views/chapterBook.ts`, test `admin-web/src/views/chapterViews.test.ts`; `app/lib/features/admin/{data/admin_repository,domain/chapter_catalogue,presentation/chapter_book_screens,presentation/chapter_widgets}.dart`, `app/lib/features/catalog/domain/catalog_models.dart`, `app/lib/features/catalog/presentation/series_screen.dart`, `app/lib/features/series_progress/{domain/series_progress,presentation/series_progress_section}.dart`, `app/lib/l10n/app_en.arb`, tests `app/test/features/series_progress/{series_progress_test,series_progress_flow_test}.dart`, `app/test/features/admin/chapter_screens_test.dart`; this file. No files created or deleted; no dependency, rules or index change.
- **Verification:** app `flutter analyze` no issues, `dart format --set-exit-if-changed` clean, full `flutter test` 1016 passed, 24 skipped (7 new: 6 series progress rules, 1 Home flow with the collection under another shelf id; 1 admin widget test). Functions: `tsc`, lint, prettier clean; `npm test` 311 passed (8 new); `npm run build` passed; on a separate Firestore emulator (port 8187, so your running emulator wasn't touched) the chapter store integration tests 13 passed (1 new, the `array-contains-any` query) and the rules tests 80 passed. The Auth emulator suites (deleteAccount, spotifyStore) weren't run: their port is held by your emulator; this change doesn't touch them. Admin website: lint, prettier, `tsc` clean; vitest 172 passed (1 new); build passed. AC1-AC7 met by these tests. Not checked on the phone or against production.
- **Found and fixed during verification:** with Home always watching `shelfAliasesProvider`, the account-deletion test failed (Riverpod "setState during build" while Profile rebuilt as the local data was wiped); it passes on `main`. Home now watches the aliases only when a series has a collected book, and the test passes again.
- **Known limitations:** (1) a reader with a collection on Home may still hit that Riverpod report while deleting their account (debug builds report it; the same already applies on Discover, which always watches the aliases). (2) Fixed at your request (2026-12-13): the series page's book cards now show Read or Reading for a book the reader has only inside a collection, as far as the progress has reached (`markOf` in `series_screen.dart`; a book's own copy wins); 3 widget tests in `test/features/catalog/series_screen_collections_test.dart`; catalog and series progress tests 177 passed, analyze clean. Still open: a collection read across two series splits its progress over this series' books only. (3) A collection being read fills only its books in this series; one also holding books of another series splits its progress across this series' books only. (4) Nothing changes until the functions are deployed and an admin enters Find Me's two books.
- **Deploy (your approval, "Yes, deploy", 2026-12-13):** `firebase deploy --only functions:chapterGet,functions:chapterUpsertBook,functions:catalogGetSeries --project prod` from this uncommitted branch (predeploy lint and build passed; no `.secret.local` in the worktree). All three updated in asia-south1; the new revisions started with no errors. **Warning:** production runs this branch's catalogue code before it's merged. The admin website's Contains section isn't live until the website deploys (CI on merge, TD-73), and the app's admin has it only in a new build.
- **Phone (your approval, "Yes, install it", 2026-12-13):** prod release APK (`APP_CHECK_DEBUG=true`, Google client id) from this branch installed over the app on the Galaxy S23 with `adb install -r` at 18:07 IST, keeping its data and App Check token. Find Me's Contains not yet set; Shatter Me not yet checked on the phone.
- **Phone, again (your approval, "Yes, install it", 2026-12-13):** prod release APK with the series page card fix installed over the app on the Galaxy S23 with `adb install -r` at 18:25 IST, data and token kept.
- **"In Find Me" on series pages (your request, 2026-12-13):** series entries now carry `collectedInTitles` beside `collectedIn` (`service.ts` `getSeries`; `CatalogSeries` type), so the admin website's series book list and phone preview, and the app's series cards, say "In Find Me" / "In Unite Me" under each book a collection holds. Collections themselves aren't listed on a series (they have no number there). Tests: functions chapterCatalog 93 passed, tsc, lint, prettier clean; admin website 172 passed (series page test extended), lint and prettier clean; app catalog and series progress 178 passed (new card test), analyze and format clean. Checked on the local site against the emulators with your test books (Unite Me: Destroy Me 1.5, Fracture Me 2.5). **Not deployed:** production's `chapterGet` and `catalogGetSeries` don't send the titles yet; the phone app has the line only in a new build. Then, at your request: the admin website's series preview now follows the app for extras: a numbered extra (1.5, 2.5) goes in the reading order at its number, says "Novella or extra" beside it and counts as a book; an extra without a number stays under "Novellas and extras" (`seriesFacts` in `peoplePreview.ts`; preview entries carry `position` and `partNumber`). Admin website 172 passed (series page test extended with a numbered and an unnumbered extra), lint and prettier clean; checked on the local site.
- **Final verification before commit (2026-12-13):** app `flutter test` 1021 passed, 24 skipped, analyze and format clean; functions 311 unit, 80 rules and 23 integration tests passed (all four integration files, on separate emulator ports), lint, prettier and build clean; admin website 172 passed, typecheck, lint, prettier and build clean.
- **Deploy 2 (your approval, "Okay deploy it.", 2026-12-13):** `chapterGet` and `catalogGetSeries` to `chapter-reads-prod` (asia-south1) from this uncommitted branch, so series entries carry `collectedInTitles`. The dummy emulator `functions/.secret.local` was moved out of the source for the upload and put back after. Predeploy lint and build passed; both new revisions started with no errors. The phone app shows "In Find Me" only in a new build; the live admin website only after merge.
- **Series page progress bar (your request, 2026-12-13):** the app's series page now uses Home's segmented `SeriesProgressBar` (a segment per book, novellas and books read inside a collection in their places) in place of the single bar, keeping the card's heading, count and Continue button. New widget test in `series_screen_collections_test.dart`; catalog and series progress tests 179 passed; analyze and format clean. Not yet on the phone.
- **Phone, third install (your approval, "Yes, install it", 2026-12-13):** prod release APK with the segmented bar on the series page and the "In Find Me" lines, installed over the app on the Galaxy S23 with `adb install -r` at 18:41 IST, data and token kept.
- **Admin website, local check (2026-12-13):** this branch's site on localhost:5176 against separate emulators (auth 9199, functions 5101, Firestore 8187) with a test admin and seeded Shatter Me books; the owner saw the Contains section on Find Me. Against production, localhost gets no App Check token, so calls are refused ("Sign in again to continue"); not a bug in this change.
- **Chronicle:** in the active Sprint 22 `SPR-50045930` (only one sprint can be active): epic `EPIC-72861871`, story `US-15635589` (UNDER_REVIEW), bugs `BUG-67657899` (DONE), `BUG-02064467` and `BUG-41790799` (BACKLOG); report doc 55 `DOC-69523625`; doc 07 and doc 15 updated; comment on the epic for what remains.
- **Next:** with your approval, deploy the functions (`chapterGet`, `chapterUpsertBook`, and the reader's series callable), then in the admin open Find Me, add Shadow Me and Reveal Me under Contains, and check Shatter Me's bar on the phone.

## Library status on every book, and scans Chapter lacks can't be added (pre-phase record)

- **Phase:** Phases 4 and 6 follow-up. **Status: COMPLETED, in review (see the post-phase record)** on `claude/book-library-status-visibility-7b4174` from `main` at `368cba6`. Working tree clean at start; nothing staged. Git publishing authorization: NOT GRANTED.
- **Request (you, 2026-12-13):** on Home, a book page, a series page or any other screen, a book already in the library doesn't look any different. And a scanned ISBN for a book that isn't in Chapter's catalogue must not be addable to the library.
- **Findings:** cover badges show only Read and Reading (`bookMarkOf`, `watchLibraryMarks`), so Want to read and Did not finish books look like books the reader doesn't have. Home's Recommended cards have no badge at all. The scan sheet and the book page already hide Add for a book Chapter lacks (`chapter: "missing"`, TD-77), but the device's catalogue cache drops that mark when it saves a book (`_putWork`), so offline, or when the catalogue is busy, the book page served from the cache offers Add. `showAddToLibrarySheet` never checks.
- **Scope:**
  1. A third cover badge, In library (a bookmark), for a book on the shelves that isn't Read or Reading (Want to read, Did not finish), on catalogue books everywhere: search, Discover, author, series page (its status pill too), the book page's In this series row, and Home's Recommended cards. The Library tab keeps its Read/Reading badges only (every book there is in the library).
  2. The cache keeps the not-in-Chapter mark, so a cached copy stays read-only; the server's next answer replaces it when an admin adds the book.
  3. `showAddToLibrarySheet` refuses a book Chapter lacks ("Not in Chapter's catalogue yet"), whatever screen calls it.
- **Acceptance criteria:** AC1 a Want to read or DNF book shows an In library badge (with its status spoken) on search, Discover, author, series and book-page series cards; AC2 Home's Recommended cards show the badge; AC3 the Library tab is unchanged; AC4 a scanned book Chapter lacks can't be added from the scan sheet, the book page (online or from the cache) or the add sheet; AC5 `flutter analyze`, `dart format`, targeted tests per change, then the full `flutter test` before commit; AC6 this file and Chronicle updated.
- **Dependencies:** none (app only; no functions change).
- **Risks:** a cached "missing" copy stays read-only offline after an admin adds the book, until the app is online again (safe direction).

## Library status on every book, and scans Chapter lacks can't be added (post-phase record)

- **Status: COMPLETED, in review** on `claude/book-library-status-visibility-7b4174` (unstaged; nothing committed). Chronicle: sprint `SPR-50045930` (the active Sprint 22, shared), epic `EPIC-14220753`, stories `US-65007365` (badge) and `US-36407897` (scans), both UNDER_REVIEW; bug `BUG-61351745` (the cache dropped "missing", fixed, UNDER_REVIEW); report doc 56 `DOC-80454037`; doc 07 and doc 15 updated. The doc 03 mirror is refreshed from `main` after the merge.
- **Implemented:**
  - **In library badge:** `BookMark.inLibrary` (a bookmark, in the secondary colour) beside Read and Reading. `libraryMarkOf` gives it to Want to read and Did not finish books; `watchLibraryMarks` uses it, so search, Discover, author pages and the series page (cover badge or status pill) show every book in the library. The book page's In this series row uses it too. Home's Recommended cards (all from the library) show it on their cover (`HomeBookCard.mark`, via the now public `MarkedCover`). Continue your series already says In library / Not in your library. The Library tab keeps `bookMarkOf` (Read and Reading only).
  - **Scans Chapter lacks:** the scan sheet and book page already hid Add online. The device cache now keeps `chapter: "missing"` (`_putWork`), so a cached copy (offline or busy catalogue) stays read-only; `showAddToLibrarySheet` refuses a missing book with "Not in Chapter's catalogue yet", whatever calls it.
- **Files:** modified — `app/lib/core/design_system/components/book_card.dart`; `app/lib/features/catalog/{data/catalog_repository_impl,presentation/book_detail_screen}.dart`; `app/lib/features/home/presentation/{home_book_card,recommendation_section}.dart`; `app/lib/features/library/presentation/{library_providers,library_sheets}.dart`; tests `catalog/catalog_repository_impl_test` (a saved copy keeps "missing"), `home/home_sections_test` (Recommended badge); `docs/03-data-architecture.md`; this file. Created — `app/test/features/library/library_mark_test.dart` (status → badge, Library tab unchanged, add sheet refuses a missing book). No dependencies changed; no functions change.
- **Verification:** `flutter analyze` no issues; `dart format` applied; targeted tests: design system, catalog, home, scanner 168 passed (one bogus path `test/features/search` in the command, which doesn't exist); library, discover, wishlist, series progress 191 passed. The badge test already covers every `BookMark` value. Full `flutter test` not run yet (runs before commit).
- **Phone (your request, 2026-12-13):** prod release APK (`APP_CHECK_DEBUG=true`, Google client id) installed over the app on the Galaxy S23 (RZCWA2CRTSN) with `adb install -r` at 19:03 IST, keeping its data and App Check token; it launches with the debug provider and the log shows no App Check or app errors. Not yet tried by you.
- **Deviation:** none. Continue your series cards were left as they are (their note already says In library).
- **Known limitations:** a cached "missing" copy stays read-only offline after an admin adds the book, until the app is online again.
- **Phone check (you, 2026-12-13): "the in library badge is not there".** Root cause: the book page's In this series row looked the reader's copy up by Chapter's id (`libraryEntryProvider(work.id)`). `watchShelfIds` also holds Chapter's id of a book saved under an older id, so `SeriesEntry.under` kept Chapter's id, and the lookup found nothing: no badge at all there, Read included (since PR #37). The series page showed the new status only as a text pill. **Fix:** the row looks the copy up under the shelf's id (`shelfAliasesProvider`); series page cards also show the badge on the cover (`MarkedCover`). Test: `book_page_sections_test` "a series book the shelf has under an older id" (fails without the fix). Analyze clean; catalog, design system, home and library tests 335 passed. Reinstalled with `adb install -r` at 19:13 IST; on the phone The Assassin's Blade's row shows Reading, the Read ticks and the In library bookmark on Heir of Fire to Kingdom of Ash. Chronicle `BUG-04375364`.
- **Before commit:** `dart format --set-exit-if-changed` clean, full `flutter test` 1012 passed, 24 skipped (2026-12-14).
- **Review fix (PR MatrimPathak/chapter#43, Codex, 2026-12-14):** a phone that cached a book Chapter lacks before this change still held it without the mark, so offline it could still offer Add. The server now marks every book `own` or `missing`, so a cached copy with neither is from before: `getWork` serves it as `missing` (read-only) until the server answers again. Test: `catalog_repository_impl_test` (an unmarked saved copy opens read-only). Analyze clean; full `flutter test` 1025 passed, 24 skipped. Chronicle `BUG-98044107`.
- **Git:** you chose Create PR (2026-12-14): commit, push `claude/book-library-status-visibility-7b4174` and open a PR to `main`. Merge NOT GRANTED.

## Page goals miss pages read in a second edition (bug fix record)

- **Report (your request, 2026-12-12):** you read more than 50 pages today with Update progress, no session, yet the daily pages goal said 1 of 100.
- **Root cause:** sessions aren't needed; pages come from progress updates. But the stats engine counted pages from one high-water mark per read-through, shared by all editions. Since TD-75 each edition keeps its own position, so pages read in one edition while another of the same book was further along counted only past that furthest point.
- **Fix:** `stats_engine.dart` keeps a high-water mark per read-through *and edition*. Going back in an edition still isn't counted twice; audio still gives no pages. One new test (`stats_engine_test.dart`). Affects daily and period page goals, Insights page totals, the calendar and streaks the same way. **Status: COMPLETED**, same branch; installed on the phone and confirmed by you (the daily goal shows the right pages).
- **Decision (TD-76):** pages read in two print editions of the same book both count; they are pages actually read.
- **Verification:** `flutter analyze` no issues; insights, home and progress tests 107 passed.

## Sessions just before Your rating (record)

- **Your request (2026-12-12):** the book page's Sessions list moves from under Start session / Update progress to just before Your rating. **Status: COMPLETED**, same branch. `_BookSessions` is now `BookSessions` (`library_sheets.dart`), placed by `book_detail_screen.dart`. `flutter analyze` no issues; reading, integrations, catalog, library and notes tests 380 passed. Installed on the phone.
- **Then (your request):** the Audible note ("Chapter can't read your Audible progress automatically…") and its Find on Audible link are gone from the book page. Removed with it: the `audioNoSync` and `audioOpenAudible` strings and `ExternalLinks.audibleSearch` with its store list and test (W58), which nothing else used. The Integrations screen keeps its Audible card. `flutter analyze` no issues; integrations, library, catalog and reading tests 364 passed.

## Chapter's catalogue for every reader (pre-phase record)

- **Phase:** Catalogue architecture change (Phases 3, 4, 6, 10, 11). **Status: COMPLETED WITH WARNINGS (see the post-phase record)** on `claude/chapter-catalog-only-141985` from `origin/main` at `a0a9a95` (merge of PR MatrimPathak/chapter#37). Working tree clean at start; nothing staged. Git publishing authorization: NOT GRANTED. Functions deploy: granted and done 2026-12-12 (see the post-phase record).
- **Objective (your decisions, 2026-12-12):** Chapter's own catalogue is the only catalogue for every reader. Hardcover (and the switched-off Open Library and Google Books) stays only for finding books in Discover and the global Search.
- **Scope:**
  1. Server: one reader catalogue for everyone (`AdminReaderCatalog` becomes `ChapterReaderCatalog`, no `source`); the `admin` claim gating in `catalogFor`, `admin_settings`, `getCatalogSource`/`setCatalogSource` and the `adminCatalogSource` callable removed. Book pages, series, authors, covers and ISBN lookups read Chapter only (`chapter_books`, `chapter_series`, `chapter_authors`); a shelf book under an old provider id is matched to Chapter's by Chapter id, then title+author keys, then ISBN (as `shelf`/`index()`/`savedCopyOf` do) from the saved Firestore copy, with no provider call.
  2. Search and Discover (search, trending, similar) keep the providers. A result Chapter has opens Chapter's book; one it hasn't opens read-only (`chapter: "missing"`): viewable, not addable to the library or wishlist.
  3. `catalogShelf` runs for every reader and also returns the shelf books Chapter doesn't have (`missing`); the app hides them everywhere (Library, Home, wishlist, stats, series) and keeps their data. They come back when Chapter has them.
  4. "Add it yourself" (manual books, `isManualWork`, its screens and strings) removed; books added that way are hidden like any other book Chapter lacks.
  5. The Goodreads / Audible / Kindle imports look up Chapter only and list unmatched rows; a typed ISBN in Search Chapter lacks says "Not in Chapter's catalogue yet". **Changed during the phase (your message, 2026-12-12):** ISBN scans look in Chapter's catalogue first, and when the book isn't there, open it from the providers (read-only, like Search).
  6. The Library tab's search finds only the reader's own books (title, author, series), with no catalogue call.
  7. The per-reader `detail` limit no longer applies to Chapter's own reads (it stays on provider views from Search); Hardcover's shared `HARDCOVER_PER_MINUTE` budget stays.
  8. The in-app admin's and the admin website's catalogue toggle removed. TD-74 superseded by TD-77.
- **Acceptance criteria:** AC1 every reader's book pages, series, authors, covers and ISBN lookups come from Chapter; AC2 a provider-only Search/Discover result opens read-only and can't be added; AC3 shelf books Chapter lacks are hidden in Library, Home, wishlist, stats and series, with their data kept; AC4 no manual-book path remains; AC5 scans and imports miss with "Not in Chapter's catalogue yet"; AC6 Library search is local; AC7 no admin toggle remains; AC8 `flutter analyze`, `dart format`, full `flutter test`, functions `npm test`, lint and build pass, with new tests per decision; AC9 docs 03, 04 and this file updated; AC10 release APK installed on the Samsung with `adb install -r`; the owner's real hidden count reported.
- **Dependencies:** a functions deploy (catalog callables and `adminCatalogSource` removal) for the server half; needs your separate approval. The app degrades safely against the current production functions (nothing is hidden until `catalogShelf` returns `missing`).
- **Risks:** many readers' shelves hold books Chapter lacks, which disappear until an admin adds them (snapshot: about 16 of your 180); `catalogShelf` now reads Chapter's book index for every reader (cached per instance to limit reads); search results now carry Chapter ids, so a book on a shelf under an old id is resolved through the shelf aliases; offline with no saved shelf answer, nothing can be hidden.
- **Defaults chosen (tell me to change):** the admin tools that correct, report and merge the existing catalogue's saved records stay (admin only); offline with no saved shelf answer shows the shelf unfiltered; a matched book with no series in Chapter shows no series.

## Chapter's catalogue for every reader (post-phase record)

- **Status: COMPLETED WITH WARNINGS, in review** on `claude/chapter-catalog-only-141985` (unstaged; nothing committed). Warnings: production runs this branch's catalog code before it's merged (deployed with your approval). Your hidden count was measured: 7, none on the shelves.
- **Implemented:**
  - **Server (`functions/src/chapterCatalog/reader.ts`, `catalog/callables.ts`):** `ChapterReaderCatalog` serves every reader. Book pages, covers, authors, series and ISBN lookups read Chapter only. A shelf book under an old provider id is matched from its saved Firestore copy (Chapter id, then title+author keys, then ISBN), with no provider call. A provider result Chapter lacks comes back with `chapter: "missing"`. `catalogShelf` returns `{books, missing}`. Search and ISBN lookup take `chapterOnly` (imports): a miss is `not-found` "Not in Chapter's catalogue yet". Chapter's book index is cached per instance for 2 minutes. `getWork` with `existing: true` (admins only) still reads the existing catalogue for the correct/report/merge tools. Removed: `admin_settings` reads, `source.ts`, `getCatalogSource`/`setCatalogSource`, the `adminCatalogSource` callable, and the per-reader `detail` limit on Chapter's own reads (`HARDCOVER_PER_MINUTE` stays). Account deletion still deletes a leftover `admin_settings` document.
  - **App:** `shelfDetailsProvider` runs for every reader. It yields the answer saved on the device first, then the server's (`ShelfCatalog`: details plus `missing`). Hidden books are filtered out of Library, Home, wishlist, series, recent sessions and every Insights/goal list (`shownList`, `_shown` in `insights_providers.dart`), with their data kept. The book page shows a provider-only book read-only (Buy only; no library, wishlist, author or series links). Scans look in Chapter first, then the providers (read-only); a miss says "Not in Chapter's catalogue yet". Imports look up Chapter only and list unmatched rows. "Add it yourself" removed (sheet, `isManualWork`, buttons, strings). The admin's "Use Chapter's catalogue" toggle removed. Library tab search stays local.
  - **Admin website:** `getWork` sends `existing: true` (its correct/report forms read the existing catalogue). It had no toggle.
- **Files:** modified — `functions/src/{account/deleteAccount,admin/callables,catalog/callables,catalog/callables.test,chapterCatalog/reader,chapterCatalog/reader.test,index}.ts`; `admin-web/src/api{,.test}.ts`; `app/lib/app/providers.dart`; `app/lib/features/admin/{data/admin_repository,presentation/admin_providers,presentation/admin_screens}.dart`; `app/lib/features/catalog/{data/catalog_repository_impl,domain/catalog_models,domain/catalog_repository,presentation/book_detail_screen,presentation/catalog_detail_providers}.dart`; `app/lib/features/insights/presentation/insights_providers.dart`; `app/lib/features/integrations/application/import_runner.dart`; `app/lib/features/library/{domain/isbn_editions,domain/library_models,presentation/library_providers,presentation/library_sheets}.dart`; `app/lib/features/scanner/presentation/{scan_controller,scan_screen}.dart`; `app/lib/features/search/presentation/search_screen.dart`; `app/lib/l10n/app_en.arb`; tests `admin/chapter_screens`, `catalog/{book_page_sections,catalog_repository_impl}`, `integrations/{import,integrations_flow}`, `library/{chapter_shelf_flow,isbn_add_flow,isbn_editions,shown_as}`, `scanner/scan_flow`, `helpers/fake_catalog`; `docs/03-data-architecture.md`, `docs/04-integrations.md`, this file. Deleted — `functions/src/chapterCatalog/source.ts`, `app/test/features/library/manual_add_flow_test.dart`. No dependencies added or removed.
- **New tests per decision:** D1 one catalogue for everyone, no toggle (`reader.test.ts`, `chapter_screens_test`); D2 provider-only results read-only (`reader.test.ts`, `book_page_sections_test`, `scan_flow_test`); D3 hidden everywhere with data kept, saved answer first, back when Chapter has it, stats and read-throughs too (`chapter_shelf_flow_test`, `catalog_repository_impl_test`); D4 no manual path (`isbn_add_flow_test`); D5 scans Chapter first then providers, imports Chapter only with unmatched rows (`scan_flow_test`, `import_test`, `callables.test.ts`); D6 Library search makes no catalogue call (`chapter_shelf_flow_test`); D7 no `detail` limit on Chapter reads (`reader.test.ts`).
- **Verification:** functions `npm test` 293 passed, `npm run lint`, `tsc --noEmit` and `npm run build` clean; admin website `npm test` 171 passed, typecheck, lint and prettier clean; app `flutter analyze` no issues, `dart format --set-exit-if-changed` 0 changed, full `flutter test` 982 passed, 24 skipped (5m44s). Release APK (prod, App Check debug) built and installed on the Samsung RZCWA2CRTSN with `adb install -r` (app data kept).
- **Fixed during verification:** watching the hidden ids in the Profile/Insights widget rebuilt a provider during build on sign-out (account tests). Hiding moved into the list providers. Two scanner tests hung for 10 minutes at teardown because the shelf's database stream closes a frame later; they now pump a few more frames and close the database in real time.
- **Deviations:** scans fall back to the providers, read-only (your mid-phase change; imports stay Chapter only). The existing catalogue's admin correct/report/merge tools are kept via `existing: true` (admins only).
- **Known limitations:** offline with no saved shelf answer, nothing can be hidden (the shelf shows unfiltered until the server answers); until the functions deploy, the production server sends no `missing`, so the app hides nothing (safe by design); a book matched to Chapter with no series in Chapter shows no series.
- **Remaining:** Git publishing (NOT GRANTED).
- **Deploy (your approval, "Yes, deploy", 2026-12-12):** from this branch, after lint, build and 293 tests passed: `firebase deploy --project prod --only functions:catalogSearch,…Trending,…Similar,…GetWork,…GetCovers,…GetAuthor,…GetSeries,…LookupIsbn,…Shelf,deleteAccount` (all 10 updated), then `firebase functions:delete adminCatalogSource --region asia-south1 --project prod` (deleted). Other functions unchanged (Spotify and the catalogue admin only import the unchanged `parseInput`). After restarting the app on the Samsung: no App Check or function errors on the phone; the server logs show the calls verified (app and auth VALID) with no errors. **Warning:** production now runs this branch's catalog code before it's merged.
- **Your hidden count (your go-ahead, "Yes, count them", 2026-12-12):** measured read-only in production for your account only (looked up by your email; your `users/{uid}/library` documents run through the deployed `ChapterReaderCatalog.shelf` logic; nothing written). Of 187 entries (172 on the shelves, 3 wishlist, 12 removed), **7 are hidden: none on the shelves**, 2 wishlist (Assistant to the Villain, The Graham Effect) and 5 removed (Good Girl's Guide to Murder, Not Safe for Work, We Are There for Each Other, Our Fault, From Blood and Ash). None were added by hand. The earlier snapshot of about 16 was before admins added more books. Two of the removed books are marked read, so their reads and pages leave your stats until Chapter has them.
- **Review fix (PR #38, Codex, 2026-12-13):** books once added by hand were never sent, so they stayed hidden even after Chapter got them. The app now sends `manual-…` ids with their saved title and authors (`ShelfHand`); `catalogShelf` accepts them and matches by title and author, else by the ISBN in the id or edition. Tests: `reader.test.ts`, `callables.test.ts`, `catalog_repository_impl_test`, `chapter_shelf_flow_test`. Redeployed with your approval ("Yes, deploy it", 2026-12-13): `firebase deploy --project prod --only functions:catalogShelf` from `a3de9ee` (predeploy lint and build passed). After restarting the app on the Samsung, the new revision verified its shelf call (app and auth VALID) with no errors.
- **Recommended next:** add the hidden books to Chapter's catalogue if you want them back and add the most-read missing books to Chapter's catalogue.

## Library book shows Buy from a series (bug fix record)

- **Phase:** bug fix after Chapter's catalogue part 4 / PR #36. **Status: COMPLETED, deployed (catalogShelf only), confirmed on the phone** on `claude/book-library-status-bug-fc266f` from `main` at `c8c5c9d`.
- **Report (your request, 2026-12-12):** a book opened from the book page's "In this series" row or from the series page says Buy and Add to library, though the same book opened from Library says Read with its dates.
- **Root cause:** since #36 a library book's series link opens Chapter's own series (`ownSeries`), which lists each book by its Chapter id only. A book saved from the existing catalogue is on the shelf under the existing id, so the series card (and `under(shelf)`) found no match, the tap opened `id:<chapter id>`, and the book page looked up the library entry under the wrong id.
- **Fix:** server `shelf()` returns each shelf book's `chapterId` (`ShelfBook.chapterId`). App: `ShelfDetails.chapterId`; `shelfAliasesProvider` maps Chapter id → shelf id; `SeriesEntry.under` / `seriesTitles` / `SeriesFacts.of` take those aliases, so series cards show the reader's status and open the shelf's id; `workDetailProvider` opens a Chapter id under the shelf's id, so every entry point shows the reader's copy.
- **Acceptance criteria:** AC1 the book page from a series shows the same status, dates and buttons as from Library; AC2 series cards show the reader's status mark; AC3 nothing changes for readers not using Chapter's catalogue (shelf details stay empty).
- **Files:** `functions/src/chapterCatalog/reader.ts` (+ test), `app/lib/features/catalog/domain/{catalog_models,series_titles}.dart`, `app/lib/features/catalog/presentation/{catalog_detail_providers,book_detail_screen,series_screen}.dart`, `app/lib/features/library/presentation/library_providers.dart`, `app/test/features/catalog/series_titles_test.dart` (1 test).
- **Verification:** functions `reader.test.ts` 27 passed; app `flutter analyze` no issues; `flutter test test/features/catalog test/features/series_progress test/features/library` 242 passed. Release build (prod, App Check debug) installed on the Samsung; you confirmed the book page shows Read from a series (2026-12-12).
- **Phone:** `flutter install` uninstalled the old app first, which cleared its App Check debug token, so the catalog refused the app. The new token was registered in production with your approval ("Samsung S911B (after reinstall)"); after a restart the log shows no failed token exchange. The "Samsung S911B (after data clear)" and "Samsung S23" tokens are now unused. Later installs on the phone use `adb install -r`, which keeps app data.
- **Deploy (your approval, 2026-12-12):** `firebase deploy --only functions:catalogShelf --project prod` from this branch, lint and build passed; the other functions are unchanged. After a restart the phone's log shows no App Check or function errors.
- **Warning:** production's `catalogShelf` now runs this branch's code before it's merged. Full `flutter test` not run yet (runs before commit).

## Spotify card: artwork backdrop and more controls (pre-phase record)

- **Phase:** UI follow-up to the Spotify card work above, same branch (`claude/spotify-widget-progress-playback-f7f807`, uncommitted). **Status: COMPLETED, in review (PR to `main`)**; functions deployed and confirmed on the phone 2026-12-13. Nothing staged.
- **Objectives (your request, 2026-12-13):** (1) the track's artwork, blurred, behind the Spotify card; (2) Play/Pause as a rounded square; (3) Previous and Next for songs, Back 15 s and Forward 15 s for podcasts and audiobooks; (4) the playlist button moved below the controls.
- **Scope:** server: new callables `spotifySkip` (next, previous) and `spotifySeek` (a position in ms), and now playing says what kind of item it is (`kind`: track, episode or chapter). Both use the `user-modify-playback-state` permission already granted, so no relinking. App: the backdrop reuses Home's blurred cover (`_CoverBackdrop` in `book_card.dart`, made public); the card becomes artwork and titles, then the controls row, then Choose a playlist. Back/Forward 15 s move the fill at once and send the new position; Previous/Next ask Spotify again shortly after for the new track.
- **Acceptance criteria:** AC1 with artwork, it shows blurred behind the card and text stays readable (same wash as Home); no artwork, no backdrop; AC2 Play/Pause is a filled rounded square; AC3 a song shows Previous and Next, a podcast episode or audiobook chapter shows Back 15 s and Forward 15 s, never kept outside the track's length; AC4 the playlist button sits below the controls and still opens the picker; AC5 a server without the new callables or `kind` gives the usual failure message and shows Previous/Next; AC6 the progress fill and instant Play/Pause still work; AC7 functions tests, typecheck, lint, format, `flutter analyze`, `dart format` and the Spotify and session tests pass, and the card fits a narrow phone at 2x text.
- **Dependencies:** deploying `spotifyNowPlaying`, `spotifySkip` and `spotifySeek` (your approval) for the new buttons to work. **Risks:** Previous within the first seconds of a song restarts it (Spotify's behaviour); seeking relies on the position the card estimates, which can be a second or so off.
- **Changed during the phase (your feedback on the phone, 2026-12-13):** the card was too tall. The controls go on the same row as the artwork and titles, and Choose a playlist moves out of the card, below it. Audiobooks showed Previous/Next because production's `spotifyNowPlaying` doesn't send `kind` yet (needs the deploy); not an app fault. This replaces AC4 (playlist below the controls, inside the card): AC4 is now that Choose a playlist sits below the card and still opens the picker, and AC8: the controls share the track's row and the card is no taller than the artwork plus padding.
- **Implementation:** server: `SpotifyApi.skip` (POST `/me/player/next|previous`) and `seek` (PUT `/me/player/seek`, a whole non-negative position), service methods, callables `spotifySkip` (`direction`: next or previous) and `spotifySeek` (`positionMs`, a whole number from 0 to a day), exported from `index.ts`; now playing adds `kind` from the item's `type`. App: `SpotifyItemKind` and `SpotifyTrack.kind` (a song when missing); `SpotifyRemote.next`, `previous`, `seek`; `_CoverBackdrop` is now the public `CoverBackdrop`, used by the card with a see-through `ChapterCard`; the card is artwork and titles, then `_Controls` (Previous/Next, or Back/Forward 15 s drawn as a round arrow with 15 in it since Material has no such icon, around a 56 px filled rounded-square Play/Pause), then Choose a playlist as a text button. With nothing playing, Open Spotify and Choose a playlist sit side by side below the message. Previous/Next restart the fill and ask Spotify again after 1.5 s; Back/Forward move the fill at once, send the new position, and keep the fill where it was put for 5 s; a failed jump asks Spotify where it really is. An episode with no length gets Previous/Next. Four new strings (`spotifyPrevious`, `spotifyNext`, `spotifyBack15`, `spotifyForward15`). The test helper's blank picture (`blankPng`) is now public so the Spotify tests can show artwork without the network.
- **Files modified:** `functions/src/index.ts`, `functions/src/spotify/{api,service,callables,service.test}.ts`; `app/lib/core/design_system/components/book_card.dart`, `app/lib/features/integrations/{data/spotify_remote,domain/spotify,presentation/spotify_widgets}.dart`, `app/lib/l10n/app_en.arb`, `app/test/features/integrations/spotify_test.dart`, `app/test/helpers/test_app.dart`, this file. None created or deleted; no dependency, schema or rules change.
- **Verification:** functions: Spotify tests 63 passed (skip, seek, kinds, bad input refused), `tsc`, eslint and prettier clean. App: `flutter analyze` no issues; `dart format` clean on every touched file; `flutter test test/features/integrations test/features/reading test/core` 320 passed (new: backdrop with and without artwork, rounded square, playlist below, Previous/Next, fill restart, 15 s jumps for episodes and chapters, limits, failed jump, no length, narrow phone at 2x text for a song and an episode, parsing, remote calls). Full `flutter test` not run yet.
- **Status: COMPLETED WITH WARNINGS.** AC1-AC7 covered by tests. The new buttons need `spotifyNowPlaying`, `spotifySkip` and `spotifySeek` deployed; until then Previous/Next/Back/Forward give "Spotify couldn't do that" and podcasts show Previous/Next.

## Spotify card: track progress and instant play/pause (pre-phase record)

- **Phase:** UI fix to Phase 11, Spotify linking (Tier B). **Status: COMPLETED WITH WARNINGS (not committed; `spotifyNowPlaying` deployed 2026-12-13)** on `claude/spotify-widget-progress-playback-f7f807` from `main` at `a0a9a95`. Working tree clean at start; nothing staged.
- **Objectives (your request, 2026-12-13):** (1) the session screen's Spotify card shows how far into the current track it is, as the whole card filling from left to right, full width and full height; (2) Play/Pause responds at once: today the icon doesn't change until Spotify has answered, so you tap several times.
- **Findings:** the server's now-playing reply has no position or length, so the app can't show progress yet. The icon waits for the whole round trip (callable, then Spotify) before it flips. 1.5 seconds later the card asks Spotify what's playing, and Spotify often still reports the old state, which can flip the icon back.
- **Scope:** server `spotifyNowPlaying` also returns `progressMs` and `durationMs`; the card fills from where Spotify said and moves on by itself between polls, and checks again soon after a track should end. Play/Pause flips the icon and the fill at once; taps made while Spotify is still being told are kept and the last one wins; for a few seconds after a tap, polls that disagree don't flip it back; on failure it goes back to what Spotify is really doing. **Not in scope:** seeking, skip buttons, any new Spotify permission.
- **Acceptance criteria:** AC1 with a track playing, the card is filled to its position across its full width and height, in a deeper wash of the artwork's colour; AC2 the fill moves on while playing and stops while paused; AC3 a reply without position or length (an older server) shows no fill and nothing breaks; AC4 tapping Play/Pause changes the icon at once; AC5 a stale poll right after a tap doesn't flip it back; AC6 a failed command puts the icon back and explains why, as today; AC7 functions tests, `flutter analyze`, `dart format` and the Spotify tests pass.
- **Dependencies:** a functions deploy of `spotifyNowPlaying` for the fill to appear (your approval). **Risks:** Spotify's position can be a second or two behind; the fill colour must keep the card's text readable.
- **Process note:** the first attempt wrote code before this record; at your word ("Do not write any code") it was stopped and all of it undone, including 9 integrations files the formatter had touched. This record came first the second time.
- **Implementation:** server `nowPlaying` adds `progressMs` and `durationMs` to the track. App: `SpotifyTrack.position`, `length` and `progress` (null when either is missing). The card has no padding of its own: a `Stack` puts the fill (`_ProgressFill`, the accent at 16 % over the card) under the padded content, from the start edge, full height. An `AnimationController` runs it from Spotify's position to the end over the time left, and stops on pause. When a track ends before the next 15-second poll, the card asks one second after it should have ended. Play/Pause flips the icon and the fill at once (`_toggle`); taps while a command is on its way are kept and only the last one is sent (`_send`); for 5 seconds after a command (`holdAfterCommand`) polls keep the tapped state; a failure shows the state Spotify last accepted, with the existing message.
- **Files modified:** `functions/src/spotify/api.ts`, `functions/src/spotify/service.test.ts`, `app/lib/features/integrations/domain/spotify.dart`, `app/lib/features/integrations/presentation/spotify_widgets.dart`, `app/test/features/integrations/spotify_test.dart`, this file. None created or deleted; no dependency, schema or rules change.
- **Verification:** functions: Spotify tests 55 passed, `tsc` clean, eslint clean, prettier clean. App: `flutter analyze` no issues; `dart format --set-exit-if-changed` on integrations clean; `flutter test test/features/integrations test/features/reading` 180 passed (10 new tests: fill size and position, moving on and stopping, paused, no fill without length, polling at track end, icon before Spotify answers, taps cancelling out, a tap during a send, a stale poll, a failure after a slow answer; plus parsing). Full `flutter test` not run yet (before commit).
- **Status: COMPLETED WITH WARNINGS.** AC2-AC7 are covered by tests. AC1 needed `spotifyNowPlaying` deployed, which was done on 2026-12-13 with your approval; it still needs checking on the phone.

## Home screen widgets plan (pre-phase record)

- **Phase:** follow-up to Phase 5 (reading sessions) and Phase 6 (library, shelves), split into sub-phases HW1–HW6. **Status: PLANNED (spec only, no code)** on `claude/home-screen-widget-brainstorm-fc4df0` from `main` at `a0a9a95`. Working tree clean at start; nothing staged.
- **Objectives (your requests, 2026-12-13):** home screen widgets: Continue reading that rotates through the books in progress (swipeable stack), a live session timer with Start, Pause/Resume and Stop acting in place, on Android and iOS (iOS timer also as a Live Activity); a Large Continue reading that mirrors Home's card; a Shelf widget for Favourites and your own shelves. "Do not start coding": this record and docs/10 are the only changes.
- **Scope:** see [docs/10](docs/10-home-screen-widgets.md) §1–§6. App and native (Android RemoteViews, iOS WidgetKit and ActivityKit) only. No server, rules or Firestore schema change; one new local, per-device flag (`last_session_used_focus`; synced was the first idea, changed in HW1).
- **Your decisions:** docs/10 §1.1 (Q1–Q11). **Open questions with defaults:** docs/10 §10 (O1–O5).
- **Acceptance criteria:** docs/10 §8 (AC-C1–C6, AC-T1–T6, AC-S1–S3, AC-G1–G3).
- **Dependencies:** your approval of the `home_widget` package before HW1; the Galaxy S23 for Android checks; iOS can only be built in CI (W22).
- **Risks:** docs/10 §9: background and foreground both writing the session; the DND channel in the background engine; the Large mirror drifting from the app card; iOS untested on a device; One UI StackView quirks; widgets stale after another device syncs while Chapter is closed; titles visible on the home and lock screen.

### HW7: Android Goals widgets (pre-phase record)

- **Status: IN PROGRESS** (2026-12-13, your "Start HW7"), same branch, on top of HW1–HW4 (uncommitted, nothing staged). Planned from your "Can we have a widget for the goals as well?" and "Yes, plan it" (docs/10 §11).
- **Objectives (docs/10 §11):** your reading goals on the home screen with the Goals screen's own numbers. **Reading goal** (2x2): one goal you choose, as a ring with "18 of 30 pages today" and its period or streak. **Reading goals** (4x2 and taller): your active goals as rows with bars, daily first as on Home. A tap opens Goals.
- **Scope:** app and Android. iOS gets both widgets in HW5. No server, rules, schema or Firestore change; no new dependency. Runs after HW4 and before HW5.
- **Design:** goals and the day they're for go into the widget snapshot, built from `goalsProvider` and the `StatsEngine` Home already watches (`goalValueText`, `goalPeriodText`, `dailyFirst`), so the publisher rewrites them on every saved session or progress update. Each daily goal also carries the next day's texts, so the widget shows a new day correctly without Chapter. An inexact midnight alarm, and time and time-zone changes, redraw it. The goal picker follows the shelf picker. New link `chapter://goals`.
- **Acceptance criteria:** docs/10 §8 AC-GL1–GL5, plus AC-G1–G3: same numbers and words as the Goals screen (tested); Home's goals in Home's order, ended goals hidden and new ones appearing on their start date; the midnight rollover without Chapter, and at once after a time change; the chosen, deleted and empty states; Goals opens on tap; nothing left after sign-out; analyze, format, full suite and release build pass; checked on the S23 in light and dark.
- **Open questions with defaults:** docs/10 §10 O6 (streak shown plainly, no flame) and O7 (a met goal shows a full ring, no celebration).
- **Dependencies:** HW1 snapshot and publisher, HW3 picker pattern; the Galaxy S23.
- **Risks:** docs/10 §9 R9 (yesterday's progress after midnight) and R10 (inexact alarm, rollover a few minutes late); progress saved on another device while Chapter is closed arrives when Chapter next opens (O4).

### HW7: Android Goals widgets (post-phase record)

- **Status: COMPLETED WITH WARNINGS** (2026-12-13), in review, not committed; nothing staged. Git publishing authorization: NOT GRANTED.
- **Built:**
  - **Goals in the snapshot (Dart):** `WidgetGoal` and `goalsDay` in `widget_snapshot.dart`; `widgetGoals` in `widget_snapshot_builder.dart` takes Home's goals (not ended, `dailyFirst`) with `StatsEngine.goalProgress`, `goalValueText` and the new context-free `goalPeriodTextIn` (`goals_screen.dart`; `goalPeriodText` now calls it). Daily goals carry `nextValue`, `nextPeriod` (the streak kept only if today counted) and `laterPeriod`. `homeWidgetSyncProvider` watches `goalsProvider` and the stats (new `watchStatsIn(Ref)`, sharing `watchStats`' cache) and waits for the stats when there are goals, as Home does. New link `chapter://goals`.
  - **Android:** `GoalWidget` (Reading goal, 2x2: ring with percentage, value line, period or streak; picker `GoalWidgetConfigureActivity`, choice kept per widget), `GoalsWidget` (Reading goals: header and up to 5 whole rows with bars), `GoalsMidnightReceiver` (inexact alarm just after local midnight, set on every draw; also `TIME_SET`, `TIMEZONE_CHANGED`, `DATE_CHANGED`), `WidgetGoal.shownOn` (a later day shows the next-day texts with an empty ring; ended goals hidden, new ones shown on their start date), `WidgetDraw.ring` (white bitmaps tinted for light and dark), layouts, provider infos, strings, `ic_widget_goal`, manifest entries; both added to the app's refresh list.
  - **States:** signed out; no goals ("Set a reading goal", opens Goals); a chosen goal deleted or ended ("This goal has ended or was removed. Tap to choose another.", opens the picker); a chosen goal not started yet shows its numbers. With no goals the picker places the widget at once.
- **Deviation from the plan:** one message for a chosen goal that was deleted or has ended (the widget can't tell them apart once the app drops an ended goal).
- **Found on the phone and fixed:** One UI reports a widget's cell size and draws it smaller by `hsResizeRatio` (0.83 on the S23: 233 dp reported, about 193 dp drawn), and a goal row is about 50 dp, not the 62 estimated. The two cancelled at 4x2, but taller sizes would have shown a clipped row. The Goals widgets now use the drawn size and the measured row height. The other widgets still use the reported size: this may be the cause of `BUG-79733469` (empty space under the shelves), not changed here.
- **Verification:** `dart format` clean, `flutter analyze` no issues, full `flutter test` **1055 passed, 24 skipped, 0 failed** (new: goals in the snapshot in the Goals screen's words and order, next-day texts with and without a streak, no goals before the stats; the `chapter://goals` link). Release APK installed on the S23 with `adb install -r`. On the phone, dark mode: Reading goal at 2x2 ("212 of 100 pages today", 100 % ring, "Every day · 4-day streak") and Reading goals at 4x2 (2 rows) and stretched (all 3 goals as whole rows) match the Goals screen; a tap opens Goals.
- **Not checked on the phone:** the midnight rollover and time-change redraw (AC-GL3; the Dart next-day texts are tested, the Kotlin day logic is not), light mode, the largest font and TalkBack, the picker's deleted-goal and no-goals states, signed out. Tracked in `BUG-45552117`.
- **During the phone check:** home-screen swipes sent over adb reached the apps instead and opened Search in Chapter and an older build's scanner and Add to library sheet (`com.matrimpathak.chapter`). Nothing was added or changed; the owner dismissed the sheet.
- **Next:** check the rollover by moving the phone's date (with your OK), then HW5 (iOS, now with both Goals widgets).

### HW4: Android in place and live timer (pre-phase record)

- **Status: IN PROGRESS** (2026-12-13), same branch, on top of HW1–HW3 (uncommitted). Started on your "Start HW4". Working tree: HW1–HW3 changes unstaged; nothing staged.
- **Objectives (docs/10 §3.1, §3.2, §7 HW4):** ▶ on Continue reading and Read on the card start a session **without opening Chapter**, with your default timer length, and Do Not Disturb on if your last session used it and access is still granted. While a session is live, Continue reading shows its timer: cover, title, a countdown that ticks by itself, and Pause/Resume and Stop, which also act in place. Stop ends the session unsaved; the summary opens the next time Chapter opens (existing recovery). When the time runs out the widget shows "Session ended". If Chapter is open, it shows the widget's change at once.
- **Scope:** app and Android only. No server, rules, schema or Firestore change. The card widget doesn't turn into the timer (Q10); during a session its Read opens the session screen. iOS is HW5/HW6.
- **Design:**
  - **Background entry point** (`features/home_widget/application/widget_actions.dart`): `home_widget`'s interactivity callback, registered at launch. Widget buttons send `chapter-widget://start/{workId}`, `…/pause`, `…/resume`, `…/stop`. It builds Chapter's own `SessionService` on the user's database (no Firebase, no sync engine: these actions only touch the local session row, as they do in the app; the library is only read) and runs the action, then rewrites the snapshot's session part and redraws the widgets.
  - **Which database:** the background engine has no signed-in user, so the app keeps the user's id under a separate key in the widgets' private storage (not in the snapshot the widgets draw), written while signed in and deleted on sign-out with the snapshot. Signed out, every action is ignored and the widget shows its signed-out state.
  - **One database connection for both engines:** the database opens with drift's `shareAcrossIsolates`, so the app and the background engine share one SQLite connection; writes are serialized and each side sees the other's changes (AC-T5).
  - **App open:** the session controller watches the session row and takes the stored session when it changes from outside (AC-T4).
  - **Do Not Disturb in the background engine:** the `chapter/focus` channel is registered today only in `MainActivity`, so a background engine can't reach it. It moves, unchanged in behaviour, into a small **in-repo Flutter plugin** (`app/packages/chapter_focus`, Android only), which Flutter registers on every engine. Without an activity, Open settings starts the screen as a new task and Keep screen on does nothing. Not a third-party dependency.
  - **Notifications in the background:** the same ongoing and end notifications; the background never asks for permission (it can't show a dialog), it only checks it.
  - **Timer on the widget:** RemoteViews `Chronometer` counting down to the stored end time (derived from timestamps, TD-29); paused shows "Paused · 12:30 left"; ended shows "Session ended · Save it in Chapter" and opens the summary. An inexact alarm at the planned end redraws the widget; the native side also treats a running session past its end as ended. During a session the other rows hide ▶ (a second session can't start); a stale ▶ that still arrives is refused and the widget redraws.
- **Acceptance criteria:** HW4-1 (AC-T1) ▶ starts a session in place with the default length, with DND only if the last session used it and access is granted; HW4-2 (AC-T2) the countdown is right after the app is killed and the phone restarted, from stored timestamps; HW4-3 (AC-T3) Pause/Resume and Stop work in place, and after Stop opening Chapter shows the summary with the right time; HW4-4 (AC-T4) with Chapter open, a widget action shows in the app within 1 s; HW4-5 (AC-T5) no lost or doubled session when the widget and the app act together (test, plus a check on the S23); HW4-6 the widget shows Running, Paused and Ended, and Ended at the planned end without opening Chapter; HW4-7 signed out, actions do nothing and leave no session; HW4-8 analyze, format, the full test suite and the release build pass.
- **Dependencies:** HW1–HW3 (uncommitted); the Galaxy S23 with Notification Policy Access for the DND check.
- **Risks:** WorkManager may start the background engine with a short delay (the first tap after the app was killed starts a Flutter engine); the drift change touches how the app opens its database for everyone (tests use in-memory databases, so the phone is the real check); a DND restore alarm scheduled by the old build points at the old receiver class and is lost once on update (only if a session with DND is running during the update); two engines in one process use more memory while the app is open.

### HW4: Android in place and live timer (post-phase record)

- **Status: COMPLETED WITH WARNINGS** (2026-12-13), in review, uncommitted on `claude/home-screen-widget-brainstorm-fc4df0` with HW1–HW3. Nothing staged. Git publishing authorization: NOT GRANTED.
- **Built:**
  - **Background entry point** `lib/features/home_widget/data/widget_background.dart` (`widgetActionCallback`, home_widget's interactivity callback). It reads the user id key, opens `AppDatabase.forUser(uid)`, builds Chapter's own `SessionService` (drift store, library read-only, background notifications that only check permission, `ChannelFocusMode`), runs the action, writes the session (with its title and cover) into the snapshot and redraws. Actions run one at a time; signed out (no id) it only redraws. Registered, and the id kept, by `widgetActionsProvider` → `WidgetSnapshotStore.enableActions`; `clear()` deletes the id first.
  - **Actions** `application/widget_actions.dart`: `WidgetAction` (`chapter-widget://start/{workId}`, `pause`, `resume`, `stop`) and `runWidgetAction`. Start uses the snapshot's `defaultTimerMin` and turns DND on if `last_session_used_focus` is set and access is granted. Anything that doesn't fit the state is ignored, including a stale Start during a session.
  - **One database for both engines:** `AppDatabase.forUser` opens with `DriftNativeOptions(shareAcrossIsolates: true)`.
  - **No doubled session (AC-T5):** a new `ActiveSessionStore.create` stores a session only if none exists, in one transaction; `SessionService.start` uses it. A widget start that loses the race shows the stored session.
  - **App open (AC-T4):** `SessionController` watches `active_sessions` updates and takes the stored session when it differs.
  - **Do Not Disturb on every engine:** `FocusModeChannel` and `FocusRestore` moved, unchanged in behaviour, into the in-repo plugin `app/packages/chapter_focus` (same receiver class name). `MainActivity` is now empty.
  - **Android:** the Continue reading timer (`widget_continue.xml` `timer`): cover, title, a `Chronometer` counting down to the stored end, "Reading now" / "Paused · 14:44 left" / "Session ended · Save it in Chapter", Pause/Resume and Stop. It heads the list on taller widgets and is the whole widget at 5x1. During a session the rows hide ▶. A tap on the timer opens `chapter://session`. `SessionEndReceiver` redraws at the planned end (inexact alarm); a running session past its end draws as ended. ▶ (5x1 and rows) and the card's Read start in place; during a session the card's Read opens the session. List rows go through `WidgetClickReceiver` (a broadcast template: actions run in place, `chapter://` links open Chapter). home_widget's `HomeWidgetBackgroundReceiver` is declared in the manifest.
  - **Also fixed:** the card widget's cover was cropped to a narrow strip at 5x3 (its frame stayed 96dp wide while it grew taller). Now both sides follow, keeping 2:3.
- **Files created:** `app/packages/chapter_focus/` (pubspec, lib, `android/build.gradle.kts`, manifest, `FocusModePlugin.kt`, moved `FocusModeChannel.kt`, `FocusRestore.kt`); `lib/features/home_widget/application/widget_actions.dart`; `lib/features/home_widget/data/widget_background.dart`; `widget/WidgetClickReceiver.kt`, `widget/SessionEndReceiver.kt`; `drawable/ic_widget_pause.xml`, `ic_widget_stop.xml`; `test/features/home_widget/widget_actions_test.dart`.
- **Files modified:** `app/pubspec.yaml`, `pubspec.lock`; `app_database.dart`; `session_ports.dart`, `drift_active_session_store.dart`, `session_service.dart` (`create`, `settled()`), `session_controller.dart`; `widget_snapshot.dart` (session title, cover), `widget_snapshot_builder.dart` (`widgetSessionOf`), `widget_ports.dart`, `home_widget_store.dart`, `home_widget_providers.dart`; `AndroidManifest.xml`, `MainActivity.kt`, `ContinueReadingWidget.kt`, `ContinueReadingService.kt`, `HomeCardWidget.kt`, `WidgetLinks.kt`, `WidgetSnapshot.kt`, `widget_continue.xml`, `widget_strings.xml`; tests `fake_widget_store.dart`, `home_widget_flow_test.dart`, `widget_snapshot_builder_test.dart`. **Moved out of the app:** `FocusModeChannel.kt`, `FocusRestore.kt`.
- **Dependencies:** added the in-repo path package `chapter_focus` only; no third-party dependency.
- **Verification:** `dart format --set-exit-if-changed` clean; `flutter analyze` no issues; `flutter test` **1052 passed, 24 skipped**; release build (prod flavor) built and installed with `adb install -r` on the Samsung (SM-S911B). On the phone: ▶ started a session in place in about 1 s with Chapter in the background and under 2 s with Chapter killed, with DND on (last session used it); the countdown ticked by itself; Pause showed "Paused · 14:44 left"; Resume; Stop showed "Session ended", DND went off, and Chapter showed the summary; with Chapter open it showed the widget's session and time; the card's Read opened the running session; the card cover is 2:3 again. Both test sessions were discarded.
- **Acceptance:** HW4-1 met (phone + test). HW4-3 met (phone + test). HW4-4 met (phone + test). HW4-5 met by test (simultaneous starts give one session); not reproduced by hand. HW4-8 met. **Warnings:** HW4-2 (countdown after a restart) and HW4-6's Ended at the planned end without Chapter were not checked on the phone (the code derives both from stored timestamps); HW4-7 (signed out) checked by reading the code only; the multi-row widget's row ▶ (through `WidgetClickReceiver`) not tried on the phone.
- **Deviations from the plan and docs/10:** the entry point lives in `data/widget_background.dart` (it uses data classes), the parser and runner in `application/widget_actions.dart`. No thin ring on the running timer (RemoteViews can't draw one that moves). The `Chronometer` keeps counting below 0:00 until the inexact end alarm redraws (docs/10 §3.1 assumed it stops at 0:00); Chapter has no exact-alarm permission.
- **Known limitations:** Pause/Stop from the widget and the app on a stale copy at the same moment: the later write wins (the app re-reads the row on every change, so the window is small). WorkManager may delay the first action after the phone has been idle a long time. A DND restore alarm scheduled by an older build is lost once on update if a DND session runs during the update.
- **Next:** check HW4-2, HW4-6 and the row ▶ on the phone; then HW5 (iOS widgets).
- **Chronicle (2026-12-13):** story `US-55919556` UNDER_REVIEW with an outcome comment; bugs `BUG-20510530` two simultaneous starts (fixed, UNDER_REVIEW), `BUG-85696346` card cover cropped at 5x3 (fixed, UNDER_REVIEW), `BUG-34275222` unchecked phone items and the below-zero countdown (TODO). Sprint 22 `SPR-50045930`.

### HW2: Android Continue reading (pre-phase record)

- **Status: IN PROGRESS** (2026-12-13), now COMPLETED, see the post-phase record below. Same branch, on top of HW1 (uncommitted). Started on your "Start HW2 and HW3"; done in this session, one after the other, because both touch the manifest, the shared Kotlin snapshot reader and the Dart store.
- **Objectives:** docs/10 §2: an Android Continue reading widget in Small, Medium and Large; a swipeable `StackView` of the books in progress (10, then "+N more"); the Large card mirroring Home's featured card (cover with series badge, Read and Update under it, Newsreader title, author, bar, meta line, up to 3 edition rows, blurred cover backdrop with the card wash, cover colours, Also reading row); empty and signed-out states. Read-only: Read opens the session for that book in the app (new link `chapter://read/<id>`, replaced by acting in place in HW4); Update opens the Update progress sheet; a tap opens the book.
- **Design decisions:** classic RemoteViews XML (StackView needs a `RemoteViewsService`); one provider whose layout follows the widget's size (Android 12+ size map; older versions by the reported size); the app's Newsreader and Plus Jakarta Sans files copied to `res/font` (custom fonts show on Android 12+, system fonts before); base colours in `values`/`values-night`; each cover's colours (light and dark, from `CoverThemed`'s own `ChapterColors.fromScheme(tinted: true)`) and its blurred backdrop are made by the app and stored beside the cover; covers are drawn as downsampled bitmaps so each update stays well under Android's transaction limit, rounded with `clipToOutline` (Android 12+).
- **Acceptance criteria:** HW2-1 the widget shows the snapshot's books in Home's order and swipes through them; HW2-2 Small, Medium and Large layouts as docs/10 §2.2–2.3, following resize; HW2-3 the Large card matches Home's (side-by-side screenshots on the S23, light and dark); HW2-4 taps open the book, Update opens its sheet, Read opens the session; HW2-5 nothing in progress and signed out show "Pick your next book"; HW2-6 the widget redraws when the app writes a new snapshot; HW2-7 analyze, format, full tests and the release build pass.
- **Risks:** Samsung's launcher and StackView; the exact look depends on the launcher's corner radius and padding; per-cover colour work adds time to each snapshot write (only for covers not seen before).

### HW3: Android Shelf widget (pre-phase record)

- **Status: IN PROGRESS** (2026-12-13), after HW2 in the same session; now COMPLETED, see the post-phase record below.
- **Objectives:** docs/10 §4: a Shelf widget (Medium: name, count and 5 covers; Large: a grid of 12) for the shelf chosen when it's placed (Favourites or your own shelves), changeable later (reconfigurable on Android 12+); the header opens the shelf and a cover its book; empty shelf, deleted shelf and signed-out states.
- **Design decisions:** a small native configuration screen lists the shelves from the snapshot (no Flutter start-up for it); the choice is kept per widget in Chapter's own widget preferences and removed with the widget. **Every shelf's covers stay in the snapshot** (not only shelves in use, as docs/10 §5.1 first said): a newly placed widget can then show its covers at once without opening Chapter.
- **Acceptance criteria:** HW3-1 each widget shows its own shelf in the app's order; HW3-2 Favourites follows the heart; HW3-3 a deleted shelf asks to choose another, an empty shelf says so; HW3-4 header and covers open the right screens; HW3-5 the choice survives restarts and can be changed; HW3-6 analyze, format, full tests and the release build pass.
- **Risks:** storage for every shelf's covers (12 each, shared between shelves); launcher support for reconfiguration varies.

### HW2: Android Continue reading (post-phase record)

- **Status: COMPLETED, in review** (2026-12-13), on `claude/home-screen-widget-brainstorm-fc4df0` from `main` at `368cba6` (merged in this session), uncommitted. Git publishing authorization: NOT GRANTED.
- **What was built:** two Android widgets, read-only (buttons open the app):
  - **Continue reading** (`ContinueReadingWidget`, `ContinueReadingService`, `widget_continue.xml`, `widget_row.xml`): your books in progress as rows (cover, title, meta, bar, round ▶), straight on the card. Placed at 5x1, where it's the book you're reading alone (no list, no scrolling); taller, a list whose rows are sized so whole rows fill it. The book you're reading first, then the rest most read first. Neutral colours.
  - **Continue reading card** (`HomeCardWidget`, `widget_home_card.xml`): Home's Continue reading as Home shows it: the featured `ContinueReadingCard` part for part (96 dp cover with series badge, Read and Update, title, author, bar, meta with "≈ Approximate", Editions rows) and Also reading under it. Placed at 5x3 (card alone, cover grows); 5x4 adds Also reading; taller adds rows of covers at the 5x4 size. Neutral colours.
  - Empty ("Pick your next book") and signed-out states; ▶ and Read open the session timer for that book (`chapter://read/<id>`), Update the Update progress sheet, a tap the book.
- **Deviations from the plan (your design review, docs/10 §1.2 D1–D8):** no swipeable stack (built first as "Now reading", then removed at your request); no S/M/L of one widget, two widgets instead; mockup C rows, then the 5x1 row at every size, no header; neutral colours instead of the cover's colours and backdrop (the app still makes them, `artKeys`); system fonts in widget text (RemoteViews can't use app fonts); order D5.
- **Bug found and fixed:** every widget tap opened "Page Not Found": Flutter's own deep linking also handed the `chapter://` link to GoRouter. `flutter_deeplinking_enabled` is now false in the manifest; `WidgetLinkListener` alone opens widget links. Checked on the S23: a Continue reading row opened the book.
- **Files:** created `app/android/app/src/main/kotlin/com/chapterreads/chapter/widget/` (`ContinueReadingWidget.kt`, `ContinueReadingService.kt`, `HomeCardWidget.kt`, `WidgetSnapshot.kt`, `WidgetPalette.kt`, `WidgetImages.kt`, `WidgetDraw.kt`, `WidgetLinks.kt`), `res/layout/` (`widget_continue.xml`, `widget_row.xml`, `widget_home_card.xml`, `widget_card_layers.xml`, `widget_empty.xml`, `widget_header.xml`), `res/xml/widget_continue_info.xml`, `res/xml/widget_home_card_info.xml`, `res/values/widget_strings.xml`, `res/drawable/` (`ic_widget_*`, `widget_*`), `res/font/` (Newsreader 600, Plus Jakarta Sans 700, for drawn covers), `app/lib/features/home_widget/application/widget_colors.dart`, `app/test/features/home_widget/widget_colors_test.dart`. Modified: `AndroidManifest.xml` (receivers, service, deep linking off), `res/values{,-night}/colors.xml` and `styles.xml`, `widget_snapshot.dart` (monogram, art keys, shelf series badges), `widget_snapshot_builder.dart`, `widget_snapshot_publisher.dart` (cover colours and backdrop), `widget_ports.dart`, `home_widget_store.dart` (providers, art), `widget_link.dart` and `widget_link_listener.dart` (read link), `fake_widget_store.dart`, the home widget tests. Deleted during the phase (never committed): the Now reading widget, its service, layouts and the early S/M/L layouts.
- **Verification:** `flutter analyze` no issues; `dart format --set-exit-if-changed lib test` clean; full `flutter test` **1041 passed, 24 skipped, 0 failed**; release build (`app-prod-release.apk`) built and installed on the S23 with `adb install -r` many times. On the phone (screenshots, dark mode): 5x1 single book, the list at 5x6 with whole rows in the new order (92 %, 43 %, 23 %, 13 %, 5 %), the card at 5x3 (after re-adding) and 5x4/5x6 with Also reading rows at a fixed cover size, a row tap opening the book.
- **Acceptance:** HW2-1 met as changed (list, not a swipe, D2); HW2-2 met as changed (sizes per docs/10 §2.2); HW2-3 met as changed (parts and layout match; neutral colours, system fonts); HW2-4 tap opening the book checked on the phone; Read and Update use the same tested links (`widget_link_test`, "a widget's Read starts the timer"); HW2-5 the states exist but weren't seen on the phone (you're signed in with books); HW2-6 the widgets redrew on each launch of Chapter; HW2-7 met. **Not checked:** light mode and the largest font size on the phone (AC-G2); TalkBack (AC-G3).
- **Known limitations:** One UI ignores `maxResizeHeight`, so the card can be stretched past 5x4 (then more rows of covers, never bigger ones); at 5x6 with only 6 other books there's empty card under them; Also reading can't scroll (widgets can't scroll sideways, you chose to keep it); before Android 12 sizes are the layouts' fixed ones (not seen on a device).
- **Next:** HW4 (start, pause and stop in place, the live timer).
- **Chronicle (2026-12-13, for HW1–HW3):** Sprint 22 `SPR-50045930` (active; completed once merged), epic `EPIC-24827557` (in progress), stories `US-77813727` HW1, `US-98515680` Continue reading, `US-42544243` the card, `US-18376456` Shelf (all UNDER_REVIEW), HW4–HW6 in the backlog (`US-55919556`, `US-86197147`, `US-27074202`). Bugs fixed: `BUG-35251887` Page Not Found, `BUG-27946575` idle tap, `BUG-20986967` huge covers, `BUG-09440429` placed at 5x4, `BUG-81455224` 5x1 scrolling. Open: `BUG-83143747` light mode, font and TalkBack, `BUG-65177418` states not seen, `BUG-19996329` card past 5x4, `BUG-79733469` shelf empty space. Report doc 54 `DOC-50581526`; docs 07 and 15 updated. docs/10 has no Chronicle mirror.

### HW3: Android Shelf widget (post-phase record)

- **Status: COMPLETED, in review** (2026-12-13), same branch, uncommitted. Git publishing authorization: NOT GRANTED.
- **What was built:** the Shelf widget (`ShelfWidget`, `ShelfWidgetConfigureActivity`, `widget_shelf.xml`, `widget_shelf_info.xml`), design A: shelf icon, name, count, "View shelf ›" and a row of covers drawn whole with rounded corners and "#n" series numbers. The shelf is picked when placed (native list, no Flutter start-up), kept per widget, changeable on Android 12+. Responsive (`ShelfWidget.layout`): 4 covers across at full width (3, 2 as it narrows); taller widgets add your other shelves below the chosen one (up to 6), from the top, shrinking covers a little when one more shelf almost fits. Neutral colours. Empty, deleted ("choose another") and not-yet-chosen states.
- **Deviations from the plan:** every shelf stays in the snapshot (already in the pre-phase record); "taller shows more shelves" instead of a grid of one shelf (your request, D6); neutral colours instead of the first cover's.
- **Files:** created `ShelfWidget.kt`, `ShelfWidgetConfigureActivity.kt`, `res/layout/widget_shelf.xml`, `res/xml/widget_shelf_info.xml`; modified `WidgetSnapshot.kt` (shelf books with series badges), `widget_snapshot_builder.dart` (series badges), the manifest, `styles.xml` (`WidgetShelfCell`, `WidgetConfigTheme`), `widget_strings.xml`.
- **Verification:** the same analyze, format and full test run as HW2 (1041 passed, 24 skipped). On the S23: one shelf at 5x2-ish with 4 covers, three shelves (Throne of Glass, Favourites, A Court of Thorns and Roses) stacked from the top at 5x6, neutral.
- **Acceptance:** HW3-1 met (order from the snapshot, which follows the app); HW3-2 Favourites is in the snapshot as the app has it (not toggled on the phone this session); HW3-3 states built, not seen on the phone; HW3-4 header and cover taps use the shelf and book links, whose Page Not Found bug was fixed in HW2 (not re-tapped on the shelf after the fix); HW3-5 the choice is stored per widget and survives the many reinstalls this session; HW3-6 met.
- **Known limitations:** once every shelf you have is showing, extra height stays empty; a thin strip remains under the last shelf when one more doesn't quite fit.
- **Next:** HW5 (iOS widgets) after HW4.
- **Chronicle:** see the HW2 record above (story `US-18376456`).

### HW1: Foundation (pre-phase record)

- **Status: COMPLETED, in review (not committed)** (2026-12-13), same branch, on top of the plan above. Started on your "Let's start", which answered the question about adding `home_widget`. The defaults for O1–O5 in docs/10 §10 stand.
- **Objectives:** the Dart side every widget needs, with no native widget yet: the `home_widget` dependency; a `WidgetSnapshot` and a pure builder (Continue reading books built the same way as Home's cards, the active session's clock, shelves with their covers, `defaultTimerMin`); a publisher that writes the snapshot when the library, progress, shelves, preferences or session change; a cover cache that downscales covers to files; widget links mapped to known routes; the snapshot and covers deleted on sign-out and account deletion; the `lastSessionUsedFocus` preference written when a session starts from the Read screen.
- **Out of scope for HW1:** the pre-rendered blurred backdrop (moved to HW2, where the Large layout that uses it is built and can be checked); Android and iOS widget code; background actions (HW4).
- **Acceptance criteria:** HW1-1 the builder gives the same books, order, titles, progress and meta lines as Home's Continue reading (tests); HW1-2 the active session's clock fields and state are in the snapshot; HW1-3 shelves (Favourites and your own) are in the snapshot in their app order, capped at 12; HW1-4 writes are debounced and skipped when nothing changed; HW1-5 sign-out and deletion clear the snapshot and covers (test); HW1-6 widget links open only known routes, anything else opens Home (tests); HW1-7 `lastSessionUsedFocus` is saved from the Read screen; HW1-8 analyze, format and the full test suite pass.
- **Risks:** the native side doesn't exist yet, so only Dart tests can verify the snapshot until HW2; a new dependency (pinned).
- **Implementation:** `features/home_widget/` (docs/10 §5.3). `buildWidgetSnapshot` makes Continue reading from Home's own `continueReading`, `cardData`, `editionProgressData` and `shelfCoverIsSquare`, so the words and numbers can't differ from Home. It adds the active session's clock (end time while running, time left otherwise) and Favourites plus your shelves in `orderShelfBooks` order (12 covers each). `WidgetSnapshotPublisher` waits for 500 ms of quiet, skips unchanged snapshots, fetches only missing covers (downscaled to 450 px, kept by a stable key), saves them before the snapshot, deletes unused ones, never retries a failed cover until something changes, and swallows its own errors. `homeWidgetSyncProvider` (the app root listens) feeds it, and clears everything once auth reports signed out (not at the launch moment before auth answers). `WidgetLinkListener` in the signed-in shell opens `chapter://` links: book, shelf, session, library, progress; anything else opens Home. The Do Not Disturb choice is remembered in a local flag (`lastSessionUsedFocusFlag`): set when DND turns on, cleared when turned off or when the Read screen starts without it; Home's Read leaves it alone. Store and link source exist on Android only; iOS waits for its App Group (HW5).
- **Deviations from the plan:** (1) `lastSessionUsedFocus` is a local per-device flag, not a synced preference: DND access is per device, and a synced field would have needed a Firestore rules change. (2) Every shelf is written until HW3 (the native side doesn't record which shelves are shown yet). (3) Plain classes instead of Freezed for the snapshot. (4) The pre-rendered backdrop and cover palette move to HW2. (5) The progress link is `chapter://progress/<id>`, not a `/home?progress=` query.
- **Bug found by the tests:** a widget tap arriving while the app was idle waited for some other redraw before opening (a post-frame callback with no frame asked for); it now asks for a frame.
- **Files created:** `app/lib/features/home_widget/domain/widget_snapshot.dart`, `app/lib/features/home_widget/application/{widget_snapshot_builder,widget_snapshot_publisher,widget_ports,widget_link,home_widget_providers}.dart`, `app/lib/features/home_widget/data/home_widget_store.dart`, `app/lib/features/home_widget/presentation/widget_link_listener.dart`, `app/test/helpers/fake_widget_store.dart`, `app/test/features/home_widget/{widget_snapshot_builder,widget_snapshot_publisher,widget_link,home_widget_flow}_test.dart`. **Modified:** `app/pubspec.yaml`, `app/pubspec.lock` (`home_widget` ^0.10.0, resolved 0.10.0), `app/lib/app/app.dart`, `app/lib/app/router/scaffold_with_nav.dart`, `app/lib/core/database/app_database.dart` (`clearFlag`), `app/lib/features/reading/application/session_controller.dart`, `app/lib/features/reading/presentation/session_flow.dart` (`focus` is now `bool?`), `app/test/features/reading/session_flow_test.dart`, `docs/10-home-screen-widgets.md`, this file. No files deleted; no server, rules, schema or native change.
- **Verification:** `flutter analyze` no issues; `dart format --set-exit-if-changed lib test` clean; full `flutter test` **1003 passed, 24 skipped, 0 failed**. New tests: builder (8: Home's words and order, cap 10, edition rows, square audiobook, running, paused and ended session, shelves order and cap, nothing about the account in the JSON, cover keys); publisher (6: debounce, unchanged skipped, covers before snapshot and removal, failed cover, clear, failing store); links (2); app flow (4: snapshot with cover, cleared on sign-out, tap opens the book and the launch link a tab, unknown link opens Home); session flow (DND remembered only when on; forgotten when the Read screen starts without it). HW1-1 to HW1-8 met. Not verifiable yet: the native side reading the snapshot (HW2).
- **Known limitations:** nothing visible until HW2; changes synced while Chapter is closed reach the widget when it next opens (O4); covers over 8 MB, or not http(s), are skipped (the widget draws a monogram).
- **Next:** HW2 (Android Continue reading, read-only) and HW3 (Android Shelf widget), which can run in parallel.
- **Mid-phase install (your request, 2026-12-13):** a prod release APK of the work at that point (before the DND flag, tests and the link fix) (`APP_CHECK_DEBUG=true`, Google client id) was installed over the app on the Galaxy S23 with `adb install -r` at 01:01 IST (app data and App Check token kept). It launched and is running, with no crash in the device log. No widget exists yet, so nothing new is visible. `flutter analyze`: no issues. Tests not yet written or run.

## Series order: parts entered as main books, and novellas in place (pre-phase record)

- **Phase:** fix to Phase 10 (series). **Status: COMPLETED, in review (not committed)** on `claude/series-book-count-mismatch-50d75d` from `main` at `c8c5c9d`. Working tree clean at start; nothing staged.
- **Problem (your report, 2026-12-12):** A Song of Ice and Fire showed 4 of 5 books in the library with all 7 volumes on the shelves. Production (read-only, with your permission): Chapter's catalogue had the two halves of books 3 and 5 as separate main books at 3.1/3.2 and 5.1/5.2, with no single volume. Series progress rounds positions and keeps the first book at each whole number, so 3.2 and 5.2 were dropped; your Dance copies (older Hardcover records) matched nothing. You added the two single volumes and linked the halves as parts, which fixed your series without code.
- **Objectives (your requests, 2026-12-12):** (1) main books sharing a whole number with no book at that number, and titles alike before the colon, count as the parts of one book; (2) a main book at a fractional number (e.g. a novella at 4.5) keeps its own place instead of rounding into book 5; (3) the series page lists numbered novellas and extras in the reading order at their number, not in a separate section.
- **Scope:** app only (`series_progress.dart`, `series_titles.dart`, `series_screen.dart`). No server, catalogue, schema or rules change.
- **Acceptance criteria:** AC1 3.1/3.2 main books with no book 3 count once, read when both are, in the library when either is; AC2 a lone main 4.5 stays its own book and book 5 is still shown; AC3 unrelated main books at 4.5 and 4.7 aren't merged; AC4 on the series page, extras with a number sit in the reading order by number, extras with none stay under Novellas and extras; AC5 the book count and progress bar still count main books only; AC6 analyze, format and the series tests pass.
- **Risks:** the title match before the colon is a heuristic; reading order now mixes extras with main books, so the card must still say which is a novella.
- **Added during the phase (your request, 2026-12-12):** the All series page can be pulled down to refresh, like every other screen (the shared `RefreshEverything`). AC7: pulling it shows the indicator.
- **Changed during the phase (your decision, 2026-12-12):** novellas and extras with a number **count as books of the series** everywhere series progress shows (All series, Home, the series page's progress card and book count): a series of 5 books and 2 numbered novellas is "x of 7", and is completed only when the novellas are read too. Extras without a number stay off. This replaces AC5 (count and bar were main books only). AC8: a numbered novella gets a segment at its number and counts towards total, read and completion; a main book and a novella at the same whole number keep the main book; parts of a book are still one.
- **Follow-up (your requests and answers, 2026-12-12, after PR MatrimPathak/chapter#37's push):** (1) a book 0 or a book at a fraction (a novella at 0.5 or 4.5) can be read whenever: unread, it neither puts a series out of order nor is offered as next once a whole-numbered book above 0 is started; read early, it isn't "later" either; it's what's left to read once every other book is. Before, only book 0 was, so book 1 being read with 0.5 unread was Read out of order. (2) On the series bars, a book published in parts is one segment split into its parts, each filled as far as the reader is; always split, even with the single volume on the shelf (filled in turn by its progress); still one book in the counts. Unnumbered extras stay off the bar. AC9: book 1 being read with 0.5 unread is In progress; a whole-numbered book read early is still out of order. AC10: parts and single volume draw as described; parts entered as main books (3.1/3.2) split the same way.
- **Follow-up (your request, 2026-12-12):** on the All series page, Did not start and Completed are listed alphabetically (case ignored); In progress and Read out of order keep their order, and Home's series cards keep most recently touched first. Test: `series_list_order_test.dart`.
- **Fix (your report, 2026-12-12):** pulling All series did nothing visible: the spinner stopped at once (the pull waited for nothing), and nothing new showed until all 61 series had been fetched again one at a time, so a renamed series changed only "after a while". Now each series shows as soon as its new copy arrives, the copy shown before stays until then (`seriesCatalogProvider` is a stream, with the last copies kept for the app's life), and the pull's spinner waits until every series has been asked for (90-second cap). A series that still fails keeps its earlier copy. The per-reader limit of 60 lookups a minute doesn't apply to Chapter's own series, so it wasn't the cause for an admin. Test: the All series pull keeps the old name until the new copy comes, and the spinner waits.
- **Implementation:** `SeriesProgress.from` now builds its books with `_books`: a main book at a whole number is one book; main books at fractions of the same number, with no book at it and the same title before the colon (", Part N" ignored), become the parts of one book (`partsOnly`), read when every part is, in the library when any part is, named by the shared title once finished; any other fractional main book keeps its own number (`SeriesBook.position` is now a `num`). On the series page, `SeriesFacts.order` is the reading order with numbered novellas and extras placed by number, labelled "Book 4.5 · Novella or extra"; extras without a number stay under Novellas and extras. Numbered novellas and extras count as books in series progress (All series, Home, the series page's progress) and in the series page's book count; extras without a number, and a stray part, don't. A main book wins over an extra at the same whole number; only main books are grouped into parts.
- **Files modified:** `app/lib/features/series_progress/domain/series_progress.dart`, `app/lib/features/series_progress/presentation/series_progress_section.dart`, `app/lib/features/catalog/presentation/series_screen.dart`, `app/test/features/series_progress/series_progress_test.dart`, `app/test/features/series_progress/series_progress_flow_test.dart`, `app/test/features/catalog/discovery_flow_test.dart` (its old "extras after" test now checks the new order), this file. No files created or deleted; no dependency, server, schema or rules change.
- **Verification:** `flutter analyze` no issues; `dart format --set-exit-if-changed` clean; full `flutter test` before pull to refresh: 964 passed, 24 skipped; after it, the series progress tests (55) passed. After counting novellas: analyze no issues, format clean, full `flutter test` 965 passed, 24 skipped. AC1-AC7 are covered by tests. Prod release APK (`APP_CHECK_DEBUG=true`, Google client id) installed on the Galaxy S23 at 19:27 IST. `flutter install` uninstalled the old app first, so the phone's local data was cleared: sign in again and the library syncs back from Firestore. Next time, install with `adb install -r` to keep it. After the change to count novellas, a new build was installed over the app (`adb install -r`, data and token kept) at 19:38 IST; you confirmed novellas show on the All series page. The phone's new App Check debug token was registered for chapter-reads-prod at your request ("Samsung S911B (2026-12-12 evening reinstall)"); the older Samsung tokens are unused.
- **Known limitations:** parts entered as main books whose titles differ before the colon aren't grouped (on purpose, so unrelated novellas aren't merged). Your two Dance copies are older Hardcover records; they now match Chapter's parts by ISBN on the server, not by anything in this change.

## Session screen in the cover's colours (pre-phase record)

- **Phase:** UI follow-up to Phase 8 (reading sessions), with the Spotify fix below. **Status: COMPLETED** on `claude/wizardly-lovelace-6b5cf5` from `main` at `6b52203`.
- **Objectives (your request, 2026-12-11):** theme the session page from the cover of the book being read, as the book page is, and the Spotify widget from the track's artwork.
- **Scope:** the timer and the summary after it (app only). The existing `CoverThemed` is reused: no new dependency, server or data change. Layout stays as it is.
- **Acceptance criteria:** AC1 the page, ring, pills and buttons use the book cover's colours; AC2 the Spotify card uses its artwork's, or the book's when there is none; AC3 no cover, or one that fails, keeps the normal theme; AC4 a new track doesn't flash back to the book's colours while its own load; AC5 the timer, polling and typed summary values survive the colours arriving; AC6 text contrast stays WCAG AA; analyze, format and full tests pass.
- **Added during the phase (your request):** the card with the book's cover, title and author looks like Home's Continue reading card: tinted, its blurred cover behind, and a progress bar with the page label. AC7: it shows the position in the edition being read, and its skeleton is the same size.
- **Risks:** the two palettes sit next to each other and may clash for some pairs of covers.

## Spotify widget misses music and playlists (pre-phase record)

- **Phase:** bug fix to Phase 11, Spotify linking (Tier B). **Status: COMPLETED** on `claude/wizardly-lovelace-6b5cf5` from `main` at `6b52203`. Working tree clean at start; nothing staged.
- **Objectives (your report, 2026-12-11):** with music playing on the Samsung, the session screen's Spotify card said nothing was playing, and choosing a playlist only said "Open Spotify on one of your devices, then try again".
- **Findings:** production request logs show Spotify answering every now-playing call without a track until 05:42:20 UTC, and all 6 playlist starts refused, while playlists loaded. You confirmed the phone uses the linked account. Polling paused for a minute (Chapter off screen) and the first poll after it, 05:43:22, had the track, on the same server revision. Likely cause, not proven: Spotify had dropped the phone as an active device, and opening its app brought it back. Chapter can't see a phone Spotify doesn't report; its own fault is giving no way out. Separately, podcasts and ads are shown as nothing playing.
- **Scope:** the card's empty state and failure messages, each with a way to open Spotify; a refused playlist can be opened in Spotify; podcasts shown and ads told apart from silence (server and app). **Not in scope:** Spotify's Android SDK or reading Android's media sessions (new dependency or permission, your decision); device lookup by the server (needs a new Spotify permission and relinking, and nothing shows the phone would have been listed).
- **Added during the phase (your report, 2026-12-11):** audiobooks played in Spotify show nothing. The server asked for music tracks only, so chapters came back empty; the logs show the card going blank from 05:45:48 UTC. **Acceptance criteria:** AC1 a track, podcast or audiobook chapter Spotify reports is shown. AC2 when Spotify reports nothing, the card says so as Spotify's answer and opens Spotify; on return it checks again at once. AC3 a playlist starts, or the message says why not and opens that playlist in Spotify. AC4 an ad isn't called nothing playing. AC5 old app with new server and new app with old server both work. AC6 analyze, format, full app tests and functions checks pass.
- **Dependencies:** a functions deploy for podcasts and ads, which needs your approval. **Risks:** music can still be missing from the card until Spotify is opened.

## Skeletons that match what they stand in for (pre-phase record)

- **Phase:** UI follow-up across the app. **Status: COMPLETED, in review** on `claude/skeleton-loading-consistency-b70d59` from `main` at `c09edb4`. Working tree clean at start; nothing staged. (This record was written after the work rather than before it; a process slip, noted here.)
- **Objectives (your request, 2026-12-11):** every loading skeleton matches its loaded counterpart exactly, and sections that had no loading state get one.
- **Scope:** the app (not the admin website): Home, Read, Session, Discover, Wishlist, Library, Shelves, Shelf, book page, author, series, series progress, Notes, the book's notes, Goals, Insights, Search, cover picker, Spotify playlists and the in-app admin.
- **Acceptance criteria:** each skeleton is built from the same cards, padding, gaps and sizes as the real widget, with text lines as tall as the text at the reader's text size; the session screen, the book's notes, Home's goals and the timer's book no longer appear from nothing; tests measure the skeletons against the real widgets at 1×, 1.3× and 2× text; analyze, format and tests pass.
- **Risks:** a skeleton can only match one shape of content (e.g. a one-line title); text that wraps, or a section that turns out empty, still changes the layout when it arrives.

## Edition page counts follow the catalogue (pre-phase record)

- **Phase:** fix on `claude/back-home-wishlist` (PR MatrimPathak/chapter#34). **Status: COMPLETED, in review (not committed).** Two requests that arrived during it, pull to refresh everywhere and saving several editions from one Update sheet, were added to this phase. Uncommitted on the branch before this: the square Continue reading cover and the ISBN-ending labels (awaiting your approval).
- **Problem (your report, 2026-12-11):** Throne of Glass's Kindle edition was changed from 428 to 404 pages in the admin. The book page's details show 404, but its progress card and Home's Continue reading still use 428.
- **Cause:** each edition on the shelves keeps a copy of its page count and listening time, taken when it was added, and nothing updates it. Each progress entry also stores a percentage worked out from the length at the time.
- **Plan:** (1) when a book's catalogue record is loaded (book page, and the books in progress when Home opens), copy any changed page count or listening time to the reader's editions and the shelf entry; the reader's own overrides still win. (2) Work out the percentage of page and time positions from the edition's current length when progress is shown, so 235 of 404 shows as 58%.
- **Acceptance criteria:** after an admin change, the book page's progress and Home show the new total and percentage; overrides are kept; tests for both; analyze, format and full tests pass; checked on the Samsung.
- **Risks:** writing reader data on load (only when values differ, so no write loops); a book that changed length can cross 100% or finish differently (clamped to 0–100%).

## Back goes Home, and a wished book already on the shelves (pre-phase record)

- **Phase:** UI follow-up on `claude/continue-reading-redesign-e29b90` (PR MatrimPathak/chapter#33). **Status: COMPLETED, in review** on `claude/back-home-wishlist` from `main` at `14fc752`. Working tree clean at start (`25010d2`); nothing staged.
- **Objectives (your requests, 2026-12-10):** (1) Home stays the default tab, and Back on another tab's first screen goes to Home instead of closing the app. (2) Find why *The Fellowship of the Ring* is on the wishlist and in the library at once, and fix it.
- **Findings:** the app already opens on Home. The wishlist hides a book only when the same catalogue record (`workId`) is on the shelves; Fellowship exists as several records (e.g. Book 2 of the Seven Book Edition), so a wished record and a shelved record of the same book both show.
- **Acceptance criteria:** Back on Library, Discover, Reading or Profile's first screen opens Home; inside a tab Back still steps back through that tab first; on Home, Back leaves the app as before. Wishlist behaviour per your decision. Tests for both; analyze, format and the affected tests pass.
- **Risks:** the shell's Back handling must not swallow Back inside a tab's own pages or sheets; matching books across records by title and author can join two different books with the same name.

## Continue reading and Update progress redesign (pre-phase record)

- **Phase:** UI follow-up to Phase 4 (reading progress) and Home. **Status: COMPLETED, in review** (see history) on `claude/continue-reading-redesign-e29b90` from `main` at `b342d32`. Working tree clean at start; nothing staged.
- **Objectives (your design, 2026-12-10):** Home's Continue reading card shows the book's furthest progress across editions, then one row per edition read in this read-through (format, `pages read/total` or `listened/total`, own bar). The Update progress sheet picks an edition by chip; Page/Percent for print and ebooks, Time left/Percent for audiobooks; steppers −10 −1 +1 +10 (pages or percent) and −1h −10m −1m +1m +10m +1h (time left or percent); a slider; Save.
- **Your decisions:** rows only for editions with progress in this read; editions are independent (updating one never moves another); audio is entered as time left, shown as listened/total; Home featured card only; the sheet offers every edition of yours, the last-updated one selected; saving makes that edition active (Read starts there); the furthest edition is the book's progress everywhere; steppers follow the selected mode.
- **Expected implementation:** per-edition latest events per read-through in the library repository, the read-through's progress = the furthest of them (TD-75); `recordProgress` takes an edition and switches the active edition with the same write; card rows in the design system's `ContinueReadingCard`; edition chips and the new steppers in the progress sheet and `ProgressForm`; a session starts from its edition's own position.
- **Acceptance criteria:** card and sheet as above; a lower update in one edition doesn't lower the book's progress while another edition is further; correcting an edition downwards works; tests for the furthest rule, the edition switch on save, the card rows and the sheet's chips and steppers; `flutter analyze`, `dart format` and the affected tests pass.
- **Dependencies:** none (no schema, rules or functions change: events already carry `editionId`).
- **Risks:** "furthest" changes the progress shown in the library, sorting and the session's starting point; `ProgressForm` is shared with the session summary, which gets the new audio and stepper controls too; goldens of the card change.

## Audiobook covers keep their shape, language names and illustrators in the admin (pre-phase record)

_Started 2026-12-10 on `claude/busy-ellis-da6204` from `main` at `be68d96` (clean tree). Kept apart from Published in parts (PR 31, `claude/published-in-parts`). Status: **COMPLETED WITH WARNINGS**, in review (see history)._

- **Asked for:** Audible and other audiobook covers are square (1:1), but every cover is forced into the 2:3 portrait frame, so they are cropped. Show them square on the app's book page (header and Change edition) and on the admin website's book and edition pages. Added during the phase: the admin pages show "en" instead of "English"; make that consistent. Then: a new edition added in the admin doesn't take the main edition's illustrators.
- **Scope:** `BookCover` and `BookGridCard` gain a square shape; the book page decides it from the shown edition's `format` (`audiobook`, `audible`). The app's admin edition list and cover previews follow, as they use the same widget. The admin website's edition rows and edition form previews. Language names instead of codes on the website's edition rows, and a language list instead of a typed code in both the website's and the app's existing-catalogue book form. **Not in scope:** other screens (shelves, Home, series), which show the book's cover rather than an edition's; reading an image's real size.
- **Acceptance:** AC1 an audiobook edition's cover is square and uncropped on the book page, and the header still looks balanced. AC2 Change edition shows each edition in its own shape, with titles lined up. AC3 print and ebook covers are unchanged. AC4 the admin website shows audiobook edition covers square. AC5 no admin page shows a bare language code where a name is known. AC6 widget tests for the square-or-portrait choice; analyze, format and the full app suite pass; the website's tests, lint, types and format pass.
- **Dependencies:** none; no functions or data change. **Risks:** an audiobook edition whose `format` was saved as something else (for example `other`) stays portrait. ASIN alone isn't used, because Kindle editions have one too.

## ASIN and audiobook length — pre-phase record

_Started 2026-12-07 on `claude/book-details-redesign-4a68d3`, with the work below still uncommitted. Status: **COMPLETED WITH WARNINGS**, in review (see history)._

- **Asked for:** Audible editions identified by ASIN; no pages on audio editions; hours and minutes as one field. You confirmed ASIN for Audible and Kindle, then that both show only the ASIN, with no ISBN.
- **Scope:** Chapter's own catalogue on the server (`asin` per edition, unique, searchable), the admin website's and the app's edition forms, the website's phone preview, and the app's book page (ASIN and Length in Details).
- **Acceptance:** Audible and Kindle show only ASIN, other formats only ISBN; audio formats show Length and no Pages; an ASIN is checked, refused when another edition has it, freed when removed, and finds its book.
- **Risk:** the admin website deploys on merge but functions are deployed by hand. Until the functions are deployed, the server drops an ASIN without an error, so deploy functions first.

## Use Chapter's catalogue in your own app (phase record)

_Started 2026-12-07 on `claude/book-details-redesign-4a68d3`, with the book page tidy-up. Status: **COMPLETED WITH WARNINGS**, in review (see history)._

- **Your request:** a toggle, preferably on the Admin page, to use the in-house catalogue or the existing one.
- **Your decisions:** it applies only to your account; a book you haven't added falls back to the existing catalogue with a warning that it isn't in the in-house one.
- **Scope:** `adminCatalogSource` and the admin reader layer on the server; the switch on the app's Admin page; the notice on the book page and the scan result. **Not in scope:** readers seeing the catalogue; moving books on your shelves to Chapter's copies; a switch on the admin website.
- **Acceptance criteria:** AC1 the setting is per admin and ignored for everyone else. AC2 your books come first in search and scan, without duplicates. AC3 a missing book falls back and says so. AC4 your books still open after switching back. AC5 checks pass.
- **Dependencies:** a functions deploy, which needs your approval. **Risks:** admins' catalogue calls cost a few more Firestore reads.

## Book page tidy-up (pre-phase record)

_Started 2026-12-07 on `claude/book-details-redesign-4a68d3` from `main` at `28a70ba` (clean tree). Status: **COMPLETED**, in review (see history)._

- **Your request:** move Report a problem, Edit book, Merge a duplicate, Copy book id and Change cover to the ⋮ menu; drop Add audiobook edition (Your editions adds any format); notes at the bottom; pages in Details; no edition line between the shelf and Start reading; shelf, Start reading and remove (icon only) in one line.
- **Scope:** the app's book page, and the admin website's phone preview that mirrors it. **Not in scope:** functions, data.
- **Acceptance criteria:** AC1 everything above is where you asked. AC2 Report a problem is still there for a book not in the library. AC3 an audiobook added under Your editions can be read in. AC4 no overflow on a small phone or at 200 % text. AC5 analysis, formatting and tests pass.
- **Dependencies / blockers:** none. **Risks:** adding an edition doesn't switch to it, as Add audiobook edition did; Change edition does.

## Admin website: deploy on merge (pre-phase record)

_Started 2026-12-07 on `claude/admin-web-deploy-action` from `main` at `644da2b`. Status: **COMPLETED WITH WARNINGS**, in review (see history)._

- **Your request:** "Why is it not a github action that runs after the website code is merged?", then "Yes, deploy on merge".
- **Scope:** a workflow that checks `admin-web/` on pull requests and deploys it to `chapter-admin` on merge, with no stored key; setup instructions. **Not in scope:** deploying functions or rules; staging.
- **Acceptance criteria:** AC1 pull requests touching the site run formatting, lint, types, tests and build. AC2 a merge deploys only that site, after the same checks. AC3 empty settings stop it before deploying. AC4 only this workflow on `main` can sign in.
- **Dependencies:** your one-time setup (docs/09). **Risks:** website code that needs new functions goes live before they do, unless those are deployed first.

## The app's admin matches the website (pre-phase record)

_Started 2026-12-06 on `claude/book-form-inconsistencies-ef4b6e` from `main` at `423ba73` (clean tree). Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request:** the website's and the app's Add a book forms don't match; the app has no Add an author or Add a series; the app has no Your books, Series and Authors pages.
- **Scope (app only; the website and the functions already have all of it):**
  1. **Your catalogue in Admin:** Your books, Authors and Series rows with their counts (`adminStats` already sends `chapterAuthors` and `chapterSeries`). Each opens a searchable list (`chapterFind`, newest first when empty) with an Add button.
  2. **Book form like the website's:** title, subtitle, authors picked from your catalogue as you type (with "Add “…” as a new author" opening the author form), first published, cover link with a preview, genres, tropes and moods as chips (";" or Enter), description, series rows (series picked the same way, number, main/extra/auto), and editions: on add, as many as you like (title, subtitle, format, ISBN, publisher, published, pages, language, audiobook length for audio formats, cover, narrators for audio, illustrators, translators, description); on edit, the editions listed with edit, remove and add, and the default edition. Delete with a confirmation.
  3. **Author form:** name, tells them apart, photo link with a round preview, photo credit, born, died, bio, plus their books. **Series form:** name, every book is out, main books planned, description, plus its books in order. Both can be deleted when no book names them.
  4. The app's old Add a book (single edition, typed names) goes; correcting a Hardcover book stays as it is.
- **Not in scope:** a rich-text editor in the app (descriptions and bios are plain text; formatting made on the website is kept unless the text is changed in the app, which then saves it as paragraphs); the website's phone preview (the app is the phone); merging or reports changes.
- **Acceptance criteria:** AC1 the app sends the same fields as the website for books, editions, authors and series (unit tests on the builders). AC2 the lists, pickers and add-new flow work (widget tests with a fake remote). AC3 `flutter analyze`, `dart format` and `flutter test` pass.
- **Dependencies:** the deployed `chapter*` callables (deployed 2026-12-06 with `fdc2d7a`). **Risks:** plain-text editing replaces website formatting when changed (warned in the form). **Blockers:** none.

## Admin website: pill fields grow, and the phone preview shows editions (pre-phase record)

_Started 2026-12-07 on `claude/admin-genres-field-scroll-5f23ac` from `main` at `25b1dba`. Status: **COMPLETED**, in review (see history)._

- **Your request:** pasting a long run of genres makes the field scroll sideways, again after every ";", and on a trackpad that can send the browser back a page. The field should expand so ";" can be typed wherever it's needed. Added while in progress: "In the preview we do not show the editions of the books."
- **Scope:** `pillInput` in `admin-web/` (genres, tropes and moods on the book form). The box wraps and grows, and the cursor stays where you were after a pill is made. The book's phone preview lists every edition. **Not in scope:** splitting genres automatically; the app's admin; the author and series pickers.
- **Acceptance criteria:** AC1 long text wraps with no sideways scrolling. AC2 typing ";" inside the text makes a pill and leaves the cursor at the start of what's left. AC3 ";", Enter, Backspace and × work as before. AC4 the preview shows every edition that isn't blank, the default one first, with what the app's Add to library sheet shows. Tests, types, lint and formatting pass.
- **Dependencies, risks, blockers:** none.

## Chapter's catalogue, part 4: the book form you asked for (pre-phase record)

_Started 2026-12-05 on `claude/isbn-conflict-admin-panel-cfa5fc`, on top of the earlier phases (unstaged). Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request (after trying it in the test environment):** no "First edition": a book has several editions, each with its own title, subtitle, description, language, ISBN, format, publisher, cover, published date and pages. Pick authors and series from a dropdown as you type, with an "add" option that opens the add-author/add-series form in a modal. No box sets. Rich-text descriptions with every option. Genres, tropes and moods as pills, made when you type ";". The cover preview back. A phone preview of the page in the empty space on the right.
- **Scope:**
  1. **Editions:** each edition gains title, subtitle and a description (empty ones fall back to the book's). The add page has an Editions section where you add as many as you like before saving; `chapterUpsertBook` takes `editions[]` (still `edition` for the app).
  2. **Rich text:** book, edition and series descriptions and author bios get a rich-text editor (headings, bold, italic, underline, strikethrough, bulleted and numbered lists, quote, link, alignment, horizontal rule, clear formatting, undo/redo). It is stored as a structured document (`descriptionRich` / `bioRich`: blocks and marks from a fixed list, links https or mailto only) that the server checks against a schema, never as HTML, and the plain text is derived into `description` / `bio`, so search and plain readers keep working. A plain description (the app sends one) becomes paragraphs.
  3. **Pills:** genres, tropes and moods are three pill fields; ";" or Enter makes a pill; × removes it. The data's `tags` becomes `tropes` and `moods`.
  4. **Pickers:** authors (several) and each series are chosen from a dropdown that searches your catalogue as you type; the last option adds a new one in a modal with the full author or series form, then selects it. Books are saved with the ids picked.
  5. **No box sets:** the series "Shown as" label goes; a series entry is a series, a number and main/extra.
  6. **Cover previews** beside every cover link (book and edition).
  7. **Phone preview:** on wide screens, a phone-sized preview of the book page as the app shows it (cover, title, authors, series, pages and year, About this book, genre pills, Details from the default edition), updating as you type.
- **No new dependencies:** adding a rich-text editor library and an HTML sanitizer was refused by the permission check, so the editor is built on the browser's own editing and the stored format is a checked document rather than HTML.
- **Not in scope:** the app showing rich text (it shows the plain text until the switch-over); copying Hardcover books in.
- **Acceptance criteria:** AC1 several editions with their own title, subtitle and description are saved on add and edit (unit tests). AC2 a rich document outside the schema (unknown blocks or marks, `javascript:` links) is refused, and the plain text is derived (unit tests). AC3 pills, pickers and the add-new modal send the right fields (view tests). AC4 the phone preview follows the form (view test). AC5 it works in the test environment. AC6 lint, typecheck, tests, emulator suites, build, `flutter analyze` and `flutter test` pass.
- **Risks:** the editor relies on the browser's `execCommand`, which is old but supported everywhere; what it produces is converted through an allow-list, so nothing outside the schema is ever saved or shown. **Blockers:** none.

## Staging environment (pre-phase record)

_Started 2026-12-05 on `claude/isbn-conflict-admin-panel-cfa5fc`, on top of the catalogue phases (unstaged). Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request:** a test environment to try changes before deploying to production and merging.
- **Scope:**
  1. A staging Firebase project, proposed ID `chapter-reads-staging` (you create it; I can't create accounts). `.firebaserc` gets a `staging` alias.
  2. Deploying to the right place: the admin website's Hosting build picks its settings from the project being deployed to (staging or production), and refuses an unknown project, so a staging deploy can't ship production settings or the reverse.
  3. Admin website: `.env.staging` (public values only), `npm run dev:staging` and `npm run build:staging`.
  4. App: a `staging` build (`--flavor staging -t lib/main_staging.dart`): Android app id `com.chapterreads.chapter.staging` named "Chapter Staging", so it installs beside the real app; its own Firebase options file, which stops with a clear message until the staging values are filled in; no telemetry.
  5. `docs/08-staging.md`: creating the project, the one-time setup, and the "staging first, then production, then merge" checklist.
- **Not in scope:** creating the project, its apps, secrets or the first deploy (yours, and deploying needs your approval); an iOS staging scheme (iOS runs the staging entry point with the production bundle id, registered in the staging project too); copying production data.
- **Acceptance criteria:** AC1 the Hosting build chooses staging settings for the staging project, production settings for production, and fails for any other (unit test). AC2 the staging app config has no telemetry and isn't the emulators (Flutter test). AC3 an unfilled staging options file fails with instructions (Flutter test). AC4 lint, typecheck, tests, build, `flutter analyze` and `flutter test` pass.
- **Dependencies:** none. **Risks:** the project ID may be taken (then I swap it in four places); staging needs its own secrets (Hardcover token etc.) before functions deploy. **Blockers:** the staging project doesn't exist yet.

## Chapter's catalogue, part 3: the open items (pre-phase record)

_Started 2026-12-05 on `claude/isbn-conflict-admin-panel-cfa5fc`, on top of parts 1 and 2 (unstaged). Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request:** "Do number 6": the open items left by part 2.
- **Scope:**
  1. **Deleting.** `chapterDeleteBook` removes a book and frees its ISBNs in one transaction. `chapterDeleteAuthor` / `chapterDeleteSeries` remove an author or series only when no book names it (otherwise refused, saying how many do). Delete buttons, with a confirmation, on the website's book, author and series pages.
  2. **Two people with the same name.** An author can be added on its own even if one of that name exists, with a short "tells them apart" note (e.g. "the historian"). A book's author or series may be sent as a name or as name + id (or "new"). A typed name that matches more than one record is refused with the choices; the website then asks which one (or someone new) and saves again. Names already linked on a book keep their link.
  3. **Narrators, illustrators and translators** on each edition (`contributors: [{name, role}]`), searchable, edited on the website's edition form and shown in the editions list.
  4. **The app's in-app Admin page** adds books to your catalogue (`chapterUpsertBook`) instead of the Hardcover catalog, and shows how many books your catalogue has. Correcting a Hardcover book from its page is unchanged.
  5. **End to end:** the admin website driven against the Auth, Firestore and Functions emulators with a signed-in admin.
- **Not in scope:** deploying the functions (needs your separate approval); readers seeing the catalogue (switch-over); picking between same-name authors inside the app (the app shows the message; the choice is made on the website).
- **Acceptance criteria:** AC1 deleting a book frees its ISBNs; an author/series with books can't be deleted, one without can (unit + emulator tests). AC2 a typed name matching two records is refused with both as choices; name + id links that record; "new" creates a second one (unit tests). AC3 contributors are saved, cleared and searchable (unit tests). AC4 the website sends the new inputs and shows the choice (view tests). AC5 the app's Add a book calls `chapterUpsertBook` with the right fields (Flutter test). AC6 adding, editing and deleting work on the website against the emulators. AC7 lint, typecheck, tests, emulator suites, build, `flutter analyze` and `flutter test` pass.
- **Dependencies:** parts 1 and 2. **Risks:** deleting is permanent (no undo); a confirmation guards it. **Blockers:** none.

## Chapter's catalogue, part 2: authors, series and editions (pre-phase record)

_Started 2026-12-05 on `claude/isbn-conflict-admin-panel-cfa5fc`, on top of part 1 (unstaged). Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request:** the catalogue needs everything the app shows: author bios, series information, genre pills, multiple editions.
- **What the app reads** (`app/lib/features/catalog/domain/catalog_models.dart`): book (title, subtitle, linked authors, description, first published, language, genres, series memberships with number, label and main/extra, cover, pages, default edition, editions); edition (format, ISBN-10/13, publisher, date, pages, audio length, language, cover); author (name, bio, photo, photo credit, birth and death dates, books); series (name, description, books in order, main-book count, completed, main author). Ratings and similar-books lists are readers'/Hardcover's data and are not kept by hand.
- **Scope:**
  1. `chapter_authors/{id}`: name, bio, photo link, photo credit, birth and death dates (searchable). `chapter_series/{id}`: name, description, completed (yes/no/unknown), planned number of books (searchable).
  2. Books link to them: typing an author or series name on a book links the existing record with that exact name, or creates it. Renaming an author or series updates the name on their books. A book can be in several series, each with a number, an optional label (e.g. "0.5", "1-3") and main/extra.
  3. Genres (pills) and tags (tropes and moods) on books.
  4. Editions: add, edit and remove each edition (all edition fields, audiobook length), and choose the default edition. Removing or changing an ISBN frees it in `chapter_isbn`.
  5. An author's books and a series' books in order are read from the books themselves (`authorIds`, `seriesIds`), so they can't drift.
  6. Callables: `chapterUpsertBook`, `chapterSaveEdition`, `chapterRemoveEdition`, `chapterUpsertAuthor`, `chapterUpsertSeries`, `chapterGet` and `chapterFind` (books, authors or series); they replace part 1's `chapterGetBook` and `chapterFindBooks` (never deployed).
  7. Admin website: Your books, Authors and Series pages (list and search); book page with editions; author page with photo and books; series page with its books in order.
- **Out of scope:** deleting books, authors or series; narrators/illustrators; readers seeing the catalogue (switch-over).
- **Acceptance criteria:** AC1 an author/series typed on a book is linked to the existing record or created (unit test). AC2 renaming an author or series updates their books (unit test). AC3 editions can be added, edited and removed; ISBNs follow (unit + emulator tests). AC4 an author's books and a series' books in order (main entries counted) are returned (unit test). AC5 genres, tags and several series per book are saved (unit test). AC6 the website pages call the right callables and render (view tests). AC7 lint, typecheck, tests, emulator suites and build pass.
- **Dependencies:** part 1. **Risks:** two authors with the same name get linked to one record (rare; the admin can rename one later); rename updates are one transaction per book (fine for hundreds, not tens of thousands). **Blockers:** none.

## Chapter's own catalogue plan (pre-phase record)

_Started 2026-12-05 on `claude/isbn-conflict-admin-panel-cfa5fc` from `main` at `7c680af`. Status: **COMPLETED WITH WARNINGS** (see history)._

- **Your request:** adding a book in the admin panel failed with "Another book already has this ISBN. Merge the two instead." because the books you add share one catalog and one ISBN index (`catalog_isbn`) with the books cached from Hardcover. You want your books kept as a separate database, built up slowly, that can later replace the Hardcover API; the Hardcover data stays exactly as it is.
- **Your decisions (2026-12-05):** a separate catalogue; admin-only for now (readers keep using the Hardcover catalog until a later switch-over phase); the books already added to the shared catalog stay where they are and the new catalogue starts empty.
- **Scope:**
  1. Server: new collections `chapter_works/{id}` (same shape as a catalog work, plus `createdAt/By`, `updatedAt/By` and `searchKeys`) and `chapter_isbn/{isbn13}` (`workId, editionId`), written in one transaction. An ISBN is refused only when another book in *your* catalogue has it. No provider ever reads or writes them, and the reader callables don't read them.
  2. Callables, all checking the `admin` claim: `chapterUpsertBook` (add or edit, same fields as `adminUpsertWork`), `chapterGetBook`, `chapterFindBooks` (an ISBN finds its book; other text matches the start of words in the title, subtitle, authors and series; empty text lists the newest).
  3. Rules: both collections closed to clients (already covered by the catch-all; made explicit and tested).
  4. Admin website: Add a book saves to your catalogue; a new Your catalogue page (newest first, search, open to edit); its own edit page (`#/book/<id>`). Find and edit (corrections to the Hardcover catalog) is unchanged. The ISBN conflict message names the book of yours that has it.
  5. At a glance: an "In your catalogue" count.
- **Out of scope:** readers seeing your catalogue (switch-over phase); the app's in-app Admin page (still adds to the shared catalog); deleting books or editions; copying Hardcover books into your catalogue; moving the books already added.
- **Acceptance criteria:** AC1 adding a book whose ISBN a Hardcover-cached book has succeeds and leaves `catalog_works`/`catalog_isbn` untouched (unit test). AC2 a second book of yours with the same ISBN is refused with a message naming the first (unit test). AC3 edit sends only changed fields and clears emptied ones; an added ISBN becomes a new edition (unit tests). AC4 find by ISBN, by word prefix across title/author/series, and newest-first listing (unit tests). AC5 non-admins are refused (unit test). AC6 the website calls the new callables with the right inputs (unit tests). AC7 `npm run lint`, `typecheck`, `test` pass in `functions/` and `admin-web/`, plus `npm run build` in `admin-web/`.
- **Dependencies:** none new. Live use needs a functions deploy (NOT GRANTED).
- **Risks:** word-prefix search is simple (no typo tolerance, one Firestore query on the longest word, then filtered); the app's in-app Admin page keeps adding to the shared catalog until it is changed too.
- **Blockers:** none for building.

## Book subtitle on the book page (pre-phase record)

_Started 2026-12-06 on branch `claude/book-subtitle-details-f95697` from `main` at `7bd7bf5`. Status: **COMPLETED** (see history)._

- **Request:** show the book's subtitle on the book details page, and leave it out when there isn't one.
- **Scope:** `book_detail_screen.dart` shows `CatalogWork.subtitle` under the title, trimmed, only when it isn't empty. Books added by hand already pass their subtitle through `manualWork`. No model, provider or backend changes.
- **Acceptance criteria:** a subtitle shows under the title; no subtitle, or a blank one, shows nothing and leaves no gap; analyze, format and the full `flutter test` pass.
- **Dependencies:** none. **Risks:** this reverses the 2026-11 decision to hide the subtitle, made because providers can store it in another language ("Flammen und Finsternis" on an English book). Wrong subtitles can now be fixed through the admin catalog overrides. **Blockers:** none.

## Admin website Dependabot alerts (pre-phase record)

_Started 2026-12-05 on local branch `claude/ecstatic-herschel-0f37a3` from `main` at `7c680af`. Status: **COMPLETED** (see history)._

- **Request:** fix the four open Dependabot alerts on `main`, all in `admin-web/package-lock.json`: #15 (high) `happy-dom` ≤ 20.14.6, SSRF via iframe and link stylesheet, GHSA-c8p4-j97h-3vg8, fixed in 21.0.0; #14 (high) `happy-dom` 17.0.0–21.0.3, unsanitized import alias leads to host code execution, GHSA-834v-8h66-3h79, fixed in 21.0.4 (both dev only, vitest's DOM); #13 (high) `@grpc/grpc-js` < 1.13.6, `getAuthContext` can report unauthorized certificates as authorized, GHSA-m9gg-hp2v-232j, and #12 (low) `@grpc/grpc-js` < 1.13.6, handler error messages sent to clients, GHSA-f596-whhp-79r4 (runtime, through `firebase` → `@firebase/firestore`, which pins `~1.9.0`; currently 1.9.16).
- **Scope:** `happy-dom` devDependency `^20.0.0` → `^21.0.4`; an `overrides` entry in `admin-web/package.json` raising `@grpc/grpc-js` under `@firebase/firestore` to the smallest fixed line, `~1.13.6` (same pattern as `functions/package.json`). No source changes.
- **Acceptance criteria:** lock file resolves `happy-dom` ≥ 21.0.4 and `@grpc/grpc-js` ≥ 1.13.6; `npm audit`, `npm run format:check`, `npm run lint`, `npm run typecheck`, `npm test` and `npm run build` pass in `admin-web/`.
- **Dependencies:** none new. **Risks:** `happy-dom` 21 is a major version (test environment only); `@grpc/grpc-js` 1.13 is outside Firestore's declared `~1.9.0` (used only by Firestore's Node build, not the browser bundle the site ships). **Blockers:** none.

## Dependabot alerts on `main` (pre-phase record)

_Started 2026-12-05 on local branch `claude/brave-euler-c66cc9` from `main` at `71bcf12`. Status: **COMPLETED** (see history)._

- **Request:** fix the two open Dependabot alerts on `main`, both in `functions/package-lock.json`: #10 (high) `minimatch` 11.0.5, quadratic compile time for long wildcard patterns, GHSA-cf2h-pxjq-68xw, fixed in 11.0.7 (dev dependency, through `@typescript-eslint/typescript-estree`); #11 (moderate) `fast-xml-parser` 5.12.0, ReDoS in the XML validator, GHSA-7cfw-w2rf-f3jc, fixed in 5.12.1 (runtime, through `firebase-admin` → `@google-cloud/storage`).
- **Scope:** raise each to the smallest fixed version: the existing `minimatch` override for `@typescript-eslint/typescript-estree` from `^11.0.1` to `^11.0.7`, and `fast-xml-parser` to 5.12.1 in the lock file (already allowed by `^5.3.4`). No app code, no other packages.
- **Acceptance criteria:** the lock file resolves `minimatch` ≥ 11.0.7 under `typescript-estree` and `fast-xml-parser` ≥ 5.12.1; `npm run lint`, `npm run typecheck` and `npm test` pass in `functions/`.
- **Dependencies:** none new. **Risks:** a lock-file refresh pulling in unrelated version changes (kept to the two packages). **Blockers:** none.
- **Change (2026-12-05, your request "Yes, fix them here", COMPLETED):** also fix what `npm audit` still reports in `functions/`, again at the smallest fixed version: `minimatch` 11.0.7 → 11.0.10 (GHSA-c859-jr93-m5j4, GHSA-hqmv-qgp3-jx75 fixed in 11.0.8; GHSA-3924-r96c-gp9w fixed in 11.0.10) by raising the override to `^11.0.10`; `cross-spawn` 7.0.6 → 7.1.1 (GHSA-ghv9-86vm-4v8m, GHSA-m6qr-m48x-3xhh, GHSA-w3gc-668g-rf8f; dev, through ESLint; within ESLint's `^7.0.6`); `websocket-driver` 0.7.5 → 0.8.3 (eight advisories, last fixed in 0.8.3; through `faye-websocket` ≥ 0.5.1, used by Firebase Realtime Database clients). Acceptance: `npm audit` reports no vulnerabilities; lint, typecheck and tests pass. Risk: `websocket-driver` 0.8 is a minor version jump in a runtime path (Admin SDK's Realtime Database client, which Chapter doesn't use).

## Discover, wishlist and admin plan (pre-phase record)

_Started 2026-12-04 on branch `claude/book-app-features-roadmap-778c05` from `main` at `71bcf12`. Status: **COMPLETED WITH WARNINGS** (see history). One phase, by your decision._

- **Your requests:** (1) ISBN search and scan say whether the book is already in your library, and show only View book when it is. (2) Home recommendation changes instead of showing the same book. (3) Continue Reading on Home uses the book cover, blurred, as its background. (4) Goals move to the bottom of Home, just above the stats. (5) Library filter pills get space below them. (6) Books show their series number. (7) A wishlist of books you want to buy, with store links for your country. (8) A Discover tab. (9) An admin section to maintain Chapter's own book database.
- **Your decisions (2026-12-04):** wishlist means "want to buy", separate from Want to Read; Discover replaces the Shelves tab and Shelves moves into Library; store links are ISBN/title search links with no affiliate tags, picked by country; admin lives in the app behind a Firebase `admin` custom claim and writes through Cloud Functions; recommendations become a swipeable row of up to 5 picks, rotated daily; series number as a `#N` cover badge plus "Series #N" text; admin v1 = add books, edit any catalog book, merge duplicates, reported-issues queue, basic stats.
- **Scope:**
  1. Scan and search: an ISBN result checks the library by work id; when the book is in the library the only action is View book.
  2. Recommendations: `recommendFromLibrary` returns the top 5 (same scoring, TD-58); the order rotates by day of year; Home shows them as a horizontal carousel.
  3. Continue Reading card: the featured book's cover, blurred and dimmed, behind the card, text kept readable.
  4. Home order: goals move just above This week (stats).
  5. Library pills: bottom padding below the filter chips.
  6. Series number: `#N` badge on covers in grids and "Series #N" in lists, search results and book detail (handles 2.5).
  7. Wishlist: built on the existing synced `isWishlist` flag. A wishlist-only book is a library entry with status `none`; it is hidden from Library, Home and stats. Add from book detail and search; "I bought it" moves it to the library as Want to Read and owned. Store links by country (device region by default, changeable in Settings): India: Amazon.in, Flipkart, Bookswagon, Crossword; US, UK, CA, AU, DE and a generic fallback with Amazon and local stores.
  8. Discover tab (replaces Shelves): search and scan entry, your wishlist, next in your series not in your library, "Because you like …" from the catalog, trending. Shelves become a segment in Library.
  9. Admin: `admin` custom claim set by a one-off script; Admin entry in Profile only for admins; callables `adminUpsertWork`, `adminMergeWorks`, `adminListReports`, `adminResolveReport`, `adminStats`, all checking the claim. Catalog fields written by admin carry source `chapter`, which wins in merges. Readers report a problem from book detail (`reportCatalogIssue` callable, rate-limited) into `catalog_reports`.
- **Acceptance criteria:** AC1 an ISBN result for a book in the library shows only View book (widget test). AC2 the recommender returns up to 5 picks, rotated by day (unit test). AC3 the Continue Reading card renders with and without a cover (widget test). AC4 Home order has goals above stats (widget test). AC5 series numbers format 3, 2.5 and missing correctly (unit test). AC6 wishlist-only entries are hidden from the library and visible in the wishlist; "I bought it" moves them (repository tests). AC7 store links are right per country and URL-encoded (unit test). AC8 Discover tab replaces Shelves and Library has a Shelves segment (widget/router test). AC9 every admin callable refuses a non-admin and works for an admin; `chapter` source wins the merge (functions tests); rules keep `catalog_reports` server-only (rules test). AC10 format, analyze, app tests and functions tests pass.
- **Dependencies:** none new expected. Admin needs a functions deploy and the claim set on your account.
- **Risks:** moving Shelves changes navigation (TD-3) and muscle memory; status `none` entries must be excluded everywhere the library is listed; catalog edits by admin must not be overwritten by the next provider refresh (handled by the `chapter` source winning); store search URLs can change without notice.
- **Blockers:** none for building. Live admin use needs the functions deploy (NOT GRANTED) and the claim script run by you.
- **Follow-up (2026-12-04, your request, COMPLETED WITH WARNINGS): organic Discover.** "Discovery doesn't feel organic; use the books I've read or am reading, and tags, genres and tropes." Scope: rows built on your own books ("Because you're reading / loved / read {title}") from Hardcover's similar-books list, falling back to that book's author; "More {trope or genre}" rows from the themes of the books you read and are reading; each book once on the page; Hardcover genres saved on books; a `subject` search field and a `catalogSimilar` callable on the server. Acceptance: unit tests for choosing books and themes; Discover widget tests (rows, filtering, fallback, empty); provider and service tests on the server; analyze, format, all tests; installed on the Samsung. Risk: the new server pieces need a functions deploy (NOT GRANTED); until then the rows fall back to author books and only genres already saved on your books.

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

### 2026-12-13 — Library status on every book, and scans Chapter lacks can't be added (COMPLETED, in review)

- **Built:** an In library bookmark badge on every book in the library outside the Library tab (search, Discover, author, series, the book page's series row, Home's Recommended); a book Chapter's catalogue lacks can't be added from the scan sheet, the book page (cached copies too) or the add sheet. Details in the post-phase record.
- **Verification:** analyze and format clean; full `flutter test` 1012 passed, 24 skipped before commit.
- **Phone:** installed over the app on the Galaxy S23 with `adb install -r` at 19:03 and 19:13 IST (data and token kept); you found the book page's series row showed no badges, fixed (`BUG-04375364`) and confirmed on the phone.
- **Git:** committed and pushed with a PR to `main` on your approval (Create PR, 2026-12-14). Merge NOT GRANTED. PR MatrimPathak/chapter#43; `main` (#41) merged into the branch on 2026-12-14 to settle a conflict in this file.

### 2026-12-13 — Books that collect other books: Find Me holds 4.5 and 5.5 (COMPLETED WITH WARNINGS)

- **Built:** a **Contains** link on a catalogue book (admin website and the app's admin), `collectedIn` on series entries, and series progress filling each collected book's segment from the reader's copy of the collection (TD-78). Details in the pre-phase record.
- **Verification:** app analyze and format clean, full `flutter test` 1016 passed; functions unit 311 passed, store integration 13 and rules 80 passed on a separate emulator, build passed; admin website 172 passed, build passed.
- **Not done:** not deployed, not checked on the phone; Find Me's books still need entering in the admin.

### 2026-12-13 — Spotify card: artwork backdrop and more controls (COMPLETED WITH WARNINGS)

- **Built:** the track's artwork blurred behind the card; Play/Pause as a rounded square between Previous and Next (songs) or Back and Forward 15 s (podcasts and audiobooks); Choose a playlist below the controls. New callables `spotifySkip` and `spotifySeek`, and `kind` in now playing. Details in the pre-phase record.
- **Verification:** functions Spotify tests 63 passed, typecheck, lint, format clean; app analyze and format clean, integrations, reading and core tests 320 passed.
- **Phone:** prod release APK installed over the app on the Galaxy S23 with `adb install -r` at 01:12 IST (data and token kept).
- **Layout change (your feedback):** controls moved onto the track's row (compact Previous/Next or Back/Forward, a 48 px rounded-square Play/Pause), and Choose a playlist moved below the card, outside it. Tests: playlist outside and below the card; controls on the track's row and the card one row tall. Integrations and reading tests 195 passed; analyze and format clean. Installed over the app at 01:17 IST.
- **Less padding (your request):** the card's inner padding 16 → 8 px, the gap above the card 12 → 8, artwork to titles 12 → 8, and a compact Choose a playlist button. Integrations and reading tests 195 passed; analyze and format clean. Installed over the app at 01:21 IST.
- **Deploy (your approval, "Yes, deploy them", 2026-12-13):** `firebase deploy --only functions:spotifyNowPlaying,functions:spotifySkip,functions:spotifySeek --project prod` from this uncommitted branch, lint and build passed. Revisions `spotifynowplaying-00017-fip`, `spotifyskip-00001-bis` (new), `spotifyseek-00001-hap` (new); the new ones are invokable like the existing callables (`allUsers`, auth checked in the function). Until this is merged, a functions deploy from `main` would undo `spotifyNowPlaying`'s changes and offer to delete `spotifySkip` and `spotifySeek`, which `main` doesn't define.
- **Confirmed on the phone (you, 2026-12-13):** with the deploy in place, an audiobook shows Back and Forward 15 s, and the tighter layout is "much better".
- **Before commit:** full `flutter test` 1004 passed, 24 skipped; functions `npm test` 297 passed, `npm run lint` clean.
- **Git:** committed to `claude/spotify-widget-progress-playback-f7f807` and pushed with a PR to `main` on your approval ("Push these changes and open a PR", 2026-12-13). Merge NOT GRANTED.

### 2026-12-13 — Spotify card: track progress and instant play/pause (COMPLETED WITH WARNINGS)

- **Built:** the session screen's Spotify card fills from left to right, across its whole width and height, as the track plays, and moves on by itself between polls. Play/Pause changes at once and a stale reply from Spotify no longer flips it back. Details in the pre-phase record.
- **Files:** `functions/src/spotify/{api,service.test}.ts`; `app/lib/features/integrations/{domain/spotify,presentation/spotify_widgets}.dart`; `app/test/features/integrations/spotify_test.dart`.
- **Verification:** functions Spotify tests 55 passed, typecheck, lint, format clean; app analyze and format clean, integrations and reading tests 180 passed.
- **Phone (your request, 2026-12-13):** prod release APK (`APP_CHECK_DEBUG=true`, Google client id) installed over the app on the Galaxy S23 with `adb install -r` at 00:59 IST, keeping its data and App Check token; it launches. Installed again the same way at your request at 01:03 IST (same APK). Not yet tried on the phone by you.
- **Deploy (your approval, "Yes, deploy it", 2026-12-13):** `firebase deploy --only functions:spotifyNowPlaying --project prod` from this uncommitted branch; lint and build passed in predeploy. New revision `spotifynowplaying-00016-jut` (19:32 UTC), first request answered 200. Until this is merged, deploying functions from `main` would undo it.
- **Known limitations:** none open; you confirmed the fill on the phone (2026-12-13). Committed with the phase below.
- **Git:** committed to `claude/spotify-widget-progress-playback-f7f807` and pushed with a PR to `main` on your approval ("Push these changes and open a PR", 2026-12-13). Merge NOT GRANTED.

### 2026-12-11 — Session screen in the cover's colours (COMPLETED)

- **Built:** the timer and its summary take the book cover's colours, as the book page does (`CoverThemed`). The timer ring uses the cover's main colour; without a cover it is now Chapter's green, no longer terracotta. The Spotify card takes the artwork's colours, or the page's when there is none, with a filled play/pause button. The book card matches Home's Continue reading card: tinted, its blurred cover behind, and a progress bar with the page label for the edition being read (the furthest edition if it's new to that one).
- **Tapping the book card** (your request) opens the book page over the session, which keeps running; Back returns to it. Start session on that page returns to the open timer instead of stacking a second one (`session_flow.dart`). On the phone since 11:40 IST.
- **Shared code:** `ReadingNowCard` and `SkeletonReadingNowCard` are new; the blurred backdrop moved out of `ContinueReadingCard` so both use it. `CoverThemed` keeps the last cover's colours until the next one's are ready, everywhere it's used.
- **Files:** `book_card.dart`, `skeletons.dart`, `chapter_progress.dart` and `chapter_colors.dart` (comments), `cover_palette.dart`, `session_screen.dart`, `spotify_widgets.dart`; tests `skeletons_test.dart`, `cover_palette_test.dart`, `spotify_test.dart`, `session_flow_test.dart`. No dependency, server or data change.
- **Verification:** analyze and format clean; previews checked in light and dark with blue, red and grey covers; full `flutter test`: 945 passed, 24 skipped. Release build installed on the Samsung 11:30 IST (without the tap described next), and again 11:40 IST with everything here. Combined with #36's pull to refresh: 956 passed, 24 skipped, installed 11:56 IST.
- **Known limitations:** a cover with no colour at all gets Material's default blue, as on the book page. The book's and the track's colours can contrast strongly.
- **Git:** committed to `claude/pull-to-refresh-chapter-series` and pushed into MatrimPathak/chapter#36 on your approval ("Push these changes", then "Use this" for that PR, 2026-12-11). Merge NOT GRANTED.

### 2026-12-11 — Spotify widget misses music, audiobooks and playlists (COMPLETED)

- **Cause:** (1) Spotify reported no track, and no device to play on, for the linked account while the phone played. The first poll after Chapter had been off screen (05:43:22 UTC) had the track, with no server change, and a play command succeeded at 05:45:00. Most likely Spotify had dropped the phone as a device until its app was opened; not proven. (2) The server asked Spotify for music tracks only, so podcasts and audiobooks came back empty.
- **Built:** the empty card says it's Spotify that reports nothing, with Open Spotify; coming back checks again at once (it already did). With no device to play on, the message says so and opens the chosen playlist (or Spotify). Podcast episodes and audiobook chapters are requested and shown with their show or book. Something Spotify won't name, such as an ad, is no longer called nothing playing.
- **Files:** `functions/src/spotify/{api,service,callables,service.test}.ts`; `app/lib/features/integrations/{domain/spotify,data/spotify_remote,presentation/spotify_widgets}.dart`, `app/lib/l10n/app_en.arb`, `app/test/features/integrations/spotify_test.dart`. No dependencies added.
- **Verification:** functions lint, typecheck, format and 288 tests pass; `flutter analyze` and `dart format` (lib, test, tool) clean; full `flutter test` 938 passed, 24 skipped.
- **Released with your approval:** release build installed on the Samsung 11:21 IST; only `spotifyNowPlaying` deployed to `chapter-reads-prod` (revision `spotifynowplaying-00015-zop`), from uncommitted code on this branch. Until this is merged, deploying functions from `main` would undo it.
- **Known limitations:** Chapter can't show what Spotify doesn't report; opening Spotify is the way round it. You confirmed on the Samsung that an audiobook now shows (2026-12-11). You also confirmed that starting a playlist from the card works (2026-12-11).
- **Git:** committed to `claude/pull-to-refresh-chapter-series` and pushed into MatrimPathak/chapter#36 on your approval ("Push these changes", then "Use this" for that PR, 2026-12-11). Merge NOT GRANTED.

### 2026-12-11 — Skeletons that match what they stand in for (COMPLETED, in review)

- **Built:** a skeleton kit in the design system (`skeletons.dart`) made from the same parts as the real widgets: `SkeletonText` (each line exactly as tall as the text style at the reader's text size, measured with the same font), `SkeletonListTile`, `SkeletonGridCard`/`SkeletonGridRow`, `SkeletonContinueReadingCard`, `SkeletonHomeBookCard`/`SkeletonCardRowOf`, `SkeletonSectionHeader`, `SkeletonButton`, `SkeletonTextField`, `SkeletonChips`, `SkeletonPill`, `SkeletonListRow`, `SkeletonForm` and `SkeletonScreen` (one pulse, announced as loading). Every screen's generic placeholder (rows of small book tiles, or grey card blocks) is replaced by its own layout: Home (Continue reading card, Also reading row, Continue your series cards), Read (book picker, durations, focus mode, Start), Discover rows and series cards, Wishlist, Library and Shelf (list or grid, the same columns), Shelves, the book page (cover, title, author link, Buy and Add, wishlist, About), author, series, series progress, Notes, Goals, Insights (year, totals, calendar, monthly bars), Search (results, more results, trending), the progress form in the session summary, the cover picker, Spotify playlists and the in-app admin (lists, reports, stats, edit forms, pickers).
- **New loading states:** Home's Series progress section (header, three series cards, the counts; it showed nothing while the series loaded, your report), the session screen (was blank), the timer's and summary's book card, the book's notes on its page, Home's goals while the stats are worked out, and the admin's pickers and duplicate preview (were progress bars).
- **Removed:** `LoadingState`, `SkeletonList`, `SkeletonCardRow`, `SkeletonCoverRow`, `SkeletonCoverGrid` and `LoadingSkeleton.card`, no longer used. `SkeletonBookTile` stays for the scanner.
- **Files:** new `app/lib/core/design_system/components/skeletons.dart`, `app/test/core/design_system/skeletons_test.dart`; changed `design_system.dart`, `states.dart`, and the presentation files of home, reading, discover, library, shelves, catalog, series_progress, notes, goals, insights, search, integrations and admin; `components_test.dart`.
- **Verification:** `flutter analyze` and `dart format` clean; full `flutter test` 932 passed, 24 skipped. The skeleton tests measure each skeleton against its real widget at 1×, 1.3× and 2× text; a Home test holds the series fetch and checks the Series progress skeleton, then the real section. Release build installed on the Samsung.
- **Worktree:** the work was carried over from `claude/skeleton-loading-consistency-b70d59` (uncommitted there, left untouched) into `elegant-swanson-4ebef6`.
- **Known limitations:** a skeleton matches one-line titles and names; a long title that wraps, or a section that turns out empty, still moves things when it arrives. The Insights calendar and bars, and the admin forms, are close approximations, not measured.
- **Git:** approved 2026-12-11 ("create a pr"): committed on `claude/elegant-swanson-4ebef6` from `main` at `c09edb4`, pushed, PR opened to `main`. Merge NOT GRANTED.

### 2026-12-11 — Review fixes on PR 36: past page totals, and the edition on screen at Save (COMPLETED, in review)

- **Past page totals (Codex, P2):** after an edition's page count was corrected, insights and page goals multiplied a share of the old length by the new one (200 pages of 400, corrected to 320, counted as 160). `StatsEngine` now works each page entry's share out from the current length, with the same rule as the reading displays (`ProgressEvent.atLength`, moved from the repository).
- **Update progress (Codex, P2):** changing one edition, then saving with another, unchanged, on screen made the changed one the edition being read. The one on screen now is, without a second entry for its same page.
- **Verification:** a new test for each, failing without its fix. Full checks before the push.
- **Git:** pushed to the PR branch under Auto-fix. Merge NOT GRANTED.

### 2026-12-11 — Chapter only outside Discover (COMPLETED, in review; deployed)

- **Asked:** with the Chapter catalogue switched on, don't show the existing (Hardcover) catalogue anywhere but Discover. Discover's search keeps Hardcover; Library's search finds your own books. Every library book and series is in Chapter.
- **Found:** book pages already show Chapter's details, but `shownAs` gave the book's series the existing catalogue's id (for links), so its series link and "In this series" opened Hardcover's series page (Feluda's 35 books) and Hardcover-only books from there.
- **Plan:** `shownAs` keeps Chapter's own series ids, so every series link from a library book opens Chapter's series. The shelf then needs no special case. Discover's lists, search, Series to start and similar books are unchanged.
- **Acceptance:** from a library book, the series row and series page are Chapter's; Feluda Vol. 2 opens Complete Adventures of Feluda; server tests updated; checked on the Samsung after deploy.
- **Risk:** needs a `catalogGetWork` and `catalogShelf` deploy; cached book copies (12 hours for series) may show the old link until refreshed.
- **Done:** `shownAs` (functions/src/chapterCatalog/reader.ts) keeps Chapter's series; the shelf's special case from earlier today is removed, as `shownAs` now gives the same id. The test for an existing book now expects Chapter's series id. No app change.
- **Verification:** functions 287 passed, lint, typecheck and format clean. Deployed 2026-12-11 with your approval ("Yes, deploy"): `catalogGetWork`, `catalogLookupIsbn`, `catalogShelf` to chapter-reads-prod, all successful. Seen on the Samsung after a fresh start: All series has no Feluda and no Read out of order; Complete Adventures of Feluda is completed, 2 of 2. It cleared only after the new install, not after a pull on the running app; why is not confirmed.
- **Git:** approved 2026-12-11 ("Yes, new PR"): all of this day's uncommitted work from `claude/back-home-wishlist` carried onto a new branch from `main` at `6b52203` (after PR 34 and 35). Nine screens conflicted with PR 35's skeletons: each keeps PR 35's skeleton and is wrapped in pull to refresh. Full checks on the combined tree before commit: app 944 passed, 24 skipped; functions 287 passed; format, analyze, lint, typecheck and build clean. Merge NOT GRANTED.

### 2026-12-11 — Pull to refresh fixes, a shelf book in Chapter's own series (COMPLETED, in review; server deployed)

- **Pull to refresh:** the shared wrapper had replaced Android's scroll physics, so pages could be dragged past their ends (gap at the top when pulled, empty space at the bottom). It now keeps the platform's physics underneath. Library's grid is inside its swipeable shelves, so its pull now follows the list one level in (`nested`). Empty pages fill the screen and scroll as one. Home's pull waits for the books' details and lengths; series update in place (fetching ~50 series one by one takes about a minute).
- **Feluda:** Vol. 2, saved from Hardcover, was shown with Chapter's details but kept in Hardcover's Feluda series, so Feluda book 2 counted as read. `catalogShelf` now sends each book's series id, Chapter's own (not the existing series `shownAs` maps it to for links, which took a renamed series for the same one); the app groups the shelf by it.
- **Deployed (your approval: "Deploy yourself once the background task are done", then "Yes, deploy it"):** `firebase deploy --only functions:catalogShelf --project chapter-reads-prod` twice, 2026-12-11, both successful. The other functions were not redeployed.
- **Verification:** app 921 passed, 24 skipped; functions 287 passed, lint, typecheck and format clean; new tests fail without their fixes. Installed on the Samsung.
- **Git:** not committed; needs your approval with the rest.

### 2026-12-11 — A book 0 can be read any time in series progress (COMPLETED, in review)

- **Problem (your report):** Throne of Glass, read from book 1 with its book 0 unread, was listed under Read out of order on All series.
- **Built:** in series progress, a book 0 (a prequel) that isn't started no longer puts a series out of order and isn't offered as the next book once a numbered book is started. It still counts in the total ("0 of 8 read"). Once every numbered book is read, it is the book left to read. Skipping a numbered book is still out of order.
- **Files:** `series_progress.dart`, `series_progress_test.dart`.
- **Verification:** format and analyze clean; full `flutter test` 918 passed, 24 skipped; installed on the Samsung.
- **Also found:** the two Feluda cards were two separate series records with the same name, because a shelf book keeps the series it was added under. You renamed one in the admin, so nothing was changed in the app for this.
- **Git:** not committed; needs your approval with the rest.

### 2026-12-11 — Page counts follow the catalogue, pull to refresh everywhere, one Save for several editions (COMPLETED, in review)

- **Page counts:** the reader's copy of each edition's page count and listening time was taken when it was added and never updated, so an admin correction (Throne of Glass's Kindle edition, 428 → 404 pages) showed on the book page but not in its progress or on Home. Now the book page and Home (for the books in progress) copy changed lengths from the catalogue to the reader's editions and the shelf entry (`refreshEditionLengths`, matched by edition id or ISBN); a page count or length the reader set themselves still wins. Progress shown for a page or listening position is worked out again from the edition's current length, so 274 of 404 pages reads as 68%.
- **Pull to refresh:** one shared refresh (`app/refresh.dart`) sends waiting changes, retries refused ones, and fetches everything from the catalogue again (books, edition lengths, authors, series, Discover lists), waiting for the screen to reload. On Home, Library (and its empty state), Discover and the wishlist, Reading, Profile, book, series and author pages, Insights, Goals, Notes, Shelves and a shelf, and Integrations. Short pages can be pulled too. Home and Profile's pull used to only retry refused changes.
- **Update sheet:** a position typed for one edition is kept while switching chips (an edit mark shows on the chip), and Save records every changed edition at once; the edition on screen at Save becomes the one being read. An edition left as it was isn't saved again.
- **Files:** `app/refresh.dart` (new), `admin_providers.dart` (uses it), `library_repository.dart`, `lww_library_repository.dart`, `library_providers.dart`, `library_sheets.dart`, `book_detail_screen.dart`, `home_screen.dart`, and the twelve screens above; tests in `lww_library_repository_test.dart`, `app_flow_test.dart`, `integrations_flow_test.dart`.
- **Verification:** format and analyze clean; full `flutter test` 917 passed, 24 skipped. Installed on the Samsung: Home shows Kindle 274/404.
- **Known limitations:** lengths refresh when a book page opens or Home opens (books in progress), not for every shelf book in the background; the refresh writes only when a value differs.
- **Git:** not committed; needs your approval (together with the square cover and ISBN-ending changes).

### 2026-12-10 — Square audiobook cover on Continue reading, and ISBN endings for alike editions (COMPLETED, in review)

- **Built:** Continue reading's cover is square when the edition being read is an audiobook showing its own art (`shelfCoverIsSquare`); an audiobook borrowing a print cover stays portrait. In the card's Editions list, two copies with the same format and publisher are told apart by the last four ISBN digits ("Paperback, Bloomsbury ·4567").
- **Files:** `book_card.dart`, `home_screen.dart`, `library_screen.dart`, `progress_format.dart`, `progress_format_test.dart`, `shelf_cover_test.dart` (new).
- **Verification:** format and analyze clean; full `flutter test` 913 passed, 24 skipped. Installed on the Samsung: Throne of Glass (Audible) shows a square cover.
- **Known limitation:** only the featured card is square; Also in progress and the Library grid still show audiobook covers in portrait.
- **Git:** not committed; needs your approval.

### 2026-12-10 — Back goes Home, and a wished book already on the shelves (COMPLETED, in review)

- **Built:** Back on the first screen of Library, Discover, Reading or Profile now opens Home (a `PopScope` on the tab shell); inside a tab Back still steps back through that tab first, and on Home it leaves the app as before. The app already opened on Home.
- **Wishlist:** *The Fellowship of the Ring* was wished as the whole book while the shelves held *The Fellowship of the Ring: The Ring Sets Out*, Book 1 of the Seven Book Edition. Hardcover and Chapter's catalogue both list it whole and in parts as separate records, and the wishlist hid a wish only for the same record. A wish is now also hidden while a book with the same main title (before any subtitle; case, punctuation, accents and a bracketed series ignored) and first author is on the shelves, the rule imports already use (`sameBookKey`); accents are folded (José = Jose), and a record with no author never matches (review feedback on PR #34). Nothing is deleted: the wish returns if that book leaves the shelves. Your choice: hide it.
- **Files:** `scaffold_with_nav.dart`, `lww_library_repository.dart` (`watchWishlist`, `sameBookKey`), `app_flow_test.dart`, `lww_library_repository_test.dart`.
- **Verification:** `dart format` and `flutter analyze` clean; full `flutter test` 910 passed, 24 skipped. Installed on the Samsung: the wishlist shows only The Graham Effect, and Back on Discover opened Home.
- **Known limitation:** two different books with the same main title and first author are treated as one for the wishlist (e.g. different volumes sharing a lead title).
- **Git:** approved 2026-12-10 ("Yes, new PR"; PR #33 was already merged as `14fc752`): committed on `claude/back-home-wishlist` from `main`, pushed, PR opened to `main`. Merge NOT GRANTED.

### 2026-12-10 — Continue reading and Update progress redesign (COMPLETED, in review)

- **Built (your design):** Home's Continue reading card shows the book's furthest progress across editions, then, once more than one edition has been read in this read, an Editions list with one row each: format, `pages read/total` or `listened/total` (e.g. `Audible (4h34m/13h3m)`), its own bar and percent. Read and Update (renamed from "Update progress", your request) sit stacked under the cover. The Update progress sheet has a chip for each of your editions (the last-updated one selected); print and ebooks get Page / Percent with −10 −1 +1 +10, audiobooks get Time left / Percent with −1h −10m −1m +1m +10m +1h; the steppers act on the selected mode; a readout under the field (`200 / 400 · 50%`, `5h 15m left of 10h 30m · 50%`); slider; Save. Saving makes that edition active. The book page's progress card opens the same per-edition list when tapped (your request; closed at first, with a chevron).
- **Data (TD-75):** each edition keeps its own position; the book's progress is the furthest of them everywhere (library bars, sort, Mark as read prompt, Home). A removed edition (Remove edition) no longer counts, after your phone report that a removed Hardcover still showed. A session starts from its edition's own position.
- **Files:** `progress_event.dart` (`latestPerEdition`, `furthest`), `library_repository.dart`, `lww_library_repository.dart` (`watchEditionProgress`, furthest `watchLatestProgress`, `recordProgress(edition:)`, removed-edition filter, `_combine3`), `library_providers.dart` (`editionProgressProvider`, `ShelfItem.editions`), `session_service.dart`, `book_card.dart` (`EditionProgressData`, `EditionProgressList`, card layout), `home_screen.dart`, `library_screen.dart` (`cardData(percentOnly:)`), `library_sheets.dart` (sheet chips, `ProgressForm` time left and steppers, book page `_ProgressCard`), `progress_format.dart` (`formatHoursMinutes`, `parseHoursMinutes`, `editionFormatName`, `editionProgressData`), `app_en.arb` (+6 strings, −3 unused), `docs/03-data-architecture.md`. Tests: new `progress_format_test.dart`; additions to `progress_form_test.dart`, `lww_library_repository_test.dart`, `components_test.dart`, `integrations_flow_test.dart` (two existing tests updated for time left and the second Update progress button).
- **Verification:** `dart format` clean, `flutter analyze` clean, full `flutter test` 908 passed, 24 skipped. Release builds installed on the Samsung: Home showed Kindle, Audible and Paperback rows at 35% overall; the removed Hardcover disappeared after the fix (you confirmed); the session summary showed the new form.
- **Known limitations:** `ProgressForm` is shared, so the session summary also takes audiobook time as time left. An edition added as "not owned" from the Add sheet on a book already in the library is treated as removed once another edition is active (a real "removed" flag would need a rules change). Rows show only when two or more editions have progress.
- **Git:** approved 2026-12-10 ("Approved, open PR"): committed and pushed on `claude/continue-reading-redesign-e29b90`, PR opened to `main`. Merge NOT GRANTED.

### 2026-12-10 — Audiobook covers keep their shape, language names and illustrators in the admin (COMPLETED WITH WARNINGS, in review)

- **Rule:** a cover is square when the edition it belongs to is an audiobook (`format` `audible` or `audiobook`). A cover no edition claims follows the edition shown, except the book's own cover, which counts as print. So an audiobook without a cover of its own, shown with the print cover, stays portrait. ASIN alone isn't used, because Kindle editions have one too. The image's real size isn't read. Same rule in the app (`coverIsSquare` in `catalog_models.dart`) and on the website (`coverIsSquare` in `chapterForms.ts`).
- **App, book page:** an Audible edition's cover is 216 × 216, about the area of the 176 × 264 portrait cover, centred above the title. Your editions, Change edition, Add to library and Add an edition show each edition in its own shape. A square cover sits on the same line as the portrait ones, so the names below line up.
- **Shared widget:** `BookCover` has a `square` option, and `BookCardData` has `squareCover`. Both default to portrait, so every other screen (shelves, Home, series, search) looks the same. They show the book's cover, not an edition's. The app's admin also uses the square shape in its edition list and edition cover preview.
- **Website:** the edition rows, the edition form's cover preview (it changes with the format), and the phone preview's header and edition cards show audiobook covers square. The book's own cover at the top of the page stays portrait unless it's an audiobook edition's.
- **Language names:** the website's edition rows say "English", not "en" or "eng". The existing catalogue's book form, on the website and in the app, picks the language from a list by name instead of a typed code. A saved "eng" is shown as English and isn't sent as a change unless you pick another language. The reader's Choose a cover sheet says "English" instead of "ENG".
- **Illustrators:** a new edition takes the main edition's illustrators (Edition 1's on the add page), shown as placeholder text and saved unless you type others. This happens on the website and in the app, and in translations too, since the pictures are the same. Audiobooks don't get them.
- **Files:** app: `book_cover.dart`, `book_card.dart`, `catalog_models.dart`, `book_language.dart`, `book_detail_screen.dart`, `library_sheets.dart`, `admin_screens.dart`, `chapter_book_screens.dart`, `chapter_widgets.dart` (the language list moved here as `LanguageField`), `chapter_forms.dart`. New tests: `cover_shape_test.dart`, `admin_language_field_test.dart`; updated: `book_language_test.dart`, `chapter_forms_test.dart`, `cover_choice_flow_test.dart` ("English" instead of "ENG"). Website: `dom.ts`, `chapterForms.ts`, `languages.ts`, `bookForm.ts`, `styles.css`, `views/chapterBook.ts`, `views/phonePreview.ts`, `views/bookForm.ts`. New test: `views/bookForm.test.ts`; updated: `dom.test.ts`, `chapterForms.test.ts`, `bookForm.test.ts`, `views/chapterViews.test.ts`. No server, rules or data changes.
- **Tests:** app: `dart format` and `flutter analyze` clean, and the full `flutter test` run at the end: 892 passed, 24 skipped. Website: 170 tests, lint, types, format and build pass.
- **Installed on the Samsung (asked for: "Install on the samsung"):** the production APK from this working tree. On A Court of Thorns and Roses, Your editions and Change edition show the Audible edition square, on the same line as the paperback and Kindle. On the first install the Audible card's remove button floated above its square cover. It now sits on the cover, and that build is installed too. The phone's screen was off by then, so the fix wasn't checked on screen. The book page header wasn't seen with the Audible edition, because switching editions would change your reading copy.
- **Git publishing authorization:** granted 2026-12-10 to commit, push and open a ready-for-review PR to `main` ("Create PR"). Merge NOT GRANTED. Opened as MatrimPathak/chapter#32.
- **Review fixes (Auto-fix):** Codex found that a new edition of a book whose main edition is an audiobook previewed that cover in portrait, because the main edition's format wasn't passed along. It is now, on the website and in the app, and it only sets the preview's shape. Sonar's nested ternary in the website's book form is now an if/else. Tests: website 171 with lint and types; app full suite 893 passed, 24 skipped.
- **Warnings:** an audiobook saved with another format (for example `other`) stays portrait. The website wasn't checked in a browser, because it needs an admin sign-in.

### 2026-12-08 — Published in parts (IN REVIEW, deployed)

- **Asked for:** books 3 and 5 of A Song of Ice and Fire are also sold as two parts each, so the series shows 7 books instead of 5. "Yes build it but in the main thread" covers building only: no commit, push, deploy or install.
- **Scope:** a part stays its own book in Chapter's catalogue (editions, shelf entry, progress), linked to its main book with a part number. Admin website and the app's Admin: a Published in parts section, with Add a part and Link an existing book. App: one book in every count, parts or the single volume in the reading order, progress, "Book 3, Part 1", and a note when the reader already has the other version.
- **Acceptance:** 5 books, not 7, everywhere; read when the single volume or every part is; after part 1, part 2 is next; a scan opens the version scanned; a main book and its parts never share a shelf entry.
- **Risks:** the existing catalogue may hold all versions as editions of one book, which would give them one id. **Out of scope:** translations split differently. **Branch:** `claude/published-in-parts` from `main` at `abeacbd`.
- **Server:** `chapterCatalog/parts.ts` (new). A part stores `partOf` (main book, number) and takes its authors, series, genres and original language from the main book, kept in step when that changes. A book with parts can't be deleted. `chapterGet` returns a book's parts; the app gets `single`, `parts`, `partNumber` and `partOf`. An existing book that holds several versions counts as the single volume, so two versions never share an id.
- **Admin website and the app's Admin:** Published in parts below Editions: the parts with their edition counts, Add a part, Link an existing book, Unlink. A part's form has a part number and leaves out what the main book decides.
- **App:** `catalog/domain/series_titles.dart` (new) puts each part under its book; the series page, In this series, series progress, Home and Discover use it. The series page and book page link to the other version. The scan sheet and book page say when the other version is already in the library. The series cache version is now 5.
- **Decisions:** next up after part 1 is part 2, even if it isn't in the library. A part on a cover badge still reads "#3"; the text beside it says "#3, Part 1". The part number on a shelf is for showing only and isn't saved to the library.
- **Known limits:** a shelf copy that is the existing catalogue's combined book counts as the single volume, even if the reader has only part 1. A part added with nothing typed for Edition 1 still gets a paperback edition, like any new book, so it counts as available. A part counts as a book of its own in reading goals and statistics.
- **Tests:** app 880 passed (24 skipped), analysis clean. Server 284, security rules 80 and emulator integration 22. Website 158, with lint, types and build. Not checked on a phone or against production data.
- **Released:** "Yes, release it": 34 functions deployed to production and the app installed on the Samsung. The website follows when the PR is merged. Still to do: link the parts of books 3 and 5 in Admin.
- **Review fixes (PR 31, not deployed or installed yet):** parts are linked in the existing catalogue's series too, when Chapter has no such series. Recommendations use the part that comes before (`partBefore`), so a gap in the part numbers doesn't block the next one. Server 286 and app 880 tests passed.

### 2026-12-08 — Page counts from editions (IN REVIEW, deployed)

- **Reported:** book 1 of A Song of Ice and Fire shows no page count, though the admin page has it.
- **Cause:** pages are edited on an edition, but series lists and the book page's fallback read the book's own count, which was only filled in when the book was added. Pages added or changed later never reached them.
- **Fix (`claude/edition-page-count`, server only):** `pagesOf` in `chapterCatalog/translations.ts` takes the pages of the edition shown, else the first edition that has them, else the book's own. Books already saved need no change.
- **Tests:** a new test in `reader.test.ts` failed before the fix and passes after it. The production record itself wasn't read, so this book is still to be checked in the app.
- **Deployed 2026-12-08 ("Yes, deploy"):** all 34 functions to `chapter-reads-prod`, from the uncommitted changes on this branch. Until they are merged, a deploy from `main` would undo the fix.

### 2026-12-07 — Admin website deploy from GitHub (COMPLETED)

- **Setup run ("Yes, set it up"):** the one-time steps in docs/09: the `sts` API, the Hosting-only `admin-web-deploy` account, sign-in trust limited to `admin-web.yml` on `main`, and the five `VITE_*` repository variables. This is what every earlier deploy was missing.
- **Verified:** run 47885327859 deployed `ca7921e` (#29), and https://chapter-admin.web.app serves that build, with the Original language field. Its first attempt, about a minute after the setup, was refused at Google's sign-in; the same job passed when rerun with nothing changed, so new permissions probably needed a few minutes.
- **PR #29 merged** as `ca7921e`. Its last fix, `ce3b799` (a series book's shelf copy is found by any title or ISBN), was deployed to the production functions before the merge.

### 2026-12-07 — ASIN and audiobook length (COMPLETED WITH WARNINGS, in review)

- **Built:** Audible and Kindle editions have an ASIN instead of an ISBN, on the server, the admin website and the app's admin. It is checked, unique in your catalogue, freed when removed, and finds its book in the admin search. Audio editions have one Length field ("10 h 5 min", "10 hrs and 5 mins", "10:05") and no pages. The app's book page and the website's phone preview show Length and ASIN in Details.
- **Files:** new `functions/src/chapterCatalog/asin.ts`; changed the rest of `chapterCatalog`, `catalog/types.ts`, the admin website's forms, book view, list and preview, and the app's `chapter_forms.dart`, `chapter_catalogue.dart`, `chapter_book_screens.dart`, `catalog_models.dart`, `book_detail_screen.dart` and `library_sheets.dart`, with tests.
- **Phone preview:** the status bar and top bar stay in place while the page scrolls, and the book page's bar picks up the title, as in the app.
- **Catalogue switch, after you tried it on the phone:** it couldn't load because production has no `adminCatalogSource` yet (404). The tile now says to deploy the functions, Try again shows a spinner, and a message says when it fails again. Admin tests pass.
- **Deployed 2026-12-07 ("Yes, deploy and install"):** all 33 functions to `chapter-reads-prod` from `9a7a789`, adding `adminCatalogSource`. The new APK is on the Galaxy S23 and launches.
- **Website not deployed:** the GitHub deploy failed on both merges (#27 and #28) because the one-time setup in docs/09 was never run: no repository variables, service account or sign-in trust. The live site is still the version from before #28.
- **Chapter's details wherever a book is shown (deployed).** With the switch on, a book already on a shelf still showed the existing record. Asked for 2026-12-07: "when I turn on the toggle, the books should show the data from the in-house catalogue."
  - **Book page:** `catalogGetWork` matches by title and author, or by ISBN, and answers with Chapter's details under the existing id, so progress and notes stay. They win over the cover, publisher and pages saved with the reader's copy, except a length the reader corrected. Edit opens Chapter's book; Change cover is hidden, as Chapter's cover is shown.
  - **Shelves, Home, wishlist, Insights:** the new `catalogShelf` function gives Chapter's details for the whole shelf. They are applied when shown and never written to the library, so switching off restores the saved ones. A saved copy works offline.
  - **Series, author, similar and trending lists** use Chapter's titles and covers for the books it has. Switching, or saving in the app's admin, refreshes them.
  - The existing catalogue's edit and merge forms always get the existing record.
  - **Files:** `functions/src/chapterCatalog/reader.ts`, `functions/src/catalog/{callables,types}.ts`, `functions/src/index.ts`; the app's catalogue, library, admin, wishlist and insights providers, models and book page; tests, with a new `chapter_shelf_flow_test.dart`.
  - **Scanning** another edition of a book Chapter has shows Chapter's details too. So a book page or scan shows Chapter's data or the "Not in Chapter's catalogue" message, never the old data silently.
  - **Deployed 2026-12-07 (approved: "Yes"):** all 34 functions to `chapter-reads-prod` from the uncommitted working tree, adding `catalogShelf`; then `catalogLookupIsbn` again for scanning. The APK is on the Galaxy S23, where `catalogShelf` answers 200.
  - **Checks:** functions lint, types, format and 266 tests; app format, analyze and the full suite (847 passed, 24 skipped). Emulator suites not rerun.
  - **Series, after you tried it (deployed and installed 2026-12-07, approved: "Yes, deploy and install"; on the phone Throne of Glass shows 8 books with book 0 first):** the series row and page still showed old data. The phone was using a copy saved before the update (kept 12 hours), and the server listed the old series' books. Now a series Chapter has shows Chapter's name, description, books, order and blurbs, under the existing id, and each book keeps the id the shelves use. The app asks again after 2 minutes for Chapter's lists. Series progress counts a main book numbered 0 (The Assassin's Blade); Hardcover never marks book 0 as main, so other readers see no change. 267 functions tests pass; app catalogue, series, Home and Discover tests pass (160).
  - **Formatted text and Change edition (deployed, all 34 functions, and installed on the Galaxy S23 2026-12-07, approved: "Yes, deploy and install"):**
    - Book and series descriptions and author bios show the formatting saved in Chapter's catalogue. New `rich_text_view.dart`, with a test.
    - Change edition lists only Chapter's editions, plus copies the reader owns or is reading. The server no longer adds the existing catalogue's editions, except the one just scanned.
    - Checks: functions lint, types and 268 tests; app analyze and the full suite (853 passed, 24 skipped). The app launches on the phone; neither change was checked on the phone's screen. Emulator suites not rerun.
  - **Limits:** progress still counts in the reader's own copy's pages. Search and Chapter's author pages open Chapter's own copy, which isn't linked to the shelf entry. List matching reads the newest 2,000 Chapter books.
- **Original language and translated editions (COMPLETED WITH WARNINGS, started 2026-12-07; asked for: "let's have a field in the book itself for the original language").**
  - **Plan:** the book has an Original language, and its title, subtitle and description are in it. Edition 1 follows the book. An edition in another language is a translation: it starts empty, needs its own title, and has its own subtitle, description and translators. The original edition itself is optional.
  - **The app shows** the reader's edition, else the English edition, else the original; Details also lists the translators, original title and original language.
  - **Acceptance:** works on the admin website and in the app's admin; books already added look the same; changing a saved book's original language keeps the English details on its English editions.
  - **Risk:** matching with the existing catalogue goes by title, so it must try every edition's title.
  - **Built (deployed, all 34 functions, and installed on the Galaxy S23 2026-12-07, approved: "Ye deploy, install and raise PR"):** as planned, in `functions/src/chapterCatalog/` (new `translations.ts`), the admin website's forms and phone preview, the app's admin forms, book page, scan sheet and library. Search finds a book by any edition's title.
  - **Checks:** functions lint, types, format and 274 tests; website format, lint, types, build and 153 tests, and the form checked in a browser with made-up data; app format, analyze and the full suite (856 passed, 24 skipped). The app launches on the phone; no translated book has been tried on it yet. Emulator suites not rerun.
  - **Website:** the live admin site doesn't have the field until it's deployed (see "Website not deployed" above).
- **Warning:** deploy the functions before merging. The website deploys on merge, and the functions now in production drop an ASIN without an error.
- **Checks, for everything on this branch:** `flutter analyze` and `dart format` clean; full `flutter test` 837 passed, 24 skipped, 1 failed: a test expecting "No ISBN" on a Kindle edition, which now says "No ASIN". The test was updated and its file passes. Functions: lint, types, format, 260 unit tests, emulator suites (80 rules, 22 integration). Admin website: format, lint, types, 152 tests, build; the edition form and book preview checked in a browser.
- **Git publishing authorization:** granted 2026-12-07 to commit and push `claude/book-details-redesign-4a68d3` ("Push it"). Merge and functions deploy NOT GRANTED. For the work after MatrimPathak/chapter#28, granted 2026-12-07 to commit, push and open a pull request from `claude/chapter-catalogue-everywhere` ("Ye deploy, install and raise PR"). Merge NOT GRANTED.
- **Note:** pages saved earlier on an audio edition, and an ISBN saved on an Audible or Kindle one, are removed the next time that edition is saved.

### 2026-12-07 — Book page tidy-up (COMPLETED) and Use Chapter's catalogue (COMPLETED WITH WARNINGS), in review

- **Book page:** Change cover, Report a problem and, for admins, Edit book, Merge a duplicate and Copy book id are in the ⋮ menu, which now also shows for a book not in the library. Add audiobook edition is gone (Edit audiobook edition stays for one you typed in); Change edition now appears whenever a book has any second edition, typed ones included. Shelf, Start reading and remove (icon) share one line; the edition line is gone; the Audible note sits under the progress. Pages are in Details; notes come last. About the author shows the photo (or initial) beside the name, with View author at the far right (below the bio at large text sizes). The admin website's phone preview matches.
- **Catalogue switch:** Admin > Your catalogue > Use Chapter's catalogue (TD-74). For a book of Chapter's own, Edit opens Chapter's book form, and Report and Merge, which belong to the existing catalogue, are hidden.
- **Files created:** `functions/src/chapterCatalog/{reader,reader.test,source}.ts`. **Modified:** the app's book page, library sheets, wishlist, scanner, admin and catalog files and their tests; `functions/src/{admin,catalog}/callables.ts`, `catalog/{service,types}.ts`, `account/deleteAccount.ts`, `index.ts`; `admin-web/src/views/phonePreview.ts`; docs 03 and 04; a comment in `firestore.rules`. **Dependencies:** none added.
- **Checks:** `flutter analyze` no issues; `dart format` clean; full `flutter test` 833 passed, 24 skipped, and one test added after that run passed on its own. Functions: lint, types, format, build, 256 unit tests, emulator suites (80 rules, 22 integration). Admin website: format, lint, types, 152 tests.
- **Deviation:** adding an audiobook no longer switches to it; use Change edition.
- **Known limitations:** the switch needs the functions deployed (NOT GRANTED); until then it says "Couldn’t load this setting" and the app uses the existing catalogue, so it hasn't been tried against production. Search by publisher or genre asks only the existing catalogue.
- **Phone:** a prod release APK (`APP_CHECK_DEBUG=true`, Google client id) was installed over the existing app on the Galaxy S23 and launched with the debug App Check provider and no errors. The new screens weren't clicked through on it.
- **Git publishing authorization:** see the ASIN entry above.
- **Next:** review; deploy the functions when you approve.

### 2026-12-07 — Admin website: deploy on merge (COMPLETED WITH WARNINGS, in review)

- **Built:** `.github/workflows/admin-web.yml` (TD-73). The admin website's checks now run in CI, which didn't cover `admin-web/` before. On `main` it builds with the production settings (GitHub variables), then a separate job signs in to Google and deploys Hosting only, and checks that the live site serves the new build. It can also be run by hand from GitHub.
- **Files:** created the workflow and `docs/09-admin-web-deploy.md`; updated `docs/08-staging.md`, `admin-web/README.md` and this file.
- **Tests:** its steps were run locally: formatting, lint, types and 152 tests pass; the production build from environment settings has the same script file name (content hash) as the live site; with no settings it stops. The workflow file parses as YAML.
- **Warnings:** the Google sign-in and the deploy itself can't be tried until the setup in docs/09 is done and this is merged.

### 2026-12-07 — Growing pill fields and editions preview: merged and deployed

- You merged PR MatrimPathak/chapter#26 as `644da2b` and asked for the deploy. `firebase deploy --only hosting:admin --project prod` put it on https://chapter-admin.web.app. The live files contain both changes and the sign-in page loads with no console errors; not tried signed in. Functions weren't deployed.

### 2026-12-07 — Admin website: pill fields grow, and the phone preview shows editions (COMPLETED, in review)

- **Pill fields (genres, tropes, moods).** Long text wraps and the box grows instead of scrolling sideways. Typing ";" inside it makes the pill and leaves the cursor at the start of what's left (it used to jump to the end). Clicking beside the text or on a pill's × no longer turns unfinished text into a pill.
- **Phone preview.** An Editions row at the end of the book page: cover, format and publisher, pages and audiobook length, and ISBN, like the app's Add to library sheet. The default edition comes first and blank drafts are left out. The app's book page itself has no such list, so a note says readers pick theirs after tapping Add to library.
- **Differs from the app, on purpose:** the preview lists every edition. The app's sheet leaves out print editions without an ISBN, and other languages when there's an English one.
- **Files:** `admin-web/src/views/widgets.ts`, `chapterBook.ts`, `phonePreview.ts`, `styles.css`, and tests in `rich.test.ts` and `chapterViews.test.ts`. No dependencies changed.
- **Tests:** `admin-web/`: `npm test` 152 passed; types, lint, formatting and build clean. Both changes looked at in the browser through a temporary page with a fake server, deleted afterwards; not tried signed in.
- **Remaining:** deploy the admin website after merging.

### 2026-12-06 — Merged and deployed to production; admin website Hosting target (COMPLETED, in review)

- **Merge.** You merged PR MatrimPathak/chapter#23 on GitHub (squashed as `fdc2d7a`). Its files match the PR's last commit, `00f0097`.
- **Deploy (your approval, "Production now", 2026-12-06).** Staging (TD-71) was skipped this once because `chapter-reads-staging` doesn't exist yet. Both deploys were built from `fdc2d7a` to `chapter-reads-prod`.
  - **Functions:** 8 created (`chapterGet`, `chapterFind`, `chapterUpsertBook`, `chapterSaveEdition`, `chapterRemoveEdition`, `chapterUpsertAuthor`, `chapterUpsertSeries`, `chapterDelete`) and 24 updated. No errors, and none deleted.
  - **Admin website:** on the `chapter-admin` site, https://chapter-admin.web.app, built in production mode. The live page serves the new bundle and the sign-in page loads with no console errors. The new screens haven't been tried signed in.
- **Problem found.** `main`'s Hosting config named no site, so a plain `firebase deploy --only hosting --project prod` would have gone to `chapter-reads-prod.web.app` instead of `chapter-admin`. The deploy used a temporary config naming `chapter-admin`, deleted afterwards.
- **Fix on `claude/admin-hosting-target`.** `firebase.json` hosting now has `"target": "admin"`. `.firebaserc` maps that target to `chapter-admin` for production and to `chapter-reads-staging` (its default site) for staging, and `firebase target --project prod` shows `admin (chapter-admin)`. `docs/08-staging.md` names the site.
- **Cleanup before the deploy.** The emulators and preview were stopped and `.claude/launch.json` deleted. The emulator data was exported first, to the session scratchpad.

### 2026-12-06 — The app's admin matches the website (COMPLETED WITH WARNINGS)

- **Built (app only):**
  - **Admin → Your catalogue:** Your books, Authors and Series with their counts, and Add a book. Reported issues and Merge duplicates are now under Catalog.
  - **Lists:** each one searches your catalogue as you type (`chapterFind`), shows the newest when the search is empty, and has an Add button. Rows show the cover or photo, series and number, ISBN and edition count, or complete/ongoing and the planned count.
  - **Book form, like the website's:** title, subtitle, authors picked from a search sheet (its last option, "Add “…” as a new author", opens the full author form and picks the new author), first published, cover link with a live preview, genres, tropes and moods as chips (";" or Enter), and a description. Series rows have a picker, a number and main/extra/by number (up to 5). On add, as many editions as you like: Edition 1 shows the book's details as hints and uses them when left empty; later editions use Edition 1's; blank ones are skipped. Audiobook length and narrators only appear for audio formats. Once saved, the book opens for editing: its editions are listed (edit, remove, add an edition), with a default edition and Delete.
  - **Author form:** name, tells them apart, photo link with a round preview, credit, born, died, bio, their books, Delete. **Series form:** name, every book is out, main books planned, description, its books in order, Delete.
  - The old single-edition Add a book is gone. Correcting a Hardcover book is unchanged.
- **Files created:** in `app/lib/features/admin/`: `domain/chapter_catalogue.dart`, `domain/chapter_forms.dart`, `presentation/chapter_book_screens.dart`, `presentation/chapter_people_screens.dart`, `presentation/chapter_widgets.dart`; tests `app/test/features/admin/chapter_forms_test.dart`, `chapter_screens_test.dart`.
- **Files modified:** `app/lib/features/admin/{data/admin_repository.dart, domain/admin_models.dart, presentation/admin_providers.dart, presentation/admin_screens.dart}`, `app/lib/app/router/{routes.dart, app_router.dart}`, `app/lib/features/catalog/domain/book_language.dart` (`knownLanguageCodes`), `app/lib/l10n/app_en.arb`, `app/test/features/admin/admin_repository_test.dart`, this file. No dependencies added. The website and the functions are unchanged.
- **Tests:** `flutter analyze` no issues; `dart format --set-exit-if-changed lib test` clean; full `flutter test` 820 passed, 24 skipped. New: 11 builder tests check the fields match the website's rules; 4 widget tests (with a fake server) cover Admin counts, list search and open, adding a book with a new author from the picker, and the "Nothing changed" / changed-only edit.
- **Phone:** a prod release APK (`APP_CHECK_DEBUG=true`, Google client id) was installed over the existing app on the Galaxy S23 and launched. The new screens haven't been tried on it against production yet.
- **Acceptance criteria:** AC1–AC3 met.
- **Warnings:** descriptions and bios are plain text in the app. Changing one there replaces formatting made on the website (the form says so). The website's phone preview has no app equivalent. The picker's "add new" is only checked in widget tests, not live.
- **Follow-up (your phone report: "the edition details does not have the edition title and subtitle and other details as placeholders"):** the hints were set, but Flutter hides a hint while the label sits inside an empty, unfocused field. `ChapterTextField` gains `labelAbove` (label kept above the box). The catalogue forms use it on every field that has a hint, including the genre, trope and mood fields, so Edition 1 shows the book's title, subtitle, cover and date, and later editions show Edition 1's details. A new widget test checks both. `flutter analyze` clean, format clean, full `flutter test` 821 passed, 24 skipped. Rebuilt and reinstalled on the S23.
- **Follow-up 2 (your report: "the description is not tall enough to show the entire text"):** multi-line catalogue fields (book, edition and series descriptions, author bio) now start at their old height and grow with the text instead of scrolling inside a fixed box (`ChapterTextField.minLines`, `maxLines: null`). A new widget test checks this. `flutter analyze` and format clean, full `flutter test` 822 passed, 24 skipped. Rebuilt and reinstalled on the S23.
- **Follow-up 3 (your requests: "Translators should only be shown if the original publication language does not match the edition language", then "make sure it is synced across the webpage and the mobile app"):**
  - **Both the website and the app** ask for translators only when an edition's language is set and differs from the original. On Add a book the original is Edition 1's language, so Edition 1 never shows translators; for a saved book it's the book's `language`, else its first edition's. An edition with no language of its own uses the one it shows greyed out. When the field is hidden, the translators already saved are left alone, not cleared. Shared rule: `isTranslation` in `admin-web/src/chapterForms.ts` and `app/lib/features/admin/domain/chapter_forms.dart`.
  - **Also brought into line:** on the website, a new edition of a saved book shows the main edition's details as placeholders and uses them when left empty. The app's Add an edition only used the book's title, subtitle and cover; it now does the same as the website (`mainEditionBase`, `buildSavedEditionFields`). An existing edition's description that equals the book's is cleared, as on the website.
  - **Files:** website `src/chapterForms.ts`, `src/chapterForms.test.ts`, `src/views/chapterBook.ts`, `src/views/chapterViews.test.ts`; app `chapter_catalogue.dart` (book `language`, `originalLanguage`), `chapter_forms.dart`, `chapter_book_screens.dart`, `app_en.arb`, and the admin tests.
  - **Tests:** website: format, lint and typecheck clean, `npm test` 148 passed, build OK. App: `flutter analyze` clean, format clean, `flutter test test/features/admin test/core/design_system` 100 passed (targeted). Before the commit, after you tried the website locally against the emulators and said it looks good: full `flutter test` 826 passed, 24 skipped; analyze and format clean; website 148 passed, lint and build OK. Rebuilt and reinstalled on the S23. **The live admin website is unchanged until it's deployed (NOT GRANTED).**
- **Review fix (pull request 25, Codex):** the app's catalogue forms and the Hardcover correction form now reject dates that don't exist (`2020-13`, `2020-02-30`), like the website (`isValidPublishedDate` in `chapter_forms.dart`). New builder test; `flutter analyze`, format and `flutter test test/features/admin` pass.
- **Git:** all changes unstaged on `claude/book-form-inconsistencies-ef4b6e`. Commit, push and merge NOT GRANTED.

### 2026-12-06 — PR MatrimPathak/chapter#23: flaky picture tests, fixed for every picture (Auto-fix)

- **Sonar.** The quality gate passes with 0 issues.
- **Android release build.** It failed because Maven Central answered 429 "Too Many Requests" while Gradle was downloading Kotlin, not because of the code. The job was rerun at your request.
- **Flutter app.** The series-cover test failed on CI with the same disk-cache timer the author-photo test had. The fix now covers every picture. A new design-system widget, `ChapterImages`, can replace network pictures for everything below it, and the test app puts a blank in-memory picture there. It's used by `BookCover`, the reading card's blurred backdrop and the author photo, and it replaces the earlier author-only `authorPhotoProvider`. The app itself doesn't use it and still loads and caches pictures as before. The path stand-in is gone from the catalogue flow tests.
- **Checks.** `flutter analyze` and `dart format` are clean, and the full app suite passes (805, 24 skipped).

### 2026-12-06 — PR MatrimPathak/chapter#23: the book form's save handler, still too complex for Sonar (COMPLETED)

Sonar still flagged the admin book form's save handler at Cognitive Complexity 18 (the limit is 15). The list checks (authors, genres, tropes and moods) and the edition checks are now their own small functions, `addLists` and `addEditions`. No behaviour change. The admin checks are clean, its 146 tests pass, and it builds.

### 2026-12-06 — PR MatrimPathak/chapter#23: flaky author-photo test and the last Sonar issue (Auto-fix)

- **CI failure.** The "Flutter app" check failed on the author-photo test. On CI, the photo's disk cache left a timer running after the test ended. The author page now gets its photo through `authorPhotoProvider`, and the test app swaps in a blank in-memory picture. The path stand-in is no longer needed in that test. `flutter analyze` is clean and the catalogue flow tests pass (10).
- **Sonar.** `listChanged` no longer takes an `isNew` flag: a new book passes `null` as its "before" list. The admin checks are clean and its 146 tests pass.

### 2026-12-06 — PR MatrimPathak/chapter#23: the 52 SonarCloud maintainability issues (COMPLETED)

You asked for the 52 new issues SonarCloud raised on the PR to be fixed. No behaviour change was intended.
- **Admin site.** Complex functions are split into small helpers: the book form's save, the edition placeholder sync, the phone preview's book page, series rows, the rich-text reader and routes. Other fixes: nested ternaries became `if` statements, `.at(-1)`, `?.`, `String.raw`, and duplicate CSS rules merged. The `execCommand` calls now go through two helpers, each marked `NOSONAR` because there's no replacement API.
- **Functions.** The edition builder and the book builder are split up (`setIsbn`, `applyEditionFields`, `setDefaultEdition`). `void` was replaced with a `without()` helper, and `remove()` loses its unused admin argument. Renames now save the linked books together, and the name choices count their books together. Three loops stay one at a time on purpose, each with a comment and `NOSONAR`: new editions check ISBNs against the ones before them, and a name typed twice must make only one author or series. The memory store's nested ternary is gone.
- **Checks.** Admin site: prettier, tsc and eslint clean, 146 tests pass, build OK. Functions: build, lint and format clean, 250 tests pass. The emulator integration tests weren't run, because they clear `demo-chapter`.

### 2026-12-06 — PR MatrimPathak/chapter#23: SonarCloud gate and Codex review fixes (Auto-fix)

- **SonarCloud quality gate** (it failed on security B and reliability C). The three findings behind it are fixed:
  - `admin-web/scripts/build-for-deploy.mjs` runs the project's own `tsc` and `vite` with the same Node, instead of `npx` looked up on `PATH`
  - `reduce()` calls in `phonePreview.ts` and `chapterCatalog/service.ts` get a starting value
  - the 52 maintainability notes are left; they don't fail the gate
- **Codex review:**
  - **Renames past 500 books:** a new author or series name reached only the first 500 linked books. The store now reads linked books in id order a page at a time (`booksLinkedTo(…, after)`), and renames go through every page.
  - **Inherited edition covers:** a new edition without its own cover no longer gets a copy of the book's cover, so a later change to the book's cover reaches it. The app and admin site already show the book's cover for an edition without one.
- **Tests:**
  - functions: 250 passed (new: renames reach 501 books; a new edition's cover stays empty and follows the book's), lint, build and formatting clean
  - the paged query was checked against the Firestore emulator in a throwaway `demo-paging-check` project, without touching `demo-chapter`
  - admin-web: 146 passed

### 2026-12-06 — Merged `main` into PR MatrimPathak/chapter#23 (Auto-fix)

- **Why:** GitHub reported merge conflicts. Auto-fix, which you turned on for this PR, merged `origin/main` at `6dfb64d` in (no rebase, no force-push).
- **Subtitle, both intents kept:** `main` (MatrimPathak/chapter#22) shows the subtitle and leaves it out when missing or blank; this branch hides a subtitle that's clearly in another language. The merged book page does both:
  - shown when present and in the book's language
  - left out when missing, blank, or clearly another language
  - styled as you approved in the admin preview (Newsreader italic, muted)
- **Tests merged:** the three language tests stay, and `main`'s "no subtitle" and "blank subtitle" tests were added. `main`'s test showing "Flammen und Finsternis" on an English book was dropped, since that subtitle is hidden by the language rule. The library flow tests use `main`'s `revealOnPage` helper.
- **Also from `main`:** admin website Dependabot updates (`happy-dom` 21 and others in `admin-web/package*.json`).
- **This file:** both sides' history kept; the header combines them.

### 2026-12-06 — Committed, pushed, PR opened; installed on the Android phone

- **Asked:** "Okay commit", "push it once done", "open a PR", "Make sure the app changes are available on my samsung".
- **Verified first:** `flutter analyze` and `dart format` clean, `flutter test` 803 passed and 24 skipped; admin-web 146 passed.
- **Commit:** `f4a6a16` "Chapter's own catalogue in the admin site, phone previews, and cover colours on author and series pages". It has 67 paths, staged by name. `.claude/launch.json` (a local preview helper) was left out.
- **Branch and PR:** `claude/isbn-conflict-admin-panel-cfa5fc` was pushed to `origin`, and PR MatrimPathak/chapter#23 opened into `main`. Not merged.
- **Conflicts:** the branch conflicts with `main` in 5 files: `PROJECT_STATUS.md`, `book_detail_screen.dart`, `book_page_sections_test.dart`, `discovery_flow_test.dart` and `library_flow_test.dart`. MatrimPathak/chapter#22 on `main` shows every subtitle, while this branch hides subtitles in another language. The conflicts are left for the user's decision.
- **Phone:** the prod build was installed over the existing `com.chapterreads.chapter` on the Galaxy S23 (SM-S911B), which keeps its data. Its signing key matched this Mac's debug key. It was built with `APP_CHECK_DEBUG=true` and the Google sign-in client id, as `docs/07-release-runbook.md` describes. It launched with the debug App Check provider and no errors. Backend changes (functions and rules) are not deployed to prod.
- **This entry:** written after the commit; committed with the merge of `main`.

### 2026-12-06 — App author and series pages: colours from the photo and book 1's cover (COMPLETED)

- **Asked:** "Make the author page in the app use the cover colours". When asked which picture, the answer was "Author photo only". Then: "Make the series page use the cover colours too".
- **Scope:**
  - The app's `AuthorScreen` takes its colours from the author's photo.
  - `SeriesScreen` takes its colours from book 1's cover: the first main book, the one on top of the header, and the reader's own cover when they have one.
  - Both use `CoverThemed`, as the book page does. No photo or cover, or one that can't be read, keeps the normal colours.
  - The admin site's author and series previews do the same.
- **Acceptance criteria:**
  - With a photo or cover, the page and its app bar use its colours; without one, the app theme stays.
  - `flutter analyze`, `dart format`, `flutter test` and the admin-web checks pass.
- **Built:**
  - **App:**
    - `author_screen.dart` and `series_screen.dart` wrap their `Scaffold` in `CoverThemed`.
    - The series page picks book 1 with `SeriesFacts`, so a novella listed first doesn't set the colours.
    - The author avatar now has `onForegroundImageError`. A photo that won't load leaves the initial quietly instead of reporting an image error.
  - **Admin:**
    - The author preview takes its colours from the photo, and the series preview from book 1's cover.
    - The preview's cover colours now also include the app's highlight colours (Material's tertiary, about 60° round from the main colour) and the soft accent. So the series header card changes with the cover, as in the app.
  - **Limit, admin preview only:** a browser can only read an image's colours when its host allows it. Hardcover's photo hosts (`assets.hardcover.app`, `production-img.hardcover.app`) don't, so Hardcover author photos keep the app's colours in the admin preview. The captions say so. The app isn't affected: it reads images directly.
- **Files modified:**
  - `app/lib/features/catalog/presentation/author_screen.dart`, `series_screen.dart`
  - `app/test/features/catalog/discovery_flow_test.dart`
  - `admin-web/src/views/peoplePreview.ts`, `phonePreview.ts`, `styles.css`
  - this file
- **Tests:**
  - **App:** `discovery_flow_test.dart` 10 passed. New tests:
    - the author page uses the photo's colours
    - an author without a photo keeps the app's colours
    - the series page uses book 1's cover, not a novella listed before it
  - **Admin:** `admin-web/`: `npm test` 146 passed. tsc, lint and formatting are clean, and the build succeeded.
  - **In the test environment:**
    - Shatter Me's series preview took book 1's cover colours: a quiet grey, from a mostly grey cover
    - the author preview took colours from a readable image put in the photo field (not saved, and put back after)
    - Tahereh Mafi's Hardcover photo can't be read by the browser, as described above
  - **Full app suite:** see the report.
- **Git:** unstaged. NOT GRANTED.

### 2026-12-06 — Admin site: author and series previews; full description placeholder (COMPLETED)

- **Asked:** "Add a preview for the author and series", then "The edition description placeholder text only shows 3 lines and not the entire thing".
- **Scope:**
  - **Author page** (adding or editing): a phone preview beside the form, laid out like the app's `AuthorScreen`: round photo or initial, name, dates, photo credit, bio card (or "No biography available."), then Books.
  - **Series page** (adding or editing): a phone preview beside the form, laid out like the app's `SeriesScreen`: header card with fanned covers, name, "by" author, pills (books, Complete or Ongoing, years, pages in all), the "Start with" card, About the series (five lines, Show more), Reading order, then Novellas and extras.
  - Both previews update as you type and use the app's own colours: these screens don't take colours from a cover.
  - **Description placeholder:** an empty edition description shows the whole of the book's description as placeholder text, not a cut-off part.
  - No new dependencies.
- **Acceptance criteria:** both previews show and follow the form as you type; the empty description box shows the whole placeholder; tests, tsc, lint, formatting and build pass; checked in the browser without saving anything.
- **Risks:** the app's progress card and library marks depend on the reader. The preview shows a reader who hasn't started the series and has none of its books.
- **Built:**
  - **Author preview:** a phone beside the author form, as the app's author page. It shows the round photo (or the name's first letter), the name, "Born …" or "… – …" (a death date alone isn't shown, as in the app), the photo credit (only with a photo), the bio in full in a card (or "No biography available."), then Books with cover and year. It updates as you type, including the bio.
  - **Series preview:** a phone beside the series form, as the app's series page:
    - the header card in the app's highlight colour, with up to four covers fanned
    - the name and "by" author (the catalogue's, else most books' author)
    - pills: books, Complete or Ongoing, years of books out so far, pages in all (only when every book's is known)
    - the "Book 1 is where the story begins" card with "Start with …"
    - About the series, five lines then Show more
    - Reading order: "Book N", title, year and pages, "Coming YYYY" for books not out yet, and a chevron
    - Novellas and extras
    - Complete or Ongoing changes as soon as it's picked.
  - **Shared:** both use the app's own colours (these screens don't take a cover's) and follow light and dark mode. Both show on "Add an author" and "Add a series" too. The phone frame, status bar and `withPreview` now come from `phonePreview.ts` and are shared with the book page.
  - **Description placeholder:** an empty description box shows the whole placeholder. Before, the text was cut at 400 characters and clipped to the box's empty height. Now the box grows to fit it and scrolls past its tallest. This applies to every rich text box.
- **Files created:** `admin-web/src/views/peoplePreview.ts`.
- **Files modified:** `admin-web/src/views/phonePreview.ts`, `chapterPeople.ts`, `chapterBook.ts`, `widgets.ts`, `chapterViews.test.ts`, `styles.css`; this file.
- **Tests:** `admin-web/`: `npm test` 146 passed (new: the author preview follows typing, the series preview with its pills, numbers and extras follows Complete, and the series facts with years, pages and "Coming"). tsc, lint and formatting are clean, and the build succeeded. In the test environment:
  - Shatter Me's series page showed the fanned covers, "by Tahereh Mafi", the pills (4 books · Ongoing · 2011–2018) and the four reading-order cards, in light and dark mode
  - Tahereh Mafi's author page showed the photo, dates, bio and Books
  - Shatter Me's edition showed all 1,560 characters of the description placeholder
  - nothing was saved
- **Known:** the app shows an author's dates as stored, and the preview does the same (Tahereh Mafi's test data has "Born 2017-11-14"). The series rating pill isn't shown because the catalogue doesn't have ratings.
- **Git:** unstaged. NOT GRANTED.

### 2026-12-06 — Admin site: delete an open edition (COMPLETED)

- **Asked:** "when a book edition is expanded there is no delete option."
- **Built:** an open edition's "Edit edition" box now has the trash icon in its top right corner ("Delete this edition"). It asks first, like the one on the row. The row's icon and the open form's icon share one `deleteEditionButton`. A new `corner()` helper puts it in place, and the draft edition's icon uses it too.
- **Files modified:** `admin-web/src/views/chapterBook.ts`, `styles.css`, `views/chapterViews.test.ts`; this file.
- **Tests:** `admin-web/`: `npm test` 143 passed (the edition test now also deletes from the open form and expects one delete call). tsc, lint and formatting are clean, and the build succeeded. In the test environment, opening Shatter Me's edition showed the icon top right of the box. It was not clicked, so nothing was deleted.
- **Git:** unstaged. NOT GRANTED.

### 2026-12-06 — Admin site: rows open with a chevron; trash icons (COMPLETED)

- **Asked:** "Remove the edit buttons and add right chevrons and should open when clicked anywhere. Remove the Remove button and add a delete trash icon."
- **Built:**
  - **Lists:** Your books, Authors, Series, the Hardcover catalog and a book's Editions have no Edit button. Each row ends in a › and opens wherever it's clicked: the chevron's click area covers the row, and the row lights up on hover. It's still one link or button, with a label such as "Edit The Deal", for keyboard and screen readers. The Hardcover catalog's "Keep in merge" and "Duplicate" buttons still work on their own.
  - **Trash icons** replace the Remove buttons: on a series row ("Remove this series from the book"), on a draft edition (top right of its box, "Remove this edition"), and on a saved edition ("Delete this edition"). The saved edition still asks first, now titled "Delete this edition?". The icon turns red on hover.
  - New `rowOpener` and `trashButton` in `views/kit.ts`.
- **Files modified:** `admin-web/src/views/kit.ts`, `catalogue.ts`, `chapterPeople.ts`, `find.ts`, `chapterBook.ts`, `chapterViews.test.ts`, `styles.css`; this file.
- **Tests:** `admin-web/`: `npm test` 143 passed (new: row chevron link, edition opens from its row and deletes after asking, series trash), tsc, lint and formatting clean, build succeeded. In the test environment:
  - clicking a book row's text opened the book, and clicking an edition row opened its form
  - the series and edition trash icons were in place, and Edition 2's sat top right
  - nothing was deleted or saved
- **Git:** unstaged. NOT GRANTED.

### 2026-12-06 — App book page: subtitle in the book's language, full language names (COMPLETED)

- **Asked:** "Yes, update the app" (show the subtitle and full language names, like the preview). Asked about the 10 Nov decision to hide subtitles (PR #9, wrong-language Hardcover subtitles), the answer was "Only keep if it matches the language".
- **Scope:** `app/` book page (`book_detail_screen.dart`) shows the book's subtitle under the title only when it's in the book's language. Its language is told from common words and letters (English, German, French, Spanish, Italian, Dutch, Portuguese) and the alphabet. Clearly another language means hidden; can't tell means shown. Details writes language names in full (2- and 3-letter codes). The admin preview uses the same rule and names. No new dependencies.
- **Acceptance criteria:** "Flammen und Finsternis" stays hidden on an English book (existing test kept); an English subtitle shows; language names are written in full; `flutter analyze`, `dart format`, `flutter test` and the admin-web checks pass.
- **Risks:** the language guess is a heuristic; short subtitles can't be told and are shown.
- **Built:**
  - New `app/lib/features/catalog/domain/book_language.dart` with `languageName` (about 40 languages, 2- and 3-letter codes), `guessLanguage` and `subtitleMatchesLanguage`. The book page shows the subtitle (Newsreader italic, muted) under the title when it matches the shown edition's language (else the book's, else English), and Details writes the language in full ("German" for `ger`).
  - The 10 Nov rule (TD from PR #9, hide every provider subtitle) is replaced by "hide a subtitle in another language". The common-word lists leave out words that are also everyday English ("as", "do", "die", "met", "la"), so English subtitles aren't hidden by mistake.
  - The admin preview uses the same rules and names (`admin-web/src/languages.ts`, same test cases as the app's).
- **Files:**
  - created: `app/lib/features/catalog/domain/book_language.dart`, `app/test/features/catalog/book_language_test.dart`, `admin-web/src/languages.ts`, `admin-web/src/languages.test.ts`
  - modified: `app/lib/features/catalog/presentation/book_detail_screen.dart`, `app/test/features/catalog/book_page_sections_test.dart`, `app/test/features/catalog/discovery_flow_test.dart` (an English subtitle on an English book is now shown), `app/test/features/library/library_flow_test.dart` (scrolls to items the extra line moved below the test screen), `admin-web/src/views/phonePreview.ts`, `admin-web/src/views/chapterViews.test.ts`, this file
- **Tests:** `app/`: `dart format --set-exit-if-changed` clean, `flutter analyze` no issues, `flutter test` 800 passed (24 skipped, as before). `admin-web/`: `npm test` 141 passed; tsc, lint and formatting clean; build succeeded. Not run on a device or simulator.
- **Git:** unstaged. NOT GRANTED.

### 2026-12-06 — Part 4 follow-up 4: series books and subtitle in the preview; language list (COMPLETED)

- **Asked:** "Show the series books in the preview too. Also make the language a dropdown." and "Also show the subtitle in the preview".
- **Built:**
  - **In this series** in the preview, laid out like the app's row: 104 pt covers with title and "Book N", "Novella or extra" or "This book". The main series' books are loaded once per series, and the book being edited sits at the number typed in the form. Like the app, it's shown when the series has at least two books. New `withThisBook` in `chapterBook.ts`.
  - **Subtitle** under the title in the preview (the book's, else the edition's). Note: the app's book page doesn't show subtitles yet.
  - **Language list:** an edition's language is now picked from a list (English first, then about 40 languages by name, stored as ISO 639-1 codes). An edition saved with another code keeps it. Since a list can't show placeholder text, its empty choice says "Same as Edition 1 (French)" (or "the main edition") when that's what will be used.
- **Files modified:** `admin-web/src/chapterForms.ts` (`LANGUAGE_OPTIONS`, `languageLabel`), `views/kit.ts` (keeps a saved value the list lacks), `views/chapterBook.ts`, `views/phonePreview.ts`, `views/chapterViews.test.ts`, `styles.css`; this file.
- **Tests:** `admin-web/`: `npm test` 136 passed; tsc, lint and formatting clean; build succeeded. In the test environment (nothing saved): picking the "Shatter Me" series at number 2 showed its four books with this one after Book 2; the subtitle showed; Edition 2's language read "Same as Edition 1 (French)".
- **Note:** like the app, the preview writes languages other than English as their code ("fr"); the app only names English.
- **Git:** unstaged. NOT GRANTED.

### 2026-12-06 — Part 4 follow-up 3: sticky phone, light/dark mode, preview matches the app (COMPLETED WITH WARNINGS)

- **Asked:** "Make the preview sticky even if I at the top of the screen… Also make a light and dark mode toggle. Also the preview does not match up properly with the existing UI of the mobile app."
- **Built:**
  - **Sticky from the top:** on the add and edit pages the phone now sits beside the page heading, so it's in view (and stays) from the top of the page. It's hidden while a book is loading or can't be found.
  - **Light/dark toggle** in the sidebar (under Sign out). It follows the device's setting until used, then keeps the choice in this browser (`localStorage`). A small script in `index.html` sets it before the page draws, so there's no flash. The styles now key on `data-theme` instead of the system setting. New `src/theme.ts`.
  - **Preview rebuilt from the app's book page** (`book_detail_screen.dart`) and design system:
    - drawn at an iPhone's real size (390×844) and scaled down, so the app's sizes, type (Newsreader 400 for the title, Plus Jakarta Sans) and spacing apply as they are
    - status bar and app bar with back arrow
    - 176 pt cover with 4 pt corners, or the app's title-on-colour cover when there's no picture
    - authors and "Book N of Series" as accent links without "by"
    - pages · year
    - Buy and Add to library, Add to wishlist and Report a problem
    - About this book in a card, as plain text cut at six lines with Show more, as the app shows it
    - genre chips only: the app doesn't show tropes or moods
    - About the author with View author, or "No biography available."
    - Details card with the app's 112 pt labels, dates written "12 Mar 2016", and language names as the app writes them
    - like the app, the page takes its colours from the cover, and it follows the page's light or dark mode
- **Bug found in the browser and fixed:** the cover's colours couldn't be read the first time, because the browser reused the visible image's cached copy, which isn't readable. It now retries once at a separate address.
- **Files:**
  - created: `admin-web/src/theme.ts`, `theme.test.ts`, `views/phonePreview.test.ts`
  - modified: `admin-web/index.html` (theme script; Newsreader 400 and italic), `src/main.ts`, `src/views/phonePreview.ts`, `views/chapterBook.ts`, `views/chapterViews.test.ts`, `styles.css`, `README.md`, this file
- **Tests:** `admin-web/`: `npm test` 134 passed; tsc, lint and formatting clean; build succeeded. In the test environment:
  - the phone sat beside the heading at the top and stayed in view while scrolling
  - the toggle switched to light and back, and the phone followed
  - the cover's colours applied
  - the edit page for "Shatter Me" showed it like the app (viewed only, nothing saved)
- **Warnings:**
  - Cover colours are a close approximation of Material's (the app uses Material's own colour generator). Covers whose servers don't allow reading the picture keep the app's normal colours.
  - "In this series" (the other books in the series) isn't in the preview, because it needs the other books.
  - The app shows descriptions as plain text, so rich formatting doesn't show there yet.
- **Git:** unstaged. NOT GRANTED.

### 2026-12-05 — Part 4 follow-up 2: placeholder text only; narrators only for audio (COMPLETED)

- **Asked:** "I said to show as placeholder text in text fields. These fields are filled. Also narrators must only be shown in audiobooks right?" Also asked why the edit page said "This book is yours: nothing from Hardcover changes it. Empty a field to clear it."
- **Changed:**
  - Edition 1 no longer fills in its fields. The book's title, subtitle, published date, cover and description show as placeholder text and are used unless something is typed. Edition 1 is always saved. The "mirror" mode from follow-up 1 was removed. Every edition now works the same way: Edition 1 takes its placeholders from the book, later ones from Edition 1, and on the edit page a new edition takes them from the main edition and an existing one from the book.
  - Placeholder text is now italic and fainter, so it doesn't look like a filled-in value.
  - Narrators moved into the audiobook row, which shows only for Audiobook and Audible. Hidden narrators aren't saved.
  - Removed the "This book is yours…" note from the edit page. It was a leftover from part 1 (Chapter's books are never overwritten by Hardcover) and didn't help.
- **Files modified:** `admin-web/src/views/chapterBook.ts`, `views/chapterViews.test.ts`, `styles.css`; this file; `admin-web/README.md`.
- **Tests:** `admin-web/`: `npm test` 130 passed; tsc and lint clean, formatted. In the test environment, Edition 1's and Edition 2's fields were empty and showed the book's title, date and cover as placeholders. Narrators were hidden for Paperback and shown with hours and minutes for Audiobook.
- **Git:** unstaged. NOT GRANTED.

### 2026-12-05 — Part 4 follow-up: Edition 1 follows the book; audiobook length only for audio (COMPLETED)

- **Asked:** "Edition 1 should have the same details as the book… For other editions, show the details in the field as a placeholder", and "The Audiobook hours and minutes should only be shown for audiobooks".
- **Built:**
  - **Edition 1** copies the book's title, subtitle, published date, cover and description as you type them. A field you change in Edition 1 stops following the book. When saving, values that match the book are left blank, so the edition keeps using the book's.
  - **Later editions** (and a new edition on the edit page) show Edition 1's title, subtitle, date, publisher, pages, language and cover as greyed-out placeholders. They're used unless you type something else. Existing editions show the book's values as placeholders.
  - **Audiobook hours and minutes** are only shown when the format is Audiobook or Audible. Hidden values aren't saved.
  - A short note in each edition explains which of these it does.
- **Bug found in the browser and fixed:** the audio row was marked hidden but still showed, because the `.row` style overrode it. Added a global `[hidden] { display: none !important; }` in `styles.css`. The unit tests check the attribute, not the styling, so they couldn't catch it.
- **Files modified:** `admin-web/src/views/chapterBook.ts`, `views/widgets.ts` (editor placeholder and `set`), `views/chapterViews.test.ts`, `chapterForms.ts`, `chapterForms.test.ts`, `styles.css`; `functions/src/chapterCatalog/service.ts` plus its test (a new book takes pages, language and cover from its first edition); `admin-web/README.md`; this file.
- **Tests:** `admin-web/`: `npm test` 130 passed; tsc, lint, prettier and build clean. `functions/`: 248 passed. In the test environment: Edition 1 showed the book's title, date and cover; Edition 2 showed them greyed out; the audio row was hidden for Paperback and shown after switching to Audiobook.
- **Git:** unstaged. NOT GRANTED.

### 2026-12-05 — Chapter's catalogue, part 4: the book form (COMPLETED WITH WARNINGS)

- **Built:** (TD-72)
  - **Editions, no "First edition":** the add page has an Editions section where you add as many editions as you like, each with its own title, subtitle, description (rich text), format, ISBN, publisher, date, pages, language, audiobook length, cover and narrators/illustrators/translators. The first filled one is shown first in the app; empty ones are skipped. Existing editions are edited with the same fields. A new book takes its pages, language and cover from its first edition when it doesn't give them.
  - **Pickers:** authors and series are chosen from a list that searches your catalogue as you type (arrow keys and Enter work). The last option, "Add “…” as a new author/series", opens the full author or series form in a dialog and picks the new record. Books are saved with the ids picked.
  - **No box sets:** a series entry is now the series, its number and main/extra; the "Shown as" label is gone.
  - **Rich text:** book, edition and series descriptions and author bios use an editor with text style (paragraph, heading, subheading, quote), bold, italic, underline, strikethrough, bulleted and numbered lists, links, left/centre/right/justify, divider, clear formatting, undo and redo. Pasted text keeps only those things.
  - **Pills:** genres, tropes and moods become pills as soon as you type ";" (or press Enter); × or Backspace removes one.
  - **Covers:** a live cover preview beside every cover link (book and each edition), and a round photo preview for authors.
  - **Phone preview:** beside the form on wide screens (below it on narrow ones), the book page as the app shows it: cover, title, authors, "Book N of Series", pages, About this book, genre/trope/mood pills, Details from the edition shown first, edition count, About the author. It updates as you type. The book pages now use the full width.
- **Files created:** `functions/src/chapterCatalog/rich.ts`, `rich.test.ts`; in `admin-web/src/`: `rich.ts`, `rich.test.ts`, `views/widgets.ts`, `views/phonePreview.ts`.
- **Files modified:** in `functions/`: `src/chapterCatalog/store.ts`, `service.ts`, `callables.ts`, `service.test.ts`, `test/integration/chapterStore.test.ts`; in `admin-web/src/`: `types.ts`, `chapterForms.ts`, `chapterForms.test.ts`, `views/chapterBook.ts`, `views/chapterPeople.ts`, `views/chapterViews.test.ts`, `styles.css`; `admin-web/README.md`; `docs/03-data-architecture.md`; this file. No dependencies added (an editor library and an HTML sanitizer were refused by the permission check).
- **Tests:**
  - `functions/`: lint, typecheck and formatting clean; `npm test` 248 passed. Emulator suites (run on separate ports so the test environment's data stayed): rules 80 passed, integration 22 passed, including a new test that saves every rich-text block, several editions, tropes and moods to Firestore.
  - `admin-web/`: lint, typecheck and formatting clean; `npm test` 128 passed; `npm run build` succeeded.
  - `app/`: not changed in this part (its Add a book sends a plain description, which becomes paragraphs; covered by the server tests). `flutter analyze` / `flutter test` last run in part 3.
  - **In the test environment (emulators):** added an author and a series from the dialogs, picked existing ones by typing, made pills with ";", wrote a description with a list, added a book with a paperback and an audiobook edition (own title, narrators), checked the phone preview, edited the audiobook edition's description and read it back from Firestore.
- **Bug found and fixed while testing:** lists were stored as a list of lists, which Firestore refuses ("invalid nested entity"); the in-memory unit tests couldn't see it. List items are now `{content: [...]}` and an emulator test covers it.
- **Acceptance criteria:** AC1–AC6 met (AC6: the Flutter app is unchanged in this part).
- **Warnings:**
  - The app still shows the plain-text description; showing rich text comes with the switch-over.
  - The editor uses the browser's built-in editing (`execCommand`): old but supported everywhere; whatever it produces goes through the allow-list.
  - Nothing deployed (NOT GRANTED). The emulators were restarted once to load the new functions, with their data saved and loaded back.
- **Git:** all changes unstaged on `claude/isbn-conflict-admin-panel-cfa5fc`. Commit, push and merge NOT GRANTED.

### 2026-12-05 — Staging environment (COMPLETED WITH WARNINGS)

- **Built:** (TD-71)
  - `.firebaserc` alias `staging` → `chapter-reads-staging`.
  - The admin website's Hosting predeploy now runs `npm run build:deploy` (`admin-web/scripts/build-for-deploy.mjs`). It builds with `.env.staging` for the staging project and with the production settings for `chapter-reads-prod`. It refuses any other project, empty settings, settings for another project, or emulator mode.
  - New scripts: `npm run dev:staging` and `npm run build:staging`. `admin-web/.env.staging` is tracked; it holds public values only and is empty for now.
  - App: a `staging` flavor (`--flavor staging -t lib/main_staging.dart`). On Android it's `com.chapterreads.chapter.staging`, named "Chapter Staging", and installs beside the real app. It has no telemetry. Its options file stops start-up with instructions until filled in.
  - `docs/08-staging.md`: creating the project, the one-time setup, and "staging, then production, then merge". Linked from the release runbook and the admin website README.
- **Files created:** `docs/08-staging.md`; in `admin-web/`: `.env.staging`, `scripts/deploy-mode.mjs`, `scripts/build-for-deploy.mjs`, `scripts/deploy-mode.test.mjs`; in `app/`: `lib/main_staging.dart`, `lib/core/firebase/firebase_options_staging.dart`, `test/app/staging_config_test.dart`.
- **Files modified:** `.firebaserc`, `firebase.json` (Hosting predeploy); in `admin-web/`: `package.json`, `.gitignore`, `vite.config.ts`, `eslint.config.mjs`, `README.md`; in `app/`: `lib/app/app_config.dart`, `android/app/build.gradle.kts`; `docs/07-release-runbook.md`; this file. No dependencies added.
- **Tests:**
  - `admin-web/`: lint and typecheck clean; `npm test` 119 passed. `build:deploy` checked by hand: it refuses `demo-chapter` and the unfilled staging settings.
  - `app/`: `flutter analyze` no issues; staging config tests 2 passed; full `flutter test`: 793 passed, 24 skipped. `flutter build apk --debug --flavor staging -t lib/main_staging.dart` succeeded.
- **Acceptance criteria:** AC1–AC4 met.
- **Warnings:**
  - BLOCKED until you create the project and do the one-time setup in docs/08-staging.md §1–3. Nothing is deployed (NOT GRANTED).
  - iOS has no staging scheme: the staging entry point uses the production bundle id, which needs registering in the staging project too.
  - The project ID `chapter-reads-staging` may be taken; if so, it needs changing in four places.
- **Git:** all changes unstaged on `claude/isbn-conflict-admin-panel-cfa5fc`. Commit, push and merge NOT GRANTED.

### 2026-12-05 — Chapter's catalogue, part 3: the open items (COMPLETED WITH WARNINGS)

- **Built:** (TD-70)
  - **Deleting:** `chapterDelete` removes a book and frees its ISBNs in one transaction, or an author or series that no book names (otherwise refused, saying how many books do). The website's book, author and series pages have a Delete button with a confirmation.
  - **Same names:** two authors (or series) can share a name. Authors get a "tells them apart" note. A typed name that matches several is refused with the choices; the website then asks "Which John Smith do you mean?" and saves again with the pick, or with a new record.
  - **Narrators, illustrators and translators** on each edition, searchable; edited on the edition form and shown in the editions list ("Narrated by …").
  - **App:** the in-app Admin page's Add a book now saves to your catalogue (`chapterUpsertBook`) and goes back with "Added to your catalogue"; At a glance shows "Your books". Correcting a Hardcover book is unchanged.
  - **Fixed in passing:** the Firebase web SDK adds the HTTP status to server messages ("… instead. [409]"); the website now drops it. Not-found messages say what wasn't found.
- **Files created:** `app/test/features/admin/admin_repository_test.dart`.
- **Files modified (beyond parts 1 and 2):** `functions/src/chapterCatalog/{store,firestoreStore,service,callables,service.test}.ts`, `functions/src/admin/{service,callables}.ts` (error details), `functions/src/index.ts`, `functions/test/integration/chapterStore.test.ts`; `admin-web/src/{api,api.test,firebase,types,chapterForms,chapterForms.test,styles.css}`, `admin-web/src/views/{kit,chapterBook,chapterPeople,chapterViews.test}.ts`, `admin-web/README.md`; `app/lib/features/admin/{data/admin_repository,domain/admin_models,presentation/admin_screens}.dart`, `app/lib/l10n/app_en.arb`; `docs/03-data-architecture.md`, this file. No dependencies added or removed.
- **Tests:**
  - `functions/`: lint, typecheck, prettier clean; `npm test` 15 files, 238 passed; emulator rules 80 passed, integration 4 files, 21 passed.
  - `admin-web/`: lint, typecheck, prettier clean; `npm test` 7 files, 116 passed; build succeeded.
  - `app/`: `flutter analyze` no issues; tracked files formatted; `flutter test test/features/admin` 4 passed; full `flutter test`: 791 passed, 24 skipped.
- **End to end (AC6):** the website against the Auth, Firestore and Functions emulators, signed in as an emulator admin: added two authors called John Smith, added a book naming "John Smith" (asked which one, linked the one picked), added an audiobook edition with two narrators, was refused deleting the author while the book named them, deleted the book and checked its ISBN entry was gone. This found the "[400]" suffix, now fixed. The emulator's sign-in popup doesn't work in the built-in browser, so the test account was signed in through the page's Firebase SDK.
- **Acceptance criteria:** AC1–AC7 met.
- **Warnings:**
  - Not deployed (functions NOT GRANTED).
  - Deleting is permanent: there's no undo.
  - In the app, a name several authors share shows the server's message and sends you to the website to choose.
  - Narrators are plain names, not author records with pages.
  - The in-app Admin form was checked by unit test, not run on a device.
- **Git:** all changes unstaged on `claude/isbn-conflict-admin-panel-cfa5fc`. Commit, push and merge NOT GRANTED.

### 2026-12-05 — Chapter's catalogue, part 2: authors, series and editions (COMPLETED WITH WARNINGS)

- **Built:** everything the app shows for a book, author and series can now be kept in Chapter's own catalogue (TD-69). Server: `chapter_authors` (name, bio, photo link and credit, birth and death dates) and `chapter_series` (name, description, complete yes/no/unknown, planned number of main books); books link to them by id, created or matched when a name is typed on a book, and renaming one updates its books. Books gain tropes and moods (`tags`) beside the genre pills, several series each with number, optional label and main/extra, and a chosen default edition. Editions are added, edited (every field, audiobook length included) and removed one by one; the ISBN index frees an ISBN when its edition changes or goes. Author pages list their books oldest first; series pages list books in order, count main books and name the main author. Callables: `chapterUpsertBook`, `chapterSaveEdition`, `chapterRemoveEdition`, `chapterUpsertAuthor`, `chapterUpsertSeries`, `chapterGet`, `chapterFind` (part 1's `chapterGetBook` and `chapterFindBooks`, never deployed, are gone); `adminStats` returns counts of your books, authors and series. Admin website: Your books, Authors and Series pages (newest first, search); a book page with linked author and series, pills, a series editor and an editions manager; author pages with photo and books; series pages with books in order; At a glance shows the three counts. The Hardcover-catalog form lost its unused "Add a book" view (adding now always goes to your catalogue).
- **Files created:** `admin-web/src/chapterForms.ts`, `chapterForms.test.ts`, `views/kit.ts`, `views/chapterBook.ts`, `views/chapterPeople.ts`. Rewritten from part 1: `functions/src/chapterCatalog/{store,firestoreStore,service,callables}.ts` and their tests, `admin-web/src/views/catalogue.ts`, `views/chapterViews.test.ts`.
- **Files modified (beyond part 1):** `functions/src/admin/callables.ts` (three counts), `functions/src/index.ts`, `functions/test/rules/firestore.rules.test.ts`, `firebase/firestore.rules` (comment), `admin-web/src/{api,api.test,types,routes,routes.test,main,styles.css}`, `admin-web/src/views/{bookForm,overview}.ts`, `admin-web/README.md`, `docs/03-data-architecture.md`, this file. No dependencies added or removed. App (`app/`) untouched.
- **Tests:** `functions/`: lint, typecheck, prettier clean; `npm test` 15 files, 231 passed; `npm run test:emulator` rules 80 passed, integration 4 files, 20 passed. `admin-web/`: lint, typecheck, prettier clean; `npm test` 7 files, 105 passed; `npm run build` succeeded. Typecheck caught a bug before it shipped (an author's book list passed the list index as the series link, dropping series names); fixed, with a test.
- **Looked at in the browser:** the book page (header links, pills, series rows, editions, edition editor), the series page and the author page, at desktop and phone width, through a temporary harness page with sample data that was deleted afterwards. Fixed from that: the edition editor was squeezed into a narrow column, and a series-row placeholder was cut off.
- **Acceptance criteria:** AC1–AC7 met by the tests above.
- **Warnings:** not deployed (functions NOT GRANTED). Not tried end to end against the emulators with sign-in. Two different authors with the same name link to one record. Deleting books, authors or series isn't possible yet. Narrators and illustrators aren't kept. The app's in-app Admin page still adds to the provider catalog.
- **Next:** review; deploy functions when you approve; then point the in-app Admin page at your catalogue; later, the switch-over.
- **Git:** all changes unstaged on `claude/isbn-conflict-admin-panel-cfa5fc`. Commit, push and merge NOT GRANTED.

### 2026-12-05 — Chapter's own catalogue (COMPLETED WITH WARNINGS)

- **Built:** a separate catalogue for the books you add (TD-68). Server: `chapter_works` + `chapter_isbn`, written in one transaction that refuses an ISBN only when another book of *your* catalogue has it; callables `chapterUpsertBook`, `chapterGetBook`, `chapterFindBooks` (admin claim); `adminStats` also returns `chapterBooks`. The provider catalog code is unchanged apart from two things: the admin form's field handling moved into an exported `overrideFromInput` (same behaviour), and the shared-catalog ISBN conflict now reads "Another book in the Hardcover catalog (<id>) already has ISBN … Merge the two instead." Admin website: Add a book saves to your catalogue; new Your catalogue page (newest first, search by words, ISBN or id) and Edit your book page (`#/book/<id>`); Find and edit is now labelled Hardcover catalog and works as before; At a glance shows "In your catalogue". The ISBN conflict message comes from the server and names your book that has it.
- **Files created:** `functions/src/chapterCatalog/{store,firestoreStore,service,instance,callables}.ts`, `functions/src/chapterCatalog/service.test.ts`, `functions/test/integration/chapterStore.test.ts`, `admin-web/src/views/catalogue.ts`, `admin-web/src/views/chapterViews.test.ts`.
- **Files modified:** `functions/src/admin/service.ts`, `functions/src/admin/callables.ts` (exports `options`, `handle`, `WorkFields`; stats count), `functions/src/index.ts`, `functions/test/rules/firestore.rules.test.ts`, `firebase/firestore.rules` (comment only; the catch-all already denied the new collections), `admin-web/src/{api,api.test,types,routes,routes.test,main}.ts`, `admin-web/src/views/{bookForm,overview}.ts`, `docs/03-data-architecture.md`, `admin-web/README.md`, this file. No files deleted; no dependencies added or removed. App (`app/`) untouched.
- **Tests:** `functions/`: lint, typecheck, prettier clean; `npm test` 15 files, 224 passed; `npm run test:emulator` rules 80 passed, integration 4 files, 20 passed (4 new, on the Firestore emulator). `admin-web/`: lint, typecheck, prettier clean; `npm test` 6 files, 78 passed (view tests render Add a book, Your catalogue and Edit your book in happy-dom); `npm run build` succeeded.
- **Acceptance criteria:** AC1–AC7 met by the tests above. AC5 (non-admins refused) relies on the existing `requireAdmin` tests; the new callables call it first.
- **Warnings:** not deployed: the live admin site keeps failing to add a book until the functions are deployed (NOT GRANTED). Not tried in a browser against the emulators (needs the Functions and Auth emulators with an admin claim). The app's in-app Admin page still adds books to the provider catalog. You can't yet delete a book or remove an edition from your catalogue.
- **Next:** review; deploy functions when you approve; then a phase to point the app's in-app Admin page at your catalogue, and later the switch-over (readers read your catalogue first, Hardcover as fallback).
- **Git:** all changes unstaged on `claude/isbn-conflict-admin-panel-cfa5fc`. Commit, push and merge NOT GRANTED.
### 2026-12-06 — Book subtitle on the book page (COMPLETED)

- **Built:** the book page shows the subtitle under the title (centered, `titleMedium` in `onSurfaceVariant`, key `book-subtitle`). It's left out when the subtitle is missing or blank. This applies to catalog books and books added by hand.
- **Decision:** reverses the 2026-11 choice to hide the provider subtitle, at your request. A wrong-language subtitle from a provider will now show; fix it with an admin catalog override.
- **Files modified:** `app/lib/features/catalog/presentation/book_detail_screen.dart`; tests `app/test/features/catalog/book_page_sections_test.dart` (the old "does not show the provider subtitle" test replaced by shows / none / blank), `app/test/features/catalog/discovery_flow_test.dart` (now expects the subtitle), `app/test/features/library/library_flow_test.dart` (new `revealOnPage` helper, which scrolls "Start reading" and the owned-edition label into view because the subtitle line moves them down); this file. No files created or deleted; no dependencies changed.
- **Tests:** `flutter analyze` no issues; `dart format --set-exit-if-changed` on tracked Dart files, 0 changed; full `flutter test`: 789 passed, 24 skipped. Not checked on a device.
- **Next:** review, then publish when you approve.
- **Git:** unstaged on `claude/book-subtitle-details-f95697`. Git publishing authorization: NOT GRANTED.

### 2026-12-05 — Admin website Dependabot alerts (COMPLETED)

- **Built:** all four open Dependabot alerts in `admin-web/` fixed. #15 and #14 (high, GHSA-c8p4-j97h-3vg8, GHSA-834v-8h66-3h79): `happy-dom` 20.14.6 → 21.0.4, the smallest version fixing both, by raising the devDependency to `^21.0.4` (dev only, vitest's DOM environment). #13 (high, GHSA-m9gg-hp2v-232j) and #12 (low, GHSA-f596-whhp-79r4): `@grpc/grpc-js` 1.9.16 → 1.13.7 through a new `overrides` entry `"@firebase/firestore": {"@grpc/grpc-js": "~1.13.6"}`, since Firestore pins `~1.9.0`. `~1.13.6` keeps the smallest fixed minor line; npm picked its latest patch, 1.13.7. grpc-js 1.13 brings one new dependency, `@js-sdsl/ordered-map` 4.4.2, and drops `@types/node`.
- **Files modified:** `admin-web/package.json`, `admin-web/package-lock.json` (only those packages), this file. No files created or deleted; no source changes.
- **Tests:** in `admin-web/` after `npm ci`: `npm audit` 0 vulnerabilities; `npm run format:check` clean; `npm run lint` clean; `npm run typecheck` clean; `npm test` 5 files, 68 passed; `npm run build` succeeded (149 kB JS).
- **Warnings:** grpc-js 1.13 is outside Firestore's declared `~1.9.0`; it is only used by Firestore's Node build, not the browser bundle the site ships, so the site's runtime is unaffected. GitHub closes the alerts only once this reaches `main`.
- **Next:** review, then publish when you approve.
- **Git:** unstaged on `claude/ecstatic-herschel-0f37a3`. Git publishing authorization: NOT GRANTED.

### 2026-12-05 — Dependabot alerts on `main` (COMPLETED)

- **Built:** both open Dependabot alerts fixed by raising each package to the smallest fixed version. #10 (high, GHSA-cf2h-pxjq-68xw): `minimatch` under `@typescript-eslint/typescript-estree` 11.0.5 → 11.0.7, by raising the existing override in `functions/package.json` from `^11.0.1` to `^11.0.7` (dev only, used by ESLint). #11 (moderate, GHSA-7cfw-w2rf-f3jc): `fast-xml-parser` 5.12.0 → 5.12.1 in the lock file, still within `@google-cloud/storage`'s `^5.3.4`; it needs `fast-xml-builder` ^1.3.2, so that moved 1.3.1 → 1.3.2 too (runtime, through `firebase-admin`).
- **Files modified:** `functions/package.json` (one override), `functions/package-lock.json` (those three packages only; npm 10.9.9's unrelated rewrites of `libc` fields and an `xml-naming` patch bump were left out), this file. No files created or deleted; no dependencies added or removed. App (`app/`) untouched.
- **Tests (first pass):** in `functions/` after `npm ci`: `npm run lint` clean, `npm run typecheck` clean, `npm test` 12 files, 173 passed. `npm ls` showed `fast-xml-parser@5.12.1` and `minimatch@11.0.7 overridden`.
- **Follow-up, same day (your request "Yes, fix them here"):** the advisories `npm audit` still reported, each at its smallest fixed version: `minimatch` 11.0.7 → 11.0.10 (GHSA-c859-jr93-m5j4, GHSA-hqmv-qgp3-jx75, GHSA-3924-r96c-gp9w; override now `^11.0.10`); `cross-spawn` 7.0.6 → 7.1.1 (GHSA-ghv9-86vm-4v8m critical, GHSA-m6qr-m48x-3xhh, GHSA-w3gc-668g-rf8f; dev, through ESLint); `websocket-driver` 0.7.5 → 0.8.3 (GHSA-v36f-rjg3-3v46 critical and seven high; runtime, through `firebase-admin` → `@firebase/database` → `faye-websocket`), which needs `websocket-extensions` ≥ 0.2.0, so that moved 0.1.4 → 0.2.0. All are lock-file changes within existing ranges apart from the one override.
- **Final lock-file changes:** `minimatch` (under `typescript-estree`) 11.0.5 → 11.0.10, `fast-xml-parser` 5.12.0 → 5.12.1, `fast-xml-builder` 1.3.1 → 1.3.2, `cross-spawn` 7.0.6 → 7.1.1, `websocket-driver` 0.7.5 → 0.8.3, `websocket-extensions` 0.1.4 → 0.2.0. Nothing else.
- **Tests after the follow-up:** `npm ci`, then `npm audit` 0 vulnerabilities; lint and typecheck clean; `npm test` 173 passed; `firebase-admin/database` still loads. Emulator suites (`test:emulator`) not run; Chapter doesn't use Realtime Database, the only user of `websocket-driver`.
- **Warnings:** functions not deployed, so the runtime fixes (`fast-xml-parser`, `websocket-driver`) reach production only on the next deploy. GitHub closes the two alerts only once this reaches `main`.
- **Next:** review, then publish when you approve; deploy functions with the next release.
- **Git:** committed as `862b912` on local branch `claude/brave-euler-c66cc9` (your approval: "Commit"), then, on your instruction to use the open PR ("PR #19"), applied on top of `claude/book-app-features-roadmap-778c05`, with this file's conflicts resolved by keeping both sides. Merge NOT GRANTED.

### 2026-12-04 — Organic Discover, and the book page error fixed (COMPLETED WITH WARNINGS)

- **Built:** (1) Discover is built from your own reading (TD-65): "Because you're reading / loved / read {title}" rows from Hardcover's similar-books list (author's books until the server is deployed), "More {trope or genre}" rows from the themes of the books you read and are reading, each book once on the page, and none from a series already on your shelves (that's Next in your series). Server: Hardcover genres saved on books (`cached_tags`), a `subject` search field (Hardcover, Open Library, Google Books) and a `catalogSimilar` callable, cached 7 days. (2) "Something went wrong" when opening books: root cause found and fixed (TD-66, App Check on hand-installed release builds), with clear messages for every known catalog failure.
- **Files created:** app `lib/features/discover/domain/discover_taste.dart`, `lib/features/catalog/presentation/catalog_error.dart`; tests `test/features/discover/discover_taste_test.dart`, `discover_screen_test.dart`, `test/features/catalog/catalog_error_test.dart`.
- **Files modified:** app `bootstrap.dart`, `catalog_models.dart` (`SearchField.subject`, `SimilarBooks`), `catalog_repository.dart`, `catalog_repository_impl.dart` (`similar`, `keep`, release error-code log), `discover_providers.dart`, `discover_screen.dart`, `book_detail_screen.dart`, `author_screen.dart`, `series_screen.dart`, `scan_screen.dart`, `app_en.arb` (5 strings added, `discoverBecauseYouLike` removed), `test/helpers/fake_catalog.dart`. Functions `types.ts`, `providers/BookMetadataProvider.ts`, `providers/hardcover.ts`, `providers/openLibrary.ts`, `providers/googleBooks.ts`, `orchestrator.ts`, `service.ts`, `callables.ts`, `index.ts`, tests `providers.test.ts`, `service.test.ts`. TD-65, TD-66. No dependencies added or removed.
- **Tests:** `flutter analyze` no issues; `dart format --set-exit-if-changed` clean; `flutter test` 780 passed, 24 skipped. Functions: typecheck, lint, prettier clean; `npm test` 14 files, 201 passed. Rules and integration tests not run (need the Firestore emulator; Firebase CLI not installed).
- **Phone:** reproduced the error on the Samsung (release build, Love, Theoretically from Discover); the same book opened in a debug build. Installed the release with `APP_CHECK_DEBUG=true`: Discover shows "Because you're reading …" rows (author fallback) and the book opens. Not yet seen: the build running past the expiry of the App Check token left by the debug run.
- **Warnings:** similar-books rows, trope rows and Hardcover genres needed the functions deploy (done, see below). Genres are saved on a book when it is next added or its catalog copy refreshes (30 days), so older library entries gain them slowly. `subject` search on Hardcover follows the public docs, not tried live. Before a Play Store release, the app signing key must be registered for Play Integrity in App Check, or store installs hit the same refusal. The debug token on the phone should be revoked when testing ends.
- **Functions deployed 2026-12-04 with your approval** ("Yes, deploy"): `firebase deploy --only functions --project chapter-reads-prod --non-interactive` (firebase-tools 15.38.1 via npx), from this branch's uncommitted working tree. All 24 functions updated or created in asia-south1; new: `catalogSimilar`, `catalogGetCovers` (never deployed before), `adminUpsertWork`, `adminMergeWorks`, `adminListReports`, `adminResolveReport`, `adminStats`, `reportCatalogIssue`. Rules and indexes NOT deployed, so admin and Report a problem may still fail on queries that need them. Production functions are now ahead of `main` until this branch is merged. On the Samsung afterwards: similar-books rows are real (Two Can Play → B.K. Borison, Cara Bastone; A Court of Frost and Starlight → From Blood and Ash), trope/genre rows appear ("More Romance", "More Loveable Characters", "More Character driven"), books open. One `catalogSimilar` call answered `unauthenticated` once, at the moment the app moved to its debug App Check token; it worked on the next start. Broad Hardcover tags ("Character driven") bring in classics such as Hamlet: worth tuning.
- **Series to start (2026-12-05, your request, COMPLETED WITH WARNINGS):** replaces the "Start a series" book row. A section of series themselves: up to 5 series among the books like yours that you have no book of, one card each (tinted so it stands out, taller than the book rows): book 1's cover large with the next two fanned behind, series name, author, then "N books · Start with {book 1}"; tapping opens the series page. Each costs two catalog calls (the book, then its series), cached. Files: `discover_screen.dart` (`_SeriesRow`, `_SeriesCard`), `discover_providers.dart`, `app_en.arb` (3 strings in, 1 out), `discover_screen_test.dart`. Discover and accessibility tests 144 passed (contrast on the tinted card included); full `flutter test` 782 passed, 24 skipped; analyze and format clean. Installed on the Samsung (phone screen was off, so not yet seen).
- **Series to start, refined (2026-12-05, your requests, COMPLETED):** moved to the top of Discover, right under search (a placeholder holds its place while the books like yours load, so the page doesn't jump). The card reads "Start with {book 1} · N books", and its covers now fan across the whole card width instead of leaving a gap on the right. Seen on the Samsung.
- **"The book catalog didn't accept this copy" on the Samsung (2026-12-05, COMPLETED):** the copy installed at 14:02 was asking Play Integrity for App Check tokens (device log: `PlayCore … requestIntegrityToken`, then `403 App attestation failed` and `Too many attempts`; server: `AppCheck token was rejected`, auth valid), so every catalog call failed. Play Integrity can't vouch for a hand-installed APK. The build command did pass `APP_CHECK_DEBUG=true`, and a verbose rebuild confirmed Gradle receives it; why that one APK came out without the debug provider is not known (suspected stale build output). A fresh build uses the debug provider and the catalog works again. Guard added: `bootstrap.dart` now logs `chapter.appcheck: debug provider` or `play integrity provider` at startup (the name only, never the token), and hand installs are checked against that line. No code change to App Check itself; no deploy. Full `flutter test` passed; analyze and format clean.
- **Codex review, CI and admin layout fixes on PR #19 (2026-12-05, COMPLETED):**
  - **Discover:** when the similar-books list is empty, or holds nothing new, the "Because you…" row now falls back to that author's books. Before, only a failed request did. One test was added and the "More from" test was adjusted.
  - **Provider failures metric:** search and trending answers marked `degraded` now count toward the admin page's provider failures.
  - **Merges:** when two books are merged, corrections on the duplicate that filled a gap in the kept book now move to the kept book's override, so a later provider refresh can't drop them. One test was added.
  - **CI flake:** the "series to start" test lets the image cache's 10-second cleanup timer fire before it ends. CI had failed it with `!timersPending`. The Android CI failure was a Gradle network download error, not caused by the code.
  - **Admin "At a glance":** the tiles fill the width, two to a row (three on wide screens), and a short last row stretches across. The loading skeleton is now the same tiles with placeholder bars, not a two-card strip. Checked on the Samsung.
  - **Checks:** functions prettier, eslint and tsc are clean, 204 unit tests and 80 rules tests passed. App `flutter test` result below.
- **Sonar fixes on PR #19 (2026-12-05, COMPLETED):** all 8 SonarCloud issues are fixed. (1–2) Removed the needless `?? {}` before spreads in `set-admin.mjs` and `combineOverrides`. (3–4) The nested ternary in `AdminService.overrideOf` became an if plus an optional chain. (5) `shortBlurb` trims trailing punctuation with a loop instead of a regex that can backtrack. (6) A test uses `toHaveLength`. (7–8) Two new rules tests now `expect` the errors that `assertFails` returns. Behaviour is unchanged. Checks: prettier, eslint and tsc are clean; functions unit tests 203 passed; rules tests on the emulator 80 passed.
- **PR opened (2026-12-05):** on your instruction ("Create a PR", scope "Everything"), all of this branch's work (105 files) was staged by name, committed as `0db5191` and pushed to `origin/claude/book-app-features-roadmap-778c05`. It opened as [MatrimPathak/chapter#19](https://github.com/MatrimPathak/chapter/pull/19) against `main`. Not merged. This note is written after the commit, so it is not in the PR yet.
- **Choose what to export, and save it (2026-12-05, COMPLETED):** "Export my data" in Profile now opens a new **Export my data** page (`/export`, `export_screen.dart`). It lists Full backup (JSON), Library, Reading sessions and Notes and highlights (CSV), each with a checkbox, an icon and what it holds. All four start ticked. **Save to device** saves each chosen file through Android's system save dialog (`FilePicker.saveFile`, one dialog per file, stops if the reader backs out) and then shows "Saved N files". **Share** sends the chosen files to the share sheet as before. With nothing ticked, both buttons are off and the page says to choose one. Code changes: `DataExporter.build([kinds])` builds only the chosen files, and each `ExportFile` carries an `ExportKind` (with its mime type). `ExportSharer` gained `save(file)`. `AccountActions.exportData` was replaced by `buildExport`, `shareExport` and `saveExport`. Profile's row now opens the page, with the subtitle "Choose the files, then save or share them. Works offline.". 15 new strings. No new dependencies (file_picker was already used for imports). Tests: an exporter test for chosen kinds, plus three widget tests that replace the old share test (the page lists files and nothing is made until asked, save only the chosen files with backing out not counted as an error, share the chosen files with failure shown). Checked on the Samsung: the page shows; saving only Library opened the Downloads save dialog with the name filled in; "Saved 1 file" appeared; the CSV is in Download with the right header and rows (the test copy was deleted afterwards). Analyze and format clean; full `flutter test`: 786 passed, 24 skipped.
- **Series details straight away, and your covers everywhere (2026-12-05, your requests, COMPLETED):** the app's saved series now carry a version in their cache key (`series:v2:<id>`, `CatalogRepositoryImpl.seriesCacheVersion`), so copies saved before the deploy no longer hide the new details. Catalog screens now show the reader's own cover for any book in their library (the one they chose, or their edition's): search results and trending, author pages, every Discover row and the Series to start cards, and the series page header and book cards (`watchLibraryCovers` and `coverOf` in `library_providers.dart`). Book pages, Home, the library and series progress already did. Files: `catalog_repository_impl.dart`, `library_providers.dart`, `search_screen.dart`, `author_screen.dart`, `discover_screen.dart`, `series_screen.dart`, `discover_screen_test.dart` (reader's cover on the card and the series page). Full `flutter test` 783 passed, 24 skipped; analyze and format clean. Seen on the Samsung: Six of Crows shows the reader's Orion edition cover in search and on its series page, with ratings and overviews.
- **Functions deployed for the detailed series page (2026-12-05, approved: "Yes, deploy"):** `firebase deploy --only functions` to chapter-reads-prod, all 24 functions updated, no errors. Seen on the Samsung on a series not yet cached (The Mistborn Saga): average rating pill, About the series, and each book's year · pages · rating with a 3-line overview. Series the app loaded before the deploy (anything in the library, and the Series to start cards) keep the old copy for up to 12 hours (the app's series cache). Known data gap: the series description comes from Hardcover as is, and some are wrong (Mistborn's describes a tabletop game); Complete/Ongoing and total pages only show when Hardcover knows them for every book.
- **Discover and series page layout tweaks (2026-12-05, your requests, COMPLETED):** the wishlist is back first on Discover, with Series to start right under it; the series card shows "Start with {book 1}" and the book count on separate lines; the series page's header covers now fan across the whole card width (a single cover sits centred). Full `flutter test` 783 passed, 24 skipped; analyze and format clean; installed and seen on the Samsung.
- **Detailed series page (2026-12-05, your request, COMPLETED WITH WARNINGS: needs a functions deploy):** `series_screen.dart` redesigned. Header: fanned covers, name, "by {author}", fact pills (books, Complete/Ongoing, years out, total pages when every book's is known, readers' average rating weighted by rating counts). Your progress: not started gives "Start with {book 1}"; otherwise read count, progress bar and "Keep reading"/"Continue with" the next book (or "all read"/"caught up"). An expandable About. Reading order as detailed cards (cover, Book #, title, year · pages · ★, 3-line blurb, your status, "Coming {year}"), each opening its book page; novellas and extras in their own section. Server: Hardcover series query now returns `is_completed`, `author`, and per book pages, rating, ratings count and a 400-character blurb (`SERIES_ENTRIES_VERSION` 3 so old cached series refresh); client models `WorkSummary.rating/ratingsCount/description`, `CatalogSeries.isCompleted/author`. Files: `functions/src/catalog/{types,service}.ts`, `providers/hardcover.ts` (+ tests), `catalog_models.dart` (+ generated), `series_screen.dart`, `discover_screen.dart`, `app_en.arb` (17 strings), `discovery_flow_test.dart` (series test rewritten, details test added), `discover_screen_test.dart` (order check). Functions `npm test` 203 passed; app full `flutter test` 783 passed, 24 skipped; analyze and format clean. Installed and seen on the Samsung: until the functions are deployed production sends no pages, ratings, blurbs, Complete/Ongoing or series description, and the page leaves those out cleanly.
- **Rules and indexes deployed 2026-12-04 with your approval** ("Yes, deploy them"): `firebase deploy --only firestore:rules,firestore:indexes --project chapter-reads-prod --non-interactive`, from this branch's working tree, after the emulator run: rules 80 passed, integration 16 passed (`firebase emulators:exec` via npx). Changes over `main`: `storeCountry` allowed in preferences (two capital letters), admin collections closed to clients, new indexes for admin queries. The admin claim is NOT set: run `functions/scripts/set-admin.mjs` yourself (needs `gcloud auth application-default login`).
- **More rows (your request after the deploy, COMPLETED WITH WARNINGS):** Discover now builds on up to 4 of your books (was 3) and 3 tropes or genres (was 2); adds "Start a series: {name}", the whole series (main books, reading order, View all to the series page) of the first series among the books like yours that you have no book of; and "More from {author}" for your two highest-rated authors. Files: `discover_screen.dart`, `discover_providers.dart` (`discoverSeriesProvider`: book, then its series, 2 catalog calls), `app_en.arb` (2 strings), `discover_screen_test.dart` (2 tests). `flutter analyze` clean, format clean, `flutter test` 782 passed, 24 skipped. On the Samsung: Start a series showed Blood and Ash (#1–#3), More Romance / Character driven / Diverse Characters, More from J.K. Rowling; no catalog errors in the log. Warning: broad Hardcover tags ("Character driven", "Diverse Characters") bring in classics like Hamlet and Animal Farm.
- **Git:** all changes unstaged on `claude/book-app-features-roadmap-778c05`. Git publishing authorization: NOT GRANTED.

### 2026-12-04 — Discover, wishlist and admin (COMPLETED WITH WARNINGS)

- **Built:** (1) Scan and ISBN search say "In your library · <status>"; for a book already in the library the scan sheet offers only View book (plus Scan again). (2) Recommended for you shows up to 5 picks as a swipeable row, rotated daily (TD-62); after the phone install you asked for Continue your series to match, so it is now the same swipeable row (shared `HomeCardRow`), with up to 5 series instead of 3. Later the same day, at your request: Continue your series only offers series with at least one book read; Recommended for you can now offer a later book in a series once the book before it is read (by series id, else name); Home's goals are the same swipeable row (up to 5 current goals); and loading shows skeletons app-wide (see TD-63). Fixed after your phone report that books wouldn't open ("Something went wrong"): see TD-64. (3) Continue Reading on Home has the book's cover, blurred and washed, behind it. (4) Goals moved to just above This week. (5) Space below the Library filter pills. (6) Series number as a `#N` cover badge and "Series #N" text in lists and search (2.5 kept). (7) Wishlist (want to buy, TD-59) with a Buy sheet of store search links by country (TD-60), "I bought it" to move it into the library as owned, a Wishlist screen and a Bookstore country setting; the old ⋮-menu wishlist item was removed in favour of the visible section. (8) Discover tab replaces Shelves; Shelves is a Books / Shelves segment in Library (TD-3). (9) Admin, for accounts with the `admin` claim: stats, add a book, edit any catalog book, merge duplicates, reported-issues queue; every reader can report a problem from a book page. Server side: `adminUpsertWork`, `adminMergeWorks`, `adminListReports`, `adminResolveReport`, `adminStats`, `reportCatalogIssue` callables, overrides that survive provider refreshes (TD-61), daily stats counters, and `functions/scripts/set-admin.mjs`.
- **Files created:** app `lib/features/admin/{data/admin_repository.dart, domain/admin_models.dart, presentation/admin_providers.dart, presentation/admin_screens.dart}`, `lib/features/discover/presentation/{discover_providers.dart, discover_screen.dart}`, `lib/features/wishlist/{domain/bookstores.dart, presentation/wishlist_providers.dart, presentation/wishlist_widgets.dart}`, `lib/features/library/domain/series_number.dart`; tests `test/features/wishlist/bookstores_test.dart`, `test/features/library/series_number_test.dart`. Functions `src/admin/{callables.ts, service.ts, overrides.ts, firestoreStore.ts, memoryStore.ts, service.test.ts, overrides.test.ts}`, `scripts/set-admin.mjs`.
- **Files modified:** router (`app_router.dart`, `routes.dart`, `scaffold_with_nav.dart`), `book_card.dart`, auth repository (+ `isAdmin`), `book_detail_screen.dart`, home (`recommendation.dart`, `home_screen.dart`, `recommendation_section.dart`, `continue_series_section.dart`, `home_book_card.dart`), library (`lww_library_repository.dart`, `library_models.dart`, `library_repository.dart`, `library_screen.dart`, `library_sheets.dart`), profile (`lww_profile_repository.dart`, `profile_repository.dart`, `user_preferences.dart`, `profile_screen.dart`), `scan_screen.dart`, `search_screen.dart`, `shelves_screen.dart`, `app_en.arb`; tests (accessibility, home sections, recommendation, library flow, library repository, scan flow, shelves flow, warning fixes, fake auth); `firebase.json`, `firestore.indexes.json`, `firestore.rules`; functions `eslint.config.mjs`, `catalog/{callables,firestoreStore,service,service.test,store,types}.ts`, `index.ts`, `test/rules/firestore.rules.test.ts`. Docs `docs/02` §6, `docs/03` §2.1 and §12, TD-3, TD-59–62. No files deleted; no dependencies added or removed.
- **Tests:** `flutter analyze` no issues; `dart format --set-exit-if-changed` clean; `flutter test` 765 passed, 24 skipped (final full run, after every change listed here). Functions: typecheck, lint and prettier clean; `vitest` 14 files, 194 tests passed. Rules tests (`storeCountry`, admin collections closed) **not run**: the Firebase CLI isn't installed here.
- **Phone:** release builds installed in place on your Samsung several times. After your report that books showed "Something went wrong", a debug and then a release build opened Throne of Glass, House of Earth and Blood and A Court of Silver Flames normally; the final build with the cache fix is installed. Your check pending.
- **Warnings:** admin and Report a problem need the functions, rules and index deploy (not done, not authorized) and the claim set on your account; Bookswagon and Crossword search URL patterns unverified; a merged duplicate stays in the libraries of readers who already had it; the blurred backdrop with a real cover is checked only on the phone (tests can't load cover images); Discover "Because you like" and Trending spend catalog searches (cached 24 h).
- **Next:** your phone check; deploy functions, rules and indexes and run `set-admin.mjs` once approved.
- **Git:** all changes unstaged on `claude/book-app-features-roadmap-778c05`. Git publishing authorization: NOT GRANTED.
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
| Chronicle docs | 00 Master brief `DOC-90691931` (Chronicle only) · 01 `DOC-36659258` · 02 `DOC-95881978` · 03 `DOC-64935784` · 04 `DOC-94477985` · 05 `DOC-12011711` · 06 `DOC-64928677` · 07 Project Status `DOC-70718024` · 08 Phase 2 report `DOC-23098336` · 09 Phase 3 report `DOC-64497171` · 10 Phase 4 report `DOC-52039370` · 11 Phase 5 report `DOC-22015742` · 12 Phase 6 report `DOC-11433631` · 13 Phase 7 report `DOC-81505952` · 14 Phase 8 report `DOC-41775005` · 15 Issues & Bugs Register `DOC-15970246` · 54 Home screen widgets HW1–HW3 report `DOC-50581526` |
| Home screen widgets (Sprint 22 `SPR-50045930`, epic `EPIC-24827557`) | HW1 `US-77813727` · HW2 `US-98515680`, `US-42544243` · HW3 `US-18376456` (UNDER_REVIEW) · HW4 `US-55919556` (UNDER_REVIEW) · HW5 `US-86197147` · HW6 `US-27074202` (backlog) |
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
