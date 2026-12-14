# 10 — Home screen widgets

_Status: **HW1 (foundation), HW2 (Android Continue reading) and HW3 (Android Shelf) COMPLETED, in review**; **HW4 (Android in place and live timer) COMPLETED WITH WARNINGS, in review**; HW5–HW6 PLANNED (2026-12-13); **HW7 (Android Goals widgets) COMPLETED WITH WARNINGS, in review** (2026-12-13, §11). Records in `PROJECT_STATUS.md` ("Home screen widgets plan", "HW1", "HW2", "HW3", "HW4", "HW7 plan"). §2 and §4 describe the Android widgets as built; they replaced the first plan after your design review (§1.2)._

Chapter on the home screen: the book you're reading, one tap to start a session, the session's timer while it runs, and your shelves. The widgets follow the product's tone (docs/01): calm, private and honest. They have no streak pressure and make no guesses.

## 1. What we're building

| Widget | Sizes | Platforms | What it does |
|---|---|---|---|
| **Continue reading** | 5x1 and taller | Android (built), iOS | Your books in progress as a list of rows (cover, title, progress, ▶). 5x1 is the book you're reading on its own. During a session the live timer heads it, and is all of it at 5x1 (HW4). |
| **Continue reading card** | 5x3, 5x4 | Android (built), iOS | Home's Continue reading as Home shows it: the featured card (Read, Update, editions) and Also reading under it. |
| **Live session timer** | (a state of Continue reading S/M) · iOS Live Activity | Android, iOS | A countdown with Pause/Resume and Stop, all in place. On iOS the timer is a Live Activity (lock screen and Dynamic Island) as well as the widget state. |
| **Shelf** | 5x1 and taller | Android (built), iOS | One shelf you choose per widget (Favourites or any shelf you made): its name, count and a row of covers. Taller widgets add your other shelves below it. A cover opens its book. |
| **Reading goal** | 2x2 | Android (HW7), iOS (HW5) | One goal you choose per widget, as a progress ring with "x of y" and its period or streak (§11). |
| **Reading goals** | 4x2 and taller | Android (HW7), iOS (HW5) | Your active goals as a list, each with a bar, daily goals first, as on Home (§11). |

### 1.1 Decisions you made (2026-12-13)

| # | Question | Your answer |
|---|---|---|
| Q1 | Scope | All of it: Continue reading and the live timer, on Android and iOS, with the iOS timer also as a Live Activity |
| Q2 | Which book, when several are in progress | Rotate through them |
| Q3 | Buttons | Act in place (no app opening for the timer) |
| Q4 | Nothing in progress / signed out | A calm "Pick your next book" card |
| Q5 | Start from the widget | Your default timer length; Do Not Disturb on if your last session used it and access is still granted |
| Q6 | Stop from the widget | Ends in place. The session waits, ended but unsaved, and the summary opens the next time Chapter opens (existing recovery) |
| Q7 | Pause and Resume | Yes: Pause/Resume and Stop |
| Q8 | How to rotate | Swipeable stack (Android `StackView`). iOS widgets can't swipe, so iOS uses ‹ › buttons (iOS 17+) |
| Q9 | Large Continue reading | Mirrors Home's Continue reading card, as a native layout with the same design (not a picture of the Flutter card) |
| Q10 | Large extras | Swipeable stack of large cards; the per-edition list; an "Also reading" row. The large size does **not** turn into the timer |
| Q11 | Shelves | A Shelf widget for Favourites and your own shelves |

### 1.2 Decisions from the design review (2026-12-13, HW2/HW3)

These replace Q2, Q8, Q9 and Q10 for Android, and §2 and §4 below are written to them.

