# PlanB decisions log (source of truth)

This file wins over every other doc in `docs/` when they disagree. It is kept in sync by the PlanB planning project (not in this repo). Last synced: 12 Dec 2026.

## Platforms
- One Flutter codebase for **Android, iOS and web** (PWA). All three are first-class: every feature ships on all three unless this file says otherwise.
- PowerSync's Flutter **web** support is labelled beta. Test web sync early (Phase 3) and keep it in every acceptance check.

## Terminology
- Calendar items and Task Dump items are **tasks**. Todo items are **todos**. Never use "events" in UI, code or docs.
- The opposite of Fixed is **Flexible**. Never "Negotiable" (Figma still has some layers named "Negotiable" and "Log/Logs": treat them as Flexible and Task Dump).
- Tabs: **Home · Calendar · Charts · Todo · Task Dump**. Never "Logs".
- Button copy "New Task" / "Add New Task" / "Create Task" stays as designed.

## Tasks
- A task has a date and a duration. **Start time is optional.** For Fixed tasks the form suggests a time (pre-filled or highlighted) but you can save without one.
- Kind: **Fixed** or **Flexible**. Timed Fixed tasks can't overlap other timed Fixed tasks. Flexible can overlap anything.
- Tasks are **never marked done**. A task counts as **completed once its end time passes**. An untimed task is completed at the end of its day.
- Untimed tasks still count in the day's Fixed/Flexible/Available totals. Home shows them in an "Anytime today" group. Calendar shows an "Anytime" strip.
- A task crossing midnight counts **entirely on the day it ends** (trial). Stored on the end day with a negative `start_minute`. The evening before shows it as a faded "counts tomorrow" block.
- Planned over 24h is allowed: Available shows 0 and an "Over by 1h 30m" warning (our default).
- **One label per task. Each label owns its colour** (Work is always blue). No label = subtle grey. Colour is chosen when creating a label, not per task.
- Repeats: **daily, weekly, chosen weekdays, custom**. Stored as RRULE series plus exception rows. Edit or delete of a repeating task asks **This task / This and following tasks / All tasks** (like Google Calendar).
- Priority is not in the MVP.

## Todos
- Todos have a date (Today / Tomorrow / picked date), no duration, never count against the 24h.
- An unticked todo stays on its date with an **overdue indicator**. The Todo header shows an "N overdue" count that jumps to them (our default).

## Task Dump and Voice Dump
- A dump task is only a title plus "Added on <date>".
- "Add to Calendar" opens Create Task pre-filled. On save, the dump task is marked **cleared** (hidden from the active list, linked to the new task or series). Never deleted on convert.
- **Voice Dump is in the MVP**: mic in the Task Dump input bar, speech-to-text becomes a dump task. **Text only, no audio stored.** Mic hidden where speech recognition isn't available (e.g. Firefox).

## Home
- The countdown stays as **ticking decimal hours** ("16.78631 hours left today"). The pressure is deliberate.

## Onboarding
- Asks name, then sleep and daily routine, and **pre-fills them as repeating Fixed tasks**. Asks for notification permission after the routine step.

## Notifications (MVP, local only, `flutter_local_notifications`)
- Before a timed task: default 10 min before. Per-task choice: off, at start, 5, 10, 15, 30, 60 min. **On by default for Fixed, off for Flexible.**
- Morning plan summary at a chosen time (default 8 AM).
- Evening open-todo nudge at a chosen time (default 8 PM), only if today's todos are unticked.
- Each type can be switched off in Settings. Keep the next 7 days scheduled (iOS 64-pending limit). Web notifications only fire while a tab is open.

## Auth
- **Google** (all platforms) and **Sign in with Apple** (required on iOS, also offered on web and Android).

## Stack
- Flutter **3.50.3** (Saba, 12 Dec, pinned with FVM) with `material_ui` (standalone Material), Riverpod 3 + generator, go_router 18 (`StatefulShellRoute`), Supabase (Postgres, Auth, RLS), **PowerSync offline-first**, freezed, `rrule`, fl_chart, speech_to_text, flutter_local_notifications, PostHog, Sentry. Skip Signals.
- **Free tiers** of Supabase and PowerSync for build and early launch. Supabase free has no backups, so a nightly GitHub Actions job dumps the database.

## MVP scope
- In: Home, Calendar, Create/Edit Task, Task Detail, Todo, Task Dump, Voice Dump, Onboarding, **all planned Charts** (allocation by day/week/month, Fixed vs Flexible, available-time trends, by label, planned vs completed, patterns), Profile/Settings, sign-out, delete account, notifications, **tablet and desktop/web layouts, dark mode**.
- Later phases (AI, gamification, widgets, calendar sync) are out of scope.

## Pending review (do not build unless this file marks it approved)
- **Science-backed revamp** in Figma section `2195:75161` (R1 Home … R7 Settings). Status: **awaiting Saba's review**. See `docs/figma-map.md` for which revamp frames touch which screen.
