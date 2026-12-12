# PLANB: Tech Stack Plan

**Status:** Proposal for Saba's review · 9 December 2026
**Builds on:** [planb-product-understanding.md](planb-product-understanding.md) (the settled product spec) and the founder's handoff.
**Versions checked:** 9 Dec 2026 against pub.dev, docs.flutter.dev, Supabase and PowerSync pricing pages. Sources are at the end.

---

## 0. The short version

The handoff's direction holds up. **Flutter + Riverpod + GoRouter + Supabase + fl_chart** is still the right core, and every package in it is current and maintained. The plan changes or adds four things:

1. **Offline-first with PowerSync.** The app reads and writes a local SQLite database, and PowerSync syncs it with Supabase in the background. A planner has to open instantly and accept a new task on the subway. This replaces the open "Hive vs Drift" question. ✅ **Decided (Saba, 9 Dec).**
2. **Start on Flutter 3.50 with the new `material_ui` package.** Flutter 3.50 (11 Nov 2026) deprecated the bundled Material library. A new app should start on the standalone package rather than migrate later.
3. **Repeats stored as rules, not copies.** Each repeating task is one "series" with an iCalendar RRULE, plus exception rows. That's how Google Calendar-style "this / this and following / all" edits stay simple.
4. **Sign in with Apple on iOS.** Apple's guideline 4.8 requires an equivalent option when an app offers Google sign-in. Google-only will likely be rejected on the App Store. ✅ **Decided (Saba, 9 Dec): add Sign in with Apple.**

Also filled in: **PostHog** for analytics, **Sentry** for crash reports, **skip Signals**, **speech_to_text** for Voice Dump, **local reminder notifications**, **GitHub Actions + Codemagic** for CI and store builds, **Cloudflare Pages** for the web app.

---

## 1. Stack at a glance

| Area | Recommendation | Version (9 Dec 2026) | Status |
|---|---|---|---|
| Framework | Flutter (iOS, Android, web) | 3.50 / Dart 3.14 | Changed: pin to 3.50+ |
| Design library | `material_ui` (standalone) + custom theme from Figma tokens | 1.x | **New** |
| State | Riverpod 3 + `riverpod_generator` | flutter_riverpod 3.4.x | Kept |
| Signals | Skip | — | Decided: skip |
| Routing | GoRouter, `StatefulShellRoute` for the 5 tabs | go_router 18.x | Kept |
| Backend | Supabase: Postgres, Auth, RLS | supabase_flutter 2.x | Kept |
| Auth | Google (all platforms) + Apple (iOS, optional elsewhere) | — | **Changed** |
| Local data + sync | PowerSync (SQLite on device, syncs with Supabase) | powersync 2.x | **New** (was open) |
| Models | `freezed` + `json_serializable` | — | New |
| Recurrence | RRULE strings, expanded on device with `rrule` | rrule 0.2.x | **New** |
| Charts | fl_chart | 1.3.x | Kept |
| Voice Dump | `speech_to_text` (the phone's or browser's own recogniser) | 7.5.x | **New** |
| Notifications | Local scheduled reminders with `flutter_local_notifications` | — | **New** (in MVP, Saba 10 Dec) |
| Analytics | PostHog | posthog_flutter | **New** (was open) |
| Crash reporting | Sentry | sentry_flutter | **New** |
| Small settings | `shared_preferences` (async API) | — | New |
| Web hosting | Cloudflare Pages (Wasm build) | — | **New** |
| CI | GitHub Actions (checks, web deploy, DB migrations) | — | **New** |
| Store builds | Codemagic | — | **New** |
| Design tokens | Figma variables → generated `tokens.dart` | — | **New** (was open) |

---

## 2. Framework and UI

**Flutter 3.50 / Dart 3.14.** Flutter ships roughly quarterly (3.44 in May, 3.47 in Aug, 3.50 in Nov 2026). Pin the exact version in the repo with FVM so everyone (and CI) builds with the same one.

