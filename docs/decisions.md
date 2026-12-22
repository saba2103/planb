# PlanB decisions log (source of truth)

This file wins over every other doc in `docs/` when they disagree. It is kept in sync by the PlanB planning project (not in this repo). Last synced: 21 Dec 2026.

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
  - **Exception (Saba, 21 Dec 2026):** a past task with a "Skipped" check-in does not count as completed. No check-in, "As planned" and "Ran over" all still count as completed. Tasks are still never marked done.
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
- **Q29:** the countdown payoff card ("what's left today") is hidden when the countdown format is Off and during evening wind-down (Saba, 21 Dec 2026).
- **Q30:** tapping a slack note suggestion ("Shorten X", "Move Y to tomorrow") opens the Edit Task screen with the change filled in. Nothing is saved until the user saves (Saba, 21 Dec 2026).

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

## App identity
- **D01:** the bundle ID / application ID is **`club.planbapp.saba`** on Android and iOS (Saba, 21 Dec 2026). The display name stays "PlanB". The login redirect is `club.planbapp.saba://login-callback/`.

## Answers from the revamp builds (Saba, 22 Dec 2026)
- **Q45 Night shifts:** a routine item that crosses midnight counts on the day it ends (a Mon–Fri 10 PM shift is stored Tue–Sat). Keep as built.
- **Q38, Q28 Task Dump durations:** dump tasks get an optional duration. Fit uses it first, then the history-based guess.
- **Q37 Sleep task:** the sleep task is found by a stable flag set in onboarding, so renaming it doesn't break the evening dump or wind-down.
- **Q53, Q48, Q22 Week start:** "Week starts on" applies to the Calendar, all charts, the weekly review and Fresh Start.

## Answers to the starred open questions (Saba, 22 Dec 2026)
- **Q27, Q59 Wind-down:** the sleep task is left out when working out wind-down. A day whose only Fixed task is Sleep is treated like a day with no Fixed tasks; a workday still winds down when Work ends. Sleep still counts in totals, charts and the countdown.
- **Q13 Todo order:** dates with overdue todos are pinned at the top of the list, above Today, as in the Figma Overdue frame. The rest of the order is unchanged. "N overdue" still jumps to the oldest one.
- **Q39 Evening Task Dump card:** it also shows when Task Dump is opened inside the 30-minute window before Sleep, on every platform, not only from the notification. "Not tonight" and the Settings switch still hide it.
- **Q17 Starter routine:** Lunch is Flexible by default in onboarding (so no reminder by default). Work and the rest stay Fixed. Existing users' tasks are not changed.
- **Q16 Onboarding Skip:** keep as built. Skip on steps 1–5 jumps to Sleep.
- **D10, part of Q25 Usage data:** "Share usage data" stays OFF by default. The Terms and Privacy URLs (Q05, Q20 and the rest of Q25) are still open.

## Science-backed revamp (approved)
**Approved by Saba, 21 Dec 2026: build all revamp screens**, R1 Home to R7 Settings, in Figma section `2195:75161`. `docs/figma-map.md` lists the frames.

| ID | Decision |
|---|---|
| D02 | Add the database fields for the R2 "How did it go" check-in and the R4 "by when", as a new migration |
| D03 | Build R1 Home: countdown payoff, slack warning, wind-down, past-task check-in, Monday fresh start |
| D04 | Build R2 Create Task: Fixed time nudge, Leisure = Anytime, and the Task Detail check-in |
| D05 | Build R3 Todo: progress, when chips |
| D06 | Build R4 Task Dump and Voice: review card, when + by when, evening voice dump |
| D07 | Build R5 Onboarding: head start, plan backwards copy, why this works, notifications permission |
| D08 | Build R6 Charts: day radial, week intensity, weekly review |
| D09 | Build R7 Settings: science settings |