| # | Your answer |
|---|---|
| D1 | Continue reading follows mockup **C** (rows with a cover, title, meta, bar and round play button), then the 5x1 row everywhere: at every size the rows look like the one-row widget, straight on the card, no inner boxes and no header. |
| D2 | **No swipeable stack.** The first "Now reading" stack was removed; a list (Continue reading) and a single card (Continue reading card) replace it. |
| D3 | A separate **Continue reading card** widget mirrors Home's Continue reading: the featured card part for part, and Also reading under it. |
| D4 | **Neutral colours** for every widget (Chapter's own paper, card and accent), not the first cover's colours. |
| D5 | Continue reading order: the book you're reading (Home's featured book) first, then the rest **most read first**. |
| D6 | The Shelf follows mockup **A** (shelf icon, name, count, "View shelf ›", covers with "#n" series numbers). 4 covers across at full width; taller widgets show **more shelves**, not more rows of one shelf; shelves start at the top. |
| D7 | The card widget is placed at **5x3** (the card alone, its cover larger) and stretches to **5x4** (Also reading appears). Covers never grow past their 5x4 size. |
| D8 | Also reading stays a row of covers; it does not scroll (widgets can't scroll sideways). |

## 2. Continue reading

### 2.1 Content and order

- **Books:** the snapshot's list, which is Home's Continue reading (`continueReading(shelf)`, at most 10). The **Continue reading** widget shows Home's featured book first and the rest most read first (D5, `ContinueReadingService`); the card widget keeps Home's order for Also reading.
- **Each row shows** (`widget_row.xml`): the cover (2:3, or square for an audiobook's own art), title, the meta line (`progressLabel`, else the author), the progress bar, and a round ▶ that starts a session for that book in place (HW4; hidden during a session). A tap elsewhere opens the book.
- **Colours:** Chapter's neutral widget colours (`WidgetPalette.BASE`), light and dark (D4).

### 2.2 Sizes (Android, as built)

| Widget | Size | Layout |
|---|---|---|
| Continue reading | **5x1** (placed) | The first book only, laid straight on the card: cover the card's full height, title, meta, bar, ▶. Not a list, so it doesn't scroll. |
| | **taller** | A list of the same rows. Rows are sized so a whole number of them fills the height (about one 5x1 row each); the rest scroll. |
| Continue reading card | **5x3** (placed) | Home's featured card alone; its cover grows to fill the height. |
| | **5x4** | The card at Home's size (96 dp cover) and Also reading under it. |
| | **taller** (One UI ignores `maxResizeHeight`) | Also reading gets up to 3 rows at the 5x4 cover size, only as many as there are books. Covers never grow. |

### 2.3 Continue reading card: mirrors Home's

A native rebuild of `ContinueReadingCard` (`book_card.dart`) as Home shows it (`HomeCardWidget`, `widget_home_card.xml`):

- **Left column (96 dp):** the cover with its series badge; **Read** (filled, ▶) and **Update** (secondary) under it, each as wide as the cover.
- **Right column:** title (2 lines), author, the 6 dp progress bar, the meta line with "≈ Approximate" when the position is approximate, and, when you read more than one edition, **Editions** with a row each (name, percent, bar), as `EditionProgressList`.
- **Also reading:** the other books' covers (with series numbers), as many as fit across; each opens its book. Hidden with one book or at 5x3.
- **Colours:** neutral (D4), not `CoverThemed`. The app still makes each cover's colours and blurred backdrop (`artKeys`), used by nothing at the moment; kept for iOS and in case you want cover colours back.
- **Fonts:** RemoteViews can't use the app's font files, so text uses the system serif and sans. Covers on the shelf and in Also reading are drawn as bitmaps with the app's own fonts for the "#n" badges.
- **During a session (HW4):** the card doesn't turn into the timer (Q10). Without a session Read starts one in place; during one it opens the session screen.

### 2.4 Empty and signed-out states

- **Nothing in progress:** "Pick your next book" with one button that opens Library (Want to read). No nagging copy.
- **Signed out:** the same card, and the button opens Chapter (the sign-in screen). **On sign-out and account deletion the snapshot and every saved cover are deleted**, so no titles stay on the home screen.

## 3. Live session timer

### 3.1 States (Continue reading, HW4)

| Session state | Shows | Buttons |
|---|---|---|
| Running | Cover · title · countdown (native, ticks without updates) · "Reading now" | **Pause** · **Stop** |
| Paused | Cover · "Paused · 12:30 left" (static) | **Resume** · **Stop** |
| Ended, unsaved | Cover · "Session ended · Save it in Chapter" | Tap opens the summary (`/session`) |

- **Android:** `Chronometer` with `setCountDown(true)` and a base derived from `SessionClock.plannedEndAt` (the time is always derived from timestamps, as TD-29 and docs/05 §2.7 require; the widget never counts by itself). It is wrapped in RemoteViews (Glance has no Chronometer; see §6.2).
- **iOS:** `Text(timerInterval:)` in the widget, plus the Live Activity (§3.3).
- **Running out:** at the planned end the existing scheduled "session complete" notification fires as today. The widget switches to "Session ended" via a refresh scheduled at `plannedEndAt` (Android `AlarmManager` inexact, iOS timeline entry). As built, Android's `Chronometer` keeps counting below 0:00 until that (inexact) refresh arrives; Chapter has no exact-alarm permission. The widget draws any running session past its end as ended.

### 3.2 Actions in place

All of these run Chapter's own `SessionService` in a **background Dart entry point** (the `home_widget` interactivity callback). They write the `active_sessions` row first, exactly as the app does, so crash recovery, DND restore and notifications all keep working unchanged:

| Button | Calls | Then |
|---|---|---|
| ▶ / Read | `SessionService.start(workId, planned: defaultTimerMin)`; then `enableFocus` if `lastSessionUsedFocus` and access is `granted` (silently skipped otherwise) | The ongoing notification appears (existing). The widget shows Running |
| Pause / Resume | `pause` / `resume` | Notification updated (existing) |
| Stop | `end` | The session is ended but unsaved. The summary opens on the next launch through the existing `load()` recovery |

- **Remembered choice:** the local, per-device flag `last_session_used_focus` (`lastSessionUsedFocusFlag`, in `sync_meta`, not synced or exported). It is set when Do Not Disturb turns on for a session, and cleared when it's turned off or a session starts from the Read screen with it off. Per device because Do Not Disturb access is, and so no rules change is needed (built in HW1).
- **Already a session running:** starting from the widget is refused. The widget should never offer it (§2.3), but a stale widget can still send it, and then it just refreshes.
- **The app is open when the widget acts:** the foreground app must notice. The background callback tells the main isolate through `home_widget`'s update channel; the session controller re-reads the store (it already does at launch and on resume). Acceptance: AC-T4.

### 3.3 iOS Live Activity

- **Starts** whenever a session starts (from the app or the widget), on iOS 16.1+ when the reader allows Live Activities. **Updates** on pause and resume. **Ends** on Stop or Save, and at the planned end with a final "Session complete" state, dismissed after 15 minutes.
- **Lock screen:** cover, title, countdown (`Text(timerInterval:)`), Pause/Resume and Stop (`LiveActivityIntent`, iOS 17+; on 16.x a tap opens the app). **Dynamic Island:** compact countdown; expanded = lock screen layout.
- **Local only:** no push token and no server, so nothing leaves the phone. It's driven through a new `SessionSurface` port (§4.3) next to the existing `SessionNotifications`.
- **Privacy note:** the lock screen shows the book's title. A setting **"Show book title on lock screen"** (default on) hides it behind "Reading session".

## 4. Shelf widget

### 4.1 Content

- **Which shelf:** chosen when you place the widget (`ShelfWidgetConfigureActivity`, a small native list of your shelves from the snapshot), and changeable later on Android 12+ (reconfigurable). The choices are **Favourites** and every shelf you made. The choice is kept per widget in Chapter's own preferences and removed with the widget.
- **Order:** the shelf's own order in the app.
- **Header (design A):** shelf icon, name, book count, "View shelf ›"; a tap opens that shelf (`/shelf/:id`).
- **Covers:** drawn whole at 2:3 with rounded corners and the "#n" series number (`WidgetDraw.shelfCover`); a tap opens the book.
- **Colours:** neutral (D4).

### 4.2 Sizes (Android, as built: `ShelfWidget.layout`)

- **Across:** 4 covers at full width, 3 below 280 dp, 2 below 200 dp.
- **Down:** the chosen shelf first, then your other shelves with books (Favourites, then yours), each with its own header and one row of covers, up to 6. When one more shelf almost fits, the covers shrink (to no less than 60 %) to make room, and more covers then fit across. Shelves start at the top; what's left is under the last shelf.
- **Limit:** with every shelf you have showing, extra height stays empty.

### 4.3 States

- **Empty shelf:** "No books on this shelf yet".
- **Shelf deleted:** "This shelf was removed: tap to choose another" (opens the picker). It never silently switches shelf.
- **Not chosen yet:** "Choose a shelf", which opens the picker.
- **Signed out:** as §2.4. Its covers are deleted on sign-out too.
- **No actions in place:** a shelf widget only opens things.

## 5. Data and architecture

### 5.1 Snapshot, not database

Widgets never open Drift or call Firebase. The app writes a small **widget snapshot** (JSON plus cover files) to shared storage, and the native widgets only read it:

- **Android:** `home_widget` SharedPreferences, with covers in app-private files (`files/widget/`) served to RemoteViews by `Uri` via a `FileProvider`.
- **iOS:** an App Group container (`group.com.chapterreads.chapter`): UserDefaults for JSON, files for covers.

The contents are titles, authors, progress numbers and labels already localised, palette colours, cover file names, shelf names, the active session's clock fields, and `defaultTimerMin`. **No user id, email, notes or tokens.**

- **Covers:** downscaled to the size shown (about 300 px tall), plus the pre-rendered blurred backdrop for the featured card (light and dark). Files no longer referenced are deleted on each write.
- **Cap:** 10 continue-reading books, and 12 covers per shelf. **Every shelf stays in the snapshot** (HW3): a newly placed Shelf widget shows its covers at once, and taller Shelf widgets show your other shelves.
- **Cover art:** for the reading covers and each shelf's first cover the app also stores the cover's colours (light and dark) and a small blurred backdrop (`artKeys`). The widgets are neutral now (D4), so these aren't shown on Android.

### 5.2 When the snapshot is written

A `WidgetSnapshotPublisher` (application layer) watches the same Riverpod providers Home uses (shelf items, edition progress, shelves and shelf books, preferences, the active session). It writes a debounced snapshot (500 ms) and asks the platform to refresh. It runs while the app is alive. After a background action, the background entry point writes the session part itself.

**Known limitation:** changes synced from another device while Chapter is closed reach the widget the next time Chapter opens. Periodic background sync is out of scope (open question O4).

### 5.3 Layers

```
features/home_widget/                       (HW1, built)
  domain/       widget_snapshot.dart        WidgetSnapshot and parts, toJson, coverKeyFor
  application/  widget_snapshot_builder.dart  pure: shelf items + session + shelves → snapshot
                widget_snapshot_publisher.dart  debounce, diff, covers first, serial writes
                widget_ports.dart           WidgetSnapshotStore, CoverLoader, WidgetLinkSource
                widget_link.dart            chapter:// links
                home_widget_providers.dart  providers; homeWidgetSyncProvider (the app root listens)
  data/         home_widget_store.dart      home_widget storage, HTTP cover loader, link source
  presentation/ widget_link_listener.dart   opens links in the signed-in shell
  later:        backdrop render (HW2); HW4: application/widget_actions.dart (WidgetAction, runWidgetAction), data/widget_background.dart (entry point)
features/reading/domain/session_ports.dart
  + SessionSurface port (HW4/HW6): started/paused/resumed/ended → Live Activity and widget refresh
```

Plain immutable classes rather than Freezed: the snapshot only goes out as JSON, so there is nothing to generate. Only Android has a store and link source so far; iOS gets them with its App Group in HW5.

`SessionService` calls `SessionSurface` beside `SessionNotifications` in `_arm` and `_afterEnd`. These calls are best-effort, exactly as notifications are (`_quietly`).

### 5.4 Deep links

The links are `chapter://book/<workId>`, `chapter://shelf/<id>`, `chapter://session`, `chapter://library`, `chapter://progress/<workId>` (Home with the Update progress sheet over it) and `chapter://read/<workId>` (starts the session timer for that book, HW2; acting in place comes in HW4), built and parsed by `WidgetLink` (`application/widget_link.dart`). They open GoRouter's existing routes; anything else opens Home. They are handled in the signed-in shell (`WidgetLinkListener`), so a link waits for sign-in.

**Flutter's own deep linking is off on Android** (`flutter_deeplinking_enabled` false in the manifest). With it on, Flutter also handed each widget's `chapter://` link to the router, which has no such page and showed "Page Not Found" on every widget tap. Chapter has no other links into the app. iOS gets the same setting in HW5.

## 6. Platform work

### 6.1 Dependencies

- **`home_widget`** (pub.dev): needs **your approval**. It's the standard Flutter bridge for widget data, refresh, Android interactivity callbacks (background Dart) and iOS App Group access.
- **No package for the Live Activity:** it's a small Swift `ActivityKit` wrapper behind our own method channel, to avoid a second dependency.

### 6.2 Android

- **Classic RemoteViews XML, not Glance:** the Continue reading list needs a `RemoteViewsService` collection adapter, and `Chronometer` only exists as a RemoteView. One `AppWidgetProvider` per widget (`ContinueReadingWidget`, `HomeCardWidget`, `ShelfWidget`); each reads its size from the widget options and redraws on resize (`onAppWidgetOptionsChanged`). Sizes and padding are set with `setViewLayoutWidth/Height` on Android 12+; older versions get the layout's fixed sizes.
- **Samsung One UI draws widgets smaller than it reports** (HW7): the size options give the cell (233 dp tall at 4x2 on the S23), and the widget is drawn at `hsResizeRatio` of it (0.83, about 193 dp). The Goals widgets apply that ratio; the earlier widgets don't yet.
- **Samsung One UI:** the launcher places a widget by its `minWidth`/`minHeight`, not `targetCellWidth/Height` (300x290 dp came out 5x4, 380x200 dp is 5x3), and ignores `maxResizeHeight`. The layouts therefore never depend on the maximum: bigger means more books or shelves, not bigger covers.
- **Fonts:** RemoteViews can't use app font files, so widget text uses the system serif and sans; bitmaps the widget draws itself (shelf covers, monograms) use the app's Newsreader and Plus Jakarta Sans (`res/font`).
- **Size limit:** each update stays well under Android's 1 MB transaction limit: covers are downsampled, and all of a Shelf widget's covers share about 150 k pixels.
- **Background actions:** `home_widget`'s interactivity `BroadcastReceiver` starts a headless Flutter engine. **Platform channels in that engine:** `FocusModeChannel` (DND) is registered in `MainActivity` today. It must also be registered for the background engine (a `FlutterEngine` plugin registrant hook), or DND from the widget can't work.
- **SQLite from two engines in one process:** the background engine opens the same Drift database file. WAL mode and short transactions are needed, and AC-T5 tests a widget action while the app is open.

### 6.3 iOS

- **New targets:** `ChapterWidgets` (WidgetKit extension: the widgets and the Live Activity UI), plus the App Group entitlement on Runner and the extension. The deployment target stays 15.0. Interactivity needs iOS 17, and Live Activities need 16.1; older versions show a read-only widget that opens the app.
- **Intents:** `StartSessionIntent`, `PauseIntent`, `ResumeIntent`, `StopIntent` as `LiveActivityIntent`s, which run in the **app's process**, so the background Dart engine and Drift live where they do today. `NextBookIntent` / `PreviousBookIntent` only change an index in App Group defaults.
- **W22 still applies:** Chapter's iOS code has never been compiled outside CI and never run on a device. iOS acceptance is "builds in CI"; device behaviour stays **untested** until you have a Mac with an iPhone or simulator run. Expect COMPLETED WITH WARNINGS.

## 7. Sub-phases

Each sub-phase gets its own pre-phase record, verification and post-phase record (phase guard). All changes stay unstaged until you approve publishing.

| # | Sub-phase | Delivers | Depends on |
|---|---|---|---|
| **HW1** | Foundation (Dart) | `home_widget` added (after approval); `WidgetSnapshot` + builder + tests; publisher; cover cache and backdrop render; deep links; snapshot deleted on sign-out and deletion; `lastSessionUsedFocus` preference | Your approval of `home_widget` |
| **HW2** | Android Continue reading (read-only) — **COMPLETED, in review** | Continue reading (list, 5x1 single book) and Continue reading card (Home's card and Also reading), neutral; empty and signed-out states; buttons deep-link for now | HW1 |
| **HW3** | Android Shelf widget — **COMPLETED, in review** | Picker, design A, responsive across and down (more shelves when taller), deleted, empty and unchosen states | HW1 |
| **HW4** | Android in place and live timer — **COMPLETED WITH WARNINGS** (in review) | Background entry point → `SessionService`; Start (with DND rule), Pause/Resume, Stop; Chronometer states; foreground app re-reads; `FocusModeChannel` in the background engine | HW2 |
| **HW7** | Android Goals widgets — **COMPLETED WITH WARNINGS** (in review) (runs after HW4, before HW5) | Goals in the snapshot; Reading goal (2x2 ring, picker) and Reading goals (list); midnight rollover and redraw; empty, deleted and signed-out states; `chapter://goals` (§11) | HW1, HW3 (picker pattern) |
| **HW5** | iOS widgets | Extension, App Group, Continue reading S/M/L with ‹ ›, Shelf M/L with picker, **Reading goal (S) and Reading goals (M)**, intents for start/pause/resume/stop | HW1, HW4 (shared Dart actions), HW7 (goals in the snapshot) |
| **HW6** | iOS Live Activity | `SessionSurface` iOS implementation, lock screen and Dynamic Island, lock screen title setting | HW5 |

HW2 and HW3 can run in parallel after HW1. HW5 and HW6 are built and checked in CI only (W22).

## 8. Acceptance criteria

**Continue reading**
- AC-C1: the widget shows the same books, in the same order, as Home's Continue reading, with the same title, author, progress and meta line (the builder is unit-tested against `cardData`).
- AC-C2 (changed by D1, D2, D5): Continue reading lists every book in progress (cap 10), the book you're reading first and the rest most read first; 5x1 shows that book alone without scrolling; taller sizes show whole rows.
- AC-C3 (changed by D3, D4): the Continue reading card matches Home's card in layout, parts and edition rows, in neutral colours with system fonts (RemoteViews).
- AC-C4 (changed by D7): Also reading shows the other books' covers at 5x4 and is hidden at 5x3 and with one book; taller widgets add rows, never bigger covers.
- AC-C5: Update opens the Update progress sheet for that book; a tap opens the book.
- AC-C6: nothing in progress, and signed out, each show "Pick your next book". After sign-out no title or cover remains in widget storage (test).

**Timer**
- AC-T1: ▶ starts a session in place with the default length; DND turns on only if the last session used it and access is granted.
- AC-T2: the countdown is correct after the app is killed, the phone rebooted, and the clock changed (derived from the stored clock).
- AC-T3: Pause/Resume and Stop work in place. After Stop, opening Chapter shows the summary with the right time.
- AC-T4: with Chapter open, a widget action shows on the session screen within 1 s.
- AC-T5: no lost or doubled session when the widget and the app act at the same moment (test with a fake store, plus a manual test on the Samsung).
- AC-T6 (iOS): the Live Activity starts, pauses, resumes and ends with the session, and hides the title when the setting is off (CI build plus unit tests of the Dart side; device untested).

**Shelf**
- AC-S1: each widget shows the shelf chosen for it, in the app's order for that shelf, including manual order; taller widgets add your other shelves below it, from the top (D6).
- AC-S2: Favourites follows the heart; a deleted shelf shows the "choose another" state; an empty shelf shows its empty state.
- AC-S3: the header opens the shelf, and a cover opens the book.

**Goals (HW7)**
- AC-GL1: each goal shows the same numbers and words as the Goals screen (`goalValueText`, `goalPeriodText`, `StatsEngine.goalProgress`), tested in the builder.
- AC-GL2: Reading goals lists the goals Home shows (active today, daily first, `dailyFirst`); ended goals never show, and a goal that starts later appears on its start date without opening Chapter.
- AC-GL3: after local midnight a daily goal shows 0 of its target for the new day, with the streak kept only if yesterday counted, and the widget redraws within a few minutes of midnight without Chapter (alarm), and at once after a time or time-zone change.
- AC-GL4: Reading goal shows the goal chosen for it; a deleted or ended goal shows "This goal has ended or was removed. Tap to choose another."; no goals shows "Set a reading goal".
- AC-GL5: a tap opens the Goals screen (`chapter://goals`); after sign-out no goal remains in widget storage (test).

**General**
- AC-G1: `flutter analyze`, `dart format`, and the full `flutter test` pass; an Android release build passes; the iOS CI build passes.
- AC-G2: the widgets are checked on the Galaxy S23, installed with `adb install -r` (app data and App Check token kept), in light and dark, at default and largest font size.
- AC-G3: TalkBack/VoiceOver read each widget sensibly (the same semantic labels as the app's cards).

## 9. Risks

| # | Risk | Mitigation |
|---|---|---|
| R1 | Background Dart engine and the foreground app both writing the session | Store-first writes already exist; the foreground re-reads on notice; AC-T5 |
| R2 | DND channel missing in the background engine | Register the plugin for every engine (HW4); without access, start without DND |
| R3 | "Exact mirror" drifts as the app card changes | Token list test; screenshot comparison at review; the card's file gets a comment pointing to the widget |
| R4 | iOS never compiled or run (W22) | CI build only; flagged COMPLETED WITH WARNINGS |
| R5 | Samsung One UI launcher quirks with resizing | Seen in HW2/HW3: placement by min size, `maxResizeHeight` ignored. Layouts fill any size with more content, not bigger content (§6.2) |
| R6 | Stale widget after another device syncs while Chapter is closed | Documented limitation; O4 |
| R7 | Lock screen and home screen show book titles | The snapshot is deleted on sign-out; iOS lock screen title setting |
| R8 | A new dependency (`home_widget`) | Your approval; widely used; pinned version |
| R9 | A goal widget shows yesterday's progress after midnight | The snapshot carries the day its numbers are for, and the new day's text; a midnight alarm and time-change receivers redraw (§11.4) |
| R10 | The midnight alarm is inexact (no exact-alarm permission), so the rollover can be a few minutes late | Accepted, as HW4's end redraw; any draw after midnight already shows the new day |

## 10. Open questions (defaults assumed, tell me to change them)

- **O1:** Shelf widget in Small too (a single cover per shelf)? _Default: no, Medium and Large only._
- **O2:** Should Update progress also act in place (e.g. "+10 pages")? _Default: no, it opens the sheet; the brainstorm's quick-log idea stays for later._
- **O3:** On iOS 15–16, should the shelf picker be supported (it needs an extra Intents extension), or Favourites only? _Default: Favourites only below iOS 17._
- **O4:** Periodic background refresh so the widget shows changes from other devices while Chapter is closed (WorkManager / BGAppRefresh)? _Default: out of scope._
- **O5:** iOS lock screen accessory widgets (the small circular and inline ones)? _Default: out of scope._
- **O6:** Show a daily goal's streak on the Goals widgets? _Default: yes, as the Goals screen words it ("Every day · 12-day streak"), with no flame or other pressure (the tone above)._
- **O7:** A goal the reader has met: _Default: a full ring and "34 of 30 pages today", as the Goals screen; no celebration on the widget._

## 11. Goals widgets (HW7, built)

Your reading goals on the home screen, with the same numbers as the Goals screen. Goals already exist (books, pages or minutes; daily, month, year or custom dates); their progress is always computed by `StatsEngine.goalProgress` from sessions and progress events, never stored. Nothing here changes the server, rules or the database.

### 11.1 Widgets and sizes (Android)

- **Reading goal (2x2, `GoalWidget`):** one goal, chosen when you place it (`GoalWidgetConfigureActivity`, the same pattern as the shelf picker) and changeable later on Android 12+. The default choice is the first goal in Home's order (daily first). It shows a progress ring with the percentage in it, "18 of 30 pages today" under it, and the period line: "Every day · 12-day streak", "December 2026", "2026" or the custom dates.
- **Reading goals (4x2 and taller, `GoalsWidget`):** every active goal as a row: the value line, the period line and a bar, in Home's order. Rows are sized so whole rows fill the widget, like Continue reading; goals that don't fit are left out (there are rarely more than a few).
- **Colours and fonts:** neutral (D4), system fonts; the ring is a bitmap the widget draws (`WidgetDraw`), so its percentage uses the app's font.
- **Taps:** anywhere opens the Goals screen (`chapter://goals`, a new `WidgetLink`). No actions in place.

### 11.2 Data in the snapshot

The snapshot gains `goals` and `goalsDay` (the local date the numbers are for). Each goal: `id`, `daily`, `start`, `end`, `fraction`, the localised `value` and `period` texts, and for a daily goal `nextDayValue` ("0 of 30 pages today") and `nextDayPeriod` (the period line for tomorrow: the streak kept if today counts toward it, otherwise without it). Active and upcoming goals are included; ended goals are not. The builder takes the goals and the `StatsEngine` Home already watches, so the publisher (§5.2) rewrites it whenever a session or progress update is saved.

### 11.3 States

- **No goals:** "Set a reading goal", which opens Goals.
- **Chosen goal deleted or ended:** "This goal has ended or was removed. Tap to choose another." (opens the picker). It never silently switches goal. A chosen goal that hasn't started yet shows its numbers (nothing yet).
- **Placed with no goals:** the picker places it at once; it shows "Set a reading goal" and takes the first goal set later.
- **Signed out:** as §2.4; goals are deleted with the rest of the snapshot.

### 11.4 Midnight and dates

The widget draws from `goalsDay`. When it draws on a later day it shows each daily goal's `nextDay*` texts with an empty ring, hides goals that have ended and shows goals that have started. Two days or more later, daily goals show 0 with no streak. It is redrawn:

- at the next local midnight, by an inexact alarm (`GoalsMidnightReceiver`, `setAndAllowWhileIdle`, as HW4's `SessionEndReceiver`), set again on every draw;
- on `TIME_SET` and `TIMEZONE_CHANGED`;
- whenever Chapter writes a new snapshot.

Progress saved on another device while Chapter is closed reaches the widget when Chapter next opens (O4).

### 11.5 Files

- Dart: `widget_snapshot.dart` (`WidgetGoal`), `widget_snapshot_builder.dart` (goals from `goalsProvider` and the stats), `widget_link.dart` (`goals`), the publisher's inputs; tests in `widget_snapshot_builder_test.dart` and `home_widget_flow_test.dart`.
- Android: `widget/GoalWidget.kt`, `widget/GoalsWidget.kt`, `widget/GoalWidgetConfigureActivity.kt`, `widget/GoalsMidnightReceiver.kt`, `WidgetSnapshot.kt` (goals), `WidgetDraw.kt` (ring), layouts `widget_goal.xml`, `widget_goals.xml`, `widget_goal_row.xml`, two `appwidget-provider` XMLs, strings, and the manifest entries.
- iOS: the same two widgets in HW5 (`systemSmall` and `systemMedium`), with a WidgetKit timeline entry at midnight in place of the alarm.

### 11.6 Verification plan

Targeted tests while building, the full suite before the record; a release APK installed with `adb install -r`; on the phone: both widgets in dark and light, a daily and a month goal, placing and choosing, deleting the chosen goal, and the rollover (by changing the phone's date, then setting it back).