**`material_ui` instead of `package:flutter/material.dart`.** As of 3.50 the in-framework Material and Cupertino libraries are formally deprecated in favour of `material_ui` and `cupertino_ui` on pub.dev. Same widgets and class names, different import. A new app should start there. Some third-party packages will still import the old library for a while. Flutter provides `MaterialUiCompatibilityBridge` for that, and we'll use it until they catch up.

**Theme.** PlanB's look is custom (Montserrat, brand blue #002DFF, section colours, hatched "Available" fills), so Material is the widget base, not the visual style. All PlanB-specific colours and sizes live in a `ThemeExtension` generated from the Figma variables, with a light and a dark set.

**Responsive layouts (tablet and web).** No extra package. Three breakpoints, using Material's window size classes:

| Width | Layout |
|---|---|
| Under 600 px (phones) | Bottom tab bar, exactly as in Figma |
| 600 to 1024 px (tablets, small windows) | Side navigation rail, single content pane |
| Over 1024 px (desktop web, large tablets) | Rail plus two panes, e.g. Home on the left with the Calendar day grid on the right |

The exact two-pane pairings come from the Figma web/tablet designs being done now.

**Live decimal countdown.** "16.78631 hours left today" changes every 36 ms at five decimals. Drive it from a `Ticker` (one update per frame) inside a small isolated widget wrapped in a `RepaintBoundary`, so only that text repaints, not the whole Home screen. It pauses automatically when the app is in the background. The value is always calculated from the real clock (time until local midnight), so it stays correct across sleep, time zone changes and DST.

---

## 3. State and navigation

**Riverpod 3 (keep).** It's current (3.4.x), and its async providers fit a data layer that streams from a local database. Use `riverpod_generator` so providers are declared with annotations. Riverpod 3's own "offline persistence" feature is still marked experimental, and we don't need it because PowerSync does that job.

**Signals: skip.** Riverpod already covers reactive state. Two reactive systems in one app means two ways to do everything.

**GoRouter (keep).** It's published by the Flutter team (18.x) and is now officially "feature-complete": bug fixes only, no new features. That's fine for us. The five tabs use `StatefulShellRoute` so each tab keeps its own scroll position and history. Sheets (Task Detail, Create Task) are routes too, so web gets proper URLs and the back button works.

**Code layout:** by feature, as the handoff says. Each of `home`, `calendar`, `charts`, `todo`, `task_dump`, `auth`, `onboarding` and `settings` gets `data/`, `domain/` and `presentation/`. Shared pieces (theme, tokens, time maths, recurrence) go in `core/`.

---

## 4. Backend and auth

**Supabase (keep)** as the source of truth: Postgres, Auth and Row Level Security. Every table has a `user_id`, and every table gets the same RLS policy: you can only read and write rows where `user_id = auth.uid()`. No custom server and no Edge Functions are needed for the MVP.

**Environments:** two Supabase projects, **staging** and **production**. Schema changes are SQL migration files in the repo, applied by the Supabase CLI from CI (see §9). Nobody edits the production schema by hand in the dashboard.

**Google sign-in:**
- iOS and Android: the native Google sign-in sheet (`google_sign_in`), passing its ID token to Supabase (`signInWithIdToken`). This is faster and more trusted than a browser redirect.
- Web: Supabase's standard OAuth redirect.

**Sign in with Apple:** Apple's guideline 4.8 says an app that offers a third-party login such as Google must also offer an equivalent privacy-preserving login, and Sign in with Apple is the standard way to meet it. Apps with Google-only sign-in regularly get rejected. **Recommendation:** add "Continue with Apple" on iOS (Supabase supports it natively), and optionally on web and Android. The auth screen in Figma needs a second button. ✅ **Decided (Saba, 9 Dec): add it.**

**Cost:** Supabase's free plan (50k monthly users, 500 MB database, 5 GB egress a month, 2 projects) covers the build **and the launch**. PlanB's rows are tiny, so 500 MB holds a lot of users. Free projects only pause after a week with *no* activity, which daily users prevent. The real gap is that **the free plan has no backups**, so a nightly GitHub Actions job will dump the production database to private storage. Move to **Pro ($25/month)** when losing a day of user data would hurt, or when a limit gets close.

