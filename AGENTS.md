# PlanB · rules for the coding agent

PlanB (Plan Backwards) is a duration-first daily planner: you start from the 24 hours you have, add **tasks** with a duration, mark each **Fixed** or **Flexible**, and see how the day splits into Fixed, Flexible and Available time. Tagline: *Your day. Reverse engineered.* Tone: calm, clarity over guilt.

Product decisions are made outside this repo, in the PlanB planning project. This repo receives them as files in `docs/`. **Do not invent product behaviour.** If something isn't covered, pick the simplest option, mark it `// PRODUCT-QUESTION:` in code, and list it in your final summary.

## Read before every task
1. `docs/decisions.md`: the decisions log. **It wins over every other doc.**
2. `docs/figma-map.md`: every Figma screen with its node link, plus which frames are still pending review.
3. The sections of `docs/planb-product-understanding.md` (product spec) and `docs/planb-tech-stack.md` (architecture, data model, testing) named in your prompt.
4. `docs/build-log.md`: what earlier steps built and any open questions. Append to it when you finish.

## Targets
Android, iOS and web from one Flutter codebase. Every feature must work on all three unless `docs/decisions.md` says otherwise. PowerSync web is beta: always check web.

## Stack (do not swap without a decision in docs/decisions.md)
- Flutter **3.50.3** pinned with FVM (`.fvmrc`). Import widgets from `package:material_ui` (standalone Material), not `package:flutter/material.dart`. Use `MaterialUiCompatibilityBridge` only where a third-party package needs the old library.
- State: Riverpod 3 with `riverpod_generator`. No Signals, no Bloc, no setState for app state.
- Routing: go_router with `StatefulShellRoute` for the 5 tabs. Sheets (Create Task, Task Detail) are routes too.
- Data: PowerSync (local SQLite) synced with Supabase Postgres. **Screens only ever read and write the local database through repositories.** Never call Supabase tables directly from UI.
- Models: freezed + json_serializable. Recurrence: `rrule` behind our own `RecurrenceEngine` interface.
- Charts: fl_chart. Voice: speech_to_text. Notifications: flutter_local_notifications. Analytics: PostHog. Errors: Sentry.

## Code layout
```
lib/
  core/        theme/ (tokens.dart is generated, do not hand-edit), time/ (time maths), recurrence/, db/, widgets/ (shared PlanB components), analytics/
  features/    auth, onboarding, home, calendar, tasks, todo, task_dump, charts, settings, notifications
               each with data/ domain/ presentation/
supabase/      migrations/, tests/ (RLS), seed.sql
powersync/     sync-config.yaml
docs/          planning docs (read-only for you except build-log.md)
plan/          prompts/ (one task per file) and runner/ (build runner; you only write runner/reports/)
```

## Non-negotiable rules
- **Terminology:** "task", "todo", "dump task", "Fixed", "Flexible", "Task Dump". Never "event", "Negotiable", "Logs", in UI or code identifiers.
- **Tasks are never marked done.** Completion is calculated: end time passed = completed; untimed = completed at end of its day.
- **Time storage:** `date` + nullable `start_minute` (minutes after local midnight, negative when a task starts the evening before and crosses midnight) + `duration_min`. Wall-clock values, not UTC timestamps.
- **Calculated, never stored:** completed, available time, free slots, overdue, chart totals.
- **Every row:** device-generated UUID `id`, `user_id`, `created_at`, `updated_at`, `deleted_at` (soft delete). RLS: `user_id = auth.uid()` on every table.
- **Labels own colours,** stored as a palette key (`blue`), never a hex. Resolve to a shade per light/dark theme.
- **Design tokens** come from Figma variables into `lib/core/theme/tokens.dart`. No hard-coded colours, font sizes, radii or spacing in widgets. Font: Montserrat.
- **Figma is a reference to adapt,** not code to paste. Reuse the shared components in `lib/core/widgets/`. Build what's in "Main design" in `docs/figma-map.md`. **Never build revamp frames** unless `docs/decisions.md` marks them approved.
- **Privacy:** analytics events never include task, todo or dump titles.
- **Accessibility:** tap targets ≥ 44 px, semantic labels on icon buttons, text scales to 200% without overflow.
- Keep the domain layer pure Dart (no Flutter imports) and inject a `Clock` so tests control "now".

## Definition of done (every task)
- `dart format`, `flutter analyze` with zero warnings, and `flutter test` all pass.
- New domain logic has unit tests. New screens have widget tests for their main states (empty, normal, error/offline) and golden tests in light and dark.
- It runs on an Android emulator, an iOS simulator and Chrome (`flutter run -d chrome --wasm`). Say which ones you actually ran.
- Write your report (below) and append to `docs/build-log.md`: what you built, files touched, deviations from Figma or docs, `PRODUCT-QUESTION`s, and anything left for later.
- Do not commit secrets. Keys go in `--dart-define-from-file=env/<env>.json`, which is gitignored.

## How builds run (the build runner)
- Prompts run back to back through `plan/runner/run.py`, which calls agy headless once per prompt file in `plan/prompts/`. The runner's message tells you the branch you're on and where to write your report. Follow it.
- You run **unattended**: don't wait for approval and don't ask questions mid-run. Write your plan to `plan/runner/reports/<ID>-plan.md` first, then build. Where the docs don't decide something, pick the simplest option and record a PRODUCT-QUESTION.
- Work only on the branch the runner created. Commit in small steps with messages starting `<ID>:`. Never merge, push, rebase or switch branches; the runner does that.
- **Never edit `plan/runner/build.json`** (the runner owns it) or anything else in `plan/runner/` except your own files in `plan/runner/reports/`.
- Never apply migrations to a hosted Supabase project, never run `supabase db push`, and never touch production. Use local Supabase (Docker) for tests.
- If Saba runs a prompt by hand in the agy TUI instead, the same rules apply: still write the report file.

## Your report (every prompt)
When the definition of done passes, write `plan/runner/reports/<ID>.json`:
```json
{"summary": "one paragraph",
 "deviations": ["differences from Figma or docs"],
 "product_questions": [{"question": "...", "blocking": false}],
 "review_items": ["what Saba should look at, in the app"],
 "platforms_run": ["android", "ios", "web"],
 "left_for_later": ["..."]}
```
Mark a question `blocking` only if later prompts would be built wrong without an answer; the runner stops for those. Also append your entry to `docs/build-log.md`. The runner reads the report, runs format, analyze and tests itself, and sends you any failures to fix in the same conversation.