---

## 5. Offline and sync (✅ decided: offline-first with PowerSync, Saba, 9 Dec)

### Why offline matters for PlanB
People open a day planner in the moment: on a train, in a lift, with one bar of signal. If Home shows a spinner, or "Add task" fails without signal, the app feels broken. And PlanB's numbers (Available time, the donut, the countdown context) all come from the day's tasks, so they need that data on the device.

### Options considered
| Option | What it means | Verdict |
|---|---|---|
| A. Online-only | App talks to Supabase directly; Riverpod caches in memory | Simplest, but no offline writes and a spinner on every cold start |
| B. Local DB + our own sync | Drift (SQLite) on device, plus a hand-written queue that pushes changes to Supabase | Works, but writing sync correctly (retries, ordering, deletes, multiple devices) is weeks of subtle work |
| **C. PowerSync** | SQLite on device; PowerSync streams Supabase changes down and uploads local changes through our connector | **Recommended** |

### Recommendation: PowerSync
- It's built for exactly this pairing: Supabase Postgres as the source of truth, SQLite on the device, background sync in both directions.
- The app only ever reads and writes the **local** database. Screens update instantly and work offline. Sync is a background concern.
- The Flutter SDK (2.x) is mature on iOS and Android. **Web support is labelled beta** (since 1.9), described as production-ready once tested, and uses the browser's OPFS storage in all major browsers. We'd test the web build early to confirm.
- PlanB data is single-user, so conflicts are rare (mostly the same person on phone and laptop). Last write wins per row is enough.
- Use PowerSync's own SQL API with `freezed` models. PowerSync can also be used through Drift, but that integration is still beta, so it's not worth a second layer.

**Cost:** PowerSync's free plan (2 GB synced a month, 500 MB hosted, **50 devices connected at the same moment**) covers the build, beta and early launch. The 50 limit counts apps open at the same moment, not total users. For a planner opened briefly a few times a day, that's roughly a few hundred daily users (our estimate). The limits are described as soft, and free instances are deactivated after 1 to 2 weeks without activity. Move to **Pro ($49/month)** when peak connections near 50. Cheaper alternatives exist: self-host PowerSync's free Open Edition (needs a server plus a MongoDB database and someone to run it), or write our own sync (no hosting cost, but weeks of extra work and risk). Neither is worth it at our size, and because the app always talks to its local database, the sync layer can be swapped later without touching screens.

**Fallback if Saba prefers no second service:** Option A for the MVP, built behind a repository interface so PowerSync can be added later without touching screens. The cost of that is a weaker experience on bad connections and a later migration.

### Sync rules that the data model must follow
- Every row's id is a **UUID generated on the device**, so tasks can be created offline.
- Every row has `updated_at`. Deletes are **soft** (`deleted_at`) so they sync to other devices. Old soft-deleted rows can be purged later.
- Each user syncs only their own rows, enforced by RLS on upload and by PowerSync's sync rules on download.

---

## 6. Data model

All tables: `id uuid` (from the device), `user_id`, `created_at`, `updated_at`, `deleted_at`. All protected by RLS.

| Table | Key fields | Notes |
|---|---|---|
| `profiles` | display_name, time_zone, onboarding_done, theme (light/dark/system) | One per user; id = auth user id |
| `labels` | name, colour_key, sort_order | **Colour stored as a palette key** (e.g. `blue`), not a hex code, so dark mode can show a tuned shade of the same colour |
| `task_series` | title, label_id, kind (fixed/flexible), start_minute (nullable), duration_min, rrule, starts_on, ends_on (nullable) | One row per repeating task. Onboarding's sleep and routine become series |
| `tasks` | title, label_id, kind, date, start_minute (nullable), duration_min, series_id (nullable), occurrence_date (nullable), is_cancelled | One-off tasks, **and** edits or cancellations of single repeat occurrences |
| `todos` | title, date, done_at (nullable), sort_order | Overdue = date before today and not done |
| `dump_tasks` | title, source (typed/voice), sort_order, cleared_at, cleared_task_id / cleared_series_id | Cleared items stay, linked to what they became, so Charts can count them |

**How time is stored.** A task has a **date** plus an optional **start time as minutes after midnight** plus a **duration in minutes**. These are "wall clock" values, not UTC timestamps. A 7 AM gym session stays at 7 AM when the user travels or the clocks change, which is what people expect from a planner. The user's time zone is kept in their profile for anything that runs on the server later.

**Things that are calculated, never stored:**
- **Completed:** a task is completed once its end time (date + start + duration) has passed. An untimed task is completed at the end of its day. No field, no background job.
- **Available time:** 24h minus the day's task durations.
- **Free slots, overdue counts, chart totals.**

**Fixed overlap rule** (timed Fixed tasks can't overlap) is checked in the app when saving, against the local database including repeat occurrences.

**Tasks that cross midnight.** ✅ **Decided (Saba, 9 Dec): the whole task counts on the day it ends.** Sleep from 11 PM to 7 AM counts all 8h against the next day's budget (and in that day's Charts totals), because in practice that sleep belongs to the day you wake up into. To make this work:
- The task is stored on its **end day** with a start time before midnight. In the data that's a negative `start_minute` (11 PM the day before = −60), so the date, budget and Charts all key off one day.
- **Timelines still draw the real clock time.** The evening before shows the 11 PM–12 AM part as a faded "counts tomorrow" block, so the free time that evening isn't shown as free. Its minutes don't count in that evening's budget.
- **Completion:** it's completed at 7 AM on the end day, as usual.
- **Create Task:** when start + duration passes midnight, the form says "Counts toward <next day>". It's a trial: if it feels wrong in use, switching to a split is a small change in the time maths, not the data.

**DST days** (23 or 25 hours, outside India): our default is to treat every day as a 24h budget and let the countdown use the real clock. Saba is in IST, which has no DST, so this only matters for users abroad.

---

## 7. Repeating tasks

**Approach: store the rule, generate occurrences on the device.**
- A repeating task is one `task_series` row with an **RRULE**, the iCalendar standard that Google Calendar and Apple Calendar use. It covers every MVP option:
  - Daily: `FREQ=DAILY`
  - Weekly: `FREQ=WEEKLY`
  - Chosen weekdays: `FREQ=WEEKLY;BYDAY=MO,WE,FR`
  - Custom: e.g. every 2 weeks on Tuesday (`FREQ=WEEKLY;INTERVAL=2;BYDAY=TU`), monthly on the 3rd, until a date, or N times
- The app expands rules into occurrences for whatever range a screen shows (a day for Home, a week strip for Calendar, a month for Charts), using the `rrule` Dart package, then applies the exception rows. Nothing is pre-generated, so there's no nightly job and no "repeat forever" storage problem.
- Using the standard also makes Phase 5 external calendar sync much easier.

**Editing, like Google Calendar:**

| User picks | What we store |
|---|---|
| **This task** | A `tasks` row with `series_id` and `occurrence_date`, holding the edited values (or `is_cancelled` for a delete) |
| **This and following tasks** | End the old series the day before (`ends_on`), and create a new series from this date with the new values |
| **All tasks** | Update the series itself. Our default: single-occurrence cancellations are kept, and single-occurrence edits are dropped (same as Google) |

**Risk:** `rrule` is a 0.x package. It's well established, but we'll wrap it behind our own small interface and cover it with tests (§10), so it can be swapped if needed.

---

## 8. Voice Dump, notifications, analytics

### Voice Dump (speech-to-text)
**Use `speech_to_text` (7.5.x).** It uses the recogniser that's already on the device: Apple's on iOS and macOS, Google's on Android, and the browser's Web Speech API on web. It's free, needs no API key, and we only keep the resulting text, as Saba decided.
- **Works on:** iOS, Android, web (Chrome, Edge, Safari) and Windows. **Not** Firefox, and not Brave.
- Where it isn't available, the mic button simply doesn't show.
- Recognition may go through Apple's or Google's servers, depending on the device. The privacy text should say so, though PlanB itself stores no audio.
- iOS needs microphone and speech-recognition permission prompts with short explanations.

A paid cloud model (e.g. a Whisper-style API) would be more accurate with accents, but it adds cost, a server, and sending audio to a third party. Not worth it for one-line dump tasks. We can revisit if accuracy complaints come in.

### Notifications
✅ **In the MVP (Saba, 10 Dec).** Use **`flutter_local_notifications`**. Reminders are scheduled on the device from the local database, so they work offline and need no push server.

**Reminders (confirmed by Saba, 10 Dec):**
- **Before a timed task starts.** Default 10 minutes before, with a per-task choice (off, at start, 5, 10, 15, 30, 60 minutes). On by default for Fixed tasks, off for Flexible.
- **Morning plan.** One notification at a chosen time (default 8 AM): "You have 6h Fixed, 3h Flexible and 15h Available today."
- **Evening todo nudge.** If todos for today are still unticked at a chosen time (default 8 PM): "3 todos still open today."
- Each type can be switched off in Settings.

**How it works:**
- The app keeps the next 7 days of reminders scheduled, and refreshes them whenever tasks change or the app opens. iOS allows only 64 pending notifications per app, so we can't schedule months ahead.
- Android 14+ needs the user's permission for exact-time alarms. Without it, reminders can arrive a few minutes late, which is acceptable.
- **Web:** browser notifications only fire while a PlanB tab is open. Reliable web reminders would need server push, which isn't worth it for the MVP.
- Changes made on another device reach this one through sync, and the reminders are rescheduled then.

**Design impact:** Create Task gets a "Remind me" row, Settings gets a Notifications section, and onboarding asks for permission (ideally after the routine step, when the value is clear).

### Analytics and crash reporting
- **PostHog** for product analytics. It has an official Flutter SDK covering mobile and web, a generous free tier, plus feature flags (useful for trying out gamification later). Firebase Analytics would pull in a second Google backend alongside Supabase for no gain.
- **Sentry** for crash and error reports. Firebase Crashlytics doesn't support web; Sentry covers all three platforms on its free developer plan.
- **Privacy rule:** events record actions ("task_created", kind, duration bucket, used voice), never task titles or todo text.

---

## 9. CI, deploy and environments

**Repository:** one GitHub repo holding the Flutter app plus a `supabase/` folder with migrations, RLS policies and seed data, and the PowerSync sync rules.

**On every pull request (GitHub Actions):**
- Format check, `flutter analyze` and all tests
- Build the web app and deploy a **preview link** (Cloudflare Pages) so Saba can try changes in a browser

**On merge to `main`:**
- Apply database migrations to **staging** (Supabase CLI)
- Deploy the web app to staging
- Codemagic builds iOS and Android and sends them to **TestFlight** and the **Play internal testing** track

**Release:** a version tag promotes the same build to production: migrations applied to the production database, web deployed to the production URL, store builds submitted for review.

**Why Codemagic for store builds:** it's built for Flutter, handles iOS code signing without a Mac on the team, and its free tier includes macOS build minutes. GitHub's macOS runners work too, but they need more signing setup and cost more per minute.

**Why Cloudflare Pages for web:** free, fast worldwide, and preview links per pull request. The web app is built with Flutter's WebAssembly mode, which is faster and supported in all current major browsers. The marketing landing page stays a separate site.

**Design tokens:** the Figma variables (colours, spacing, radii, text styles) are read through the Figma connector and turned into one generated `tokens.dart` file in the repo. When Figma changes, we regenerate it and the diff shows exactly what moved. No paid plugin or Figma Enterprise plan is needed.

---

## 10. Testing

Most of PlanB's risk is in time maths, not in screens. The testing effort follows that.

| Layer | What | How |
|---|---|---|
| **Domain logic (most effort)** | Available/Fixed/Flexible totals, free slots, overlap rule, "completed" rule, midnight-crossing, DST days, overdue todos, repeat expansion and all three edit modes | Plain Dart unit tests, with a fake clock so "now" is controllable |
| Data | Repositories against a real local SQLite database; sync connector | Unit tests on an in-memory database |
| Security | Every table's RLS policy: user A can never read or change user B's rows | SQL tests run by the Supabase CLI in CI |
| Widgets | Each screen's main states (empty, normal, over 24h, loading, offline) | Widget tests |
| Visual | Key screens in light and dark, at phone, tablet and desktop widths | Golden (screenshot) tests |
| End to end | Sign in, onboarding, create a task, convert a dump task, voice dump | A handful of `integration_test` flows on a real device in CI, before each release |

---

## 11. Decisions for Saba

1. ~~Offline from day one?~~ ✅ **Decided (9 Dec): yes, offline-first with PowerSync** (free now, about $49/month at launch).
2. ~~Add Sign in with Apple?~~ ✅ **Decided (9 Dec): yes.** It adds a "Continue with Apple" button to the auth screen in Figma.
3. ~~Tasks that cross midnight~~ ✅ **Decided (9 Dec): the whole task counts on the day it ends**, as a trial (see §6).
4. ✅ **Running costs (Saba asked, 10 Dec): start on free plans.** Supabase and PowerSync both stay free through build, beta and early launch, plus a nightly backup job to cover Supabase free's lack of backups. Upgrade triggers: Supabase Pro ($25/month) when real user data needs proper backups or a limit nears; PowerSync Pro ($49/month) when peak connected devices near 50. Fixed costs: Apple Developer $99/year, Google Play $25 one-off. PostHog, Sentry, Cloudflare and Codemagic start free.
5. ✅ **Where the code gets built (Saba, 10 Dec):** in Google Antigravity. This project stays the planning hub: specs, decisions and build prompts that point Antigravity to the right Figma nodes and the prototype. The code repo is set up from Antigravity. The Apple and Google developer accounts should still be in the company's name.

**Our defaults (change any of them):** skip Signals; PostHog + Sentry; "All tasks" edits drop single-occurrence edits but keep cancellations; every day is a 24h budget even on DST days.

---

## 12. Suggested build order

1. Repo, CI, Supabase staging project, schema + RLS + tests, tokens and theme (light and dark)
2. Auth (Google + Apple) and the PowerSync connection, proving offline on all three platforms, web included
3. Domain core: time maths and recurrence, fully unit-tested before any screen depends on it
4. Home (donut, strip, timeline, countdown) and Create/Edit Task
5. Calendar, Task Detail and repeat editing
6. Todo, Task Dump, Voice Dump
7. Onboarding (routine pre-fill as repeating tasks)
8. Charts, Profile/Settings
9. Tablet and desktop layouts, polish, store submissions

---

## Sources
- Flutter release history and 3.50 notes: https://docs.flutter.dev/release/whats-new
- Material/Cupertino move to standalone packages: https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui
- Riverpod 3 offline persistence (experimental): https://riverpod.dev/docs/concepts2/offline
- go_router (feature-complete): https://pub.dev/packages/go_router
- fl_chart changelog: https://pub.dev/packages/fl_chart/changelog
- PowerSync Flutter web support (beta): https://docs.powersync.com/client-sdks/frameworks/flutter-web-support
- PowerSync Drift integration (beta): https://docs.powersync.com/client-sdks/orms/flutter-orm-support
- PowerSync pricing: https://powersync.com/pricing
- Supabase pricing and free-project pausing: https://supabase.com/pricing, https://supabase.com/kb/faqs/platform/free-project-pausing
- speech_to_text: https://pub.dev/packages/speech_to_text
- rrule (Dart): https://pub.dev/packages/rrule
- Apple guideline 4.8 discussion: https://developer.apple.com/forums/thread/765145
- PostHog pricing: https://posthog.com/pricing
