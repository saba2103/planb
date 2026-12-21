# P12a · Home revamp (R1) — Implementation Plan

## Goal
Add the five approved R1 science-backed additions (`docs/decisions.md` D03, Figma section `2195:75162`) to the existing Home tab across Phone, Tablet, and Desktop without altering already-approved Home behaviour (including the ticking 5-decimal countdown).

## Architecture & Pure-Dart Domain Layer (`lib/features/home/domain/`)

1. **`home_revamp_snapshot.dart` (pure Dart, no Flutter imports, fake-clock testable)**
   - **`CountdownPayoff`**:
     - `topLabel`: `(name, colourKey, remainingMin)` — label with the most planned time still ahead today (`endMinute > nowMinute` for timed tasks counting `endMinute - max(startMinute, nowMinute)`; full `durationMin` for untimed tasks today; labeled tasks only; tie-break by earliest start then label name). `null` if no labeled task remains ahead.
     - `nextFixedTask`: next strictly upcoming timed Fixed task today (`kind == fixed && isTimed && startMinute > nowMinute`, earliest `startMinute`), with `minutesUntilStart = startMinute - nowMinute`. `null` when none.
     - `hasContent`: `topLabel != null || nextFixedTask != null`.
   - **`SlackSuggestion`** & **`HomeSlackSuggestions`**:
     - Computed from today's Flexible tasks still ahead (`!hasTaskEnded(task, now)`):
       - **Shorten**: longest upcoming Flexible task with `durationMin >= 30`; computes `targetDurationMin = max(15, durationMin - cutMin)` where `cutMin` rounds `60 - availableMin` up to nearest 15m (clamped to `[15, durationMin - 15]`).
       - **Move to tomorrow**: distinct upcoming Flexible task (preferring a second Flexible task if available; falls back to the same task if only one exists).
     - Up to 2 suggestions; 0 when no upcoming Flexible tasks exist.
   - **`HomeCardKind` & priority ordering**:
     - Priority: `overBy` > `slack` > `checkin` > `freshStart` > `windDown`.
     - Show rules:
       - `overBy`: `budget.isOverBudget`
       - `slack`: `settings.slackNoteEnabled && slackStatus.shouldShowSlackNote` (automatically hidden when `isOverBudget` or empty day)
       - `checkin`: `settings.checkinEnabled && pendingCheckinTask != null` (most recent past timed Flexible task today with `hasTaskEnded(task, now)`, no active check-in in `CheckinIndex`, and not session-dismissed; never Fixed tasks)
       - `freshStart`: `settings.newWeekPromptEnabled && freshStartEvaluation.shouldShow`
       - `windDown`: `dayPhase.isWindDown` (after today's last Fixed task ends; `DayPhaseCalculator` ignores tomorrow's midnight-crossing `countsTomorrow` and returns `active` on untimed / no-Fixed days)
     - `visibleCards`: strict top-2 slice (`applicableCards.take(2)`).
   - **`HomeRevampSnapshot.build(...)`**: single deterministic factory combining `HomeDaySnapshot`, `DayPhaseCalculator`, `SlackCalculator`, `CheckinIndex`, `FreshStartEvaluation`, `DumpFitResult`, `NudgeSettings`, `zonedNow`, and `dismissedCheckinKeys`.

2. **Countdown formatting (`lib/core/time/countdown.dart`)**
   - Add pure-Dart `formatHoursMinutesLeftToday(DateTime now, {DayPolicy? policy})` (e.g. `"16h 47m"`, `"0m"`) so `CountdownFormat.hm` uses the same real-clock remaining duration as `formatHoursLeftToday`. Keep `formatHoursLeftToday` and its 5-decimal output completely unchanged.

## Data & Persistence (`lib/features/home/data/`)

1. **`shared_preferences_fresh_start_store.dart`**
   - Implements P11's `FreshStartStore` backed by `SharedPreferencesAsync` (safe `try/catch` fallback matching `SharedPreferencesAnalyticsConsentStore`) storing seen period keys (`week:YYYY-MM-DD`, `month:YYYY-MM`).
   - Wired via `freshStartStoreProvider` (overridable in tests with `InMemoryFreshStartStore`).

2. **Quick Slack actions with Undo (existing edit flow / `SeriesEditor`)**
   - One-tap Shorten and Move-to-tomorrow execute through `TaskRepository` (for one-off tasks) or `SeriesEditor.planEdit(..., scope: SeriesEditScope.thisTask)` + `TaskRepository.applySeriesMutationPlan` (for repeating occurrences), returning an undo closure that restores the exact prior `TaskModel` / exception state.
   - SnackBar confirms the action with an **Undo** button; the updated task remains immediately editable via the existing `/task/:id/edit` flow.

## Reactive Riverpod 3 Providers (`lib/features/home/presentation/home_providers.dart`)

- `freshStartStoreProvider` -> `SharedPreferencesFreshStartStore`
- `freshStartSeenPeriodsProvider` (`AsyncNotifier`) -> loads seen period keys and exposes `markSeen(List<String> keys)`
- `homeDismissedCheckinKeysProvider` (`Notifier<Set<String>>`) -> session-only dismissed check-in target keys (dismissing writes nothing to SQLite)
- `homeTodayCheckinsProvider` -> watches `CheckinRepository.watchCheckinsInRange(today, today)`
- `homeWeekTasksProvider` -> watches `TaskRepository.watchRange(weekStartDate, addDays(weekEndDate, 1))` when Fresh Start is eligible (so `DumpFit.forDateRange` computes exact weekly fit count)
- `homeActiveDumpTasksProvider` -> watches `DumpTaskRepository.watchDumpTasks()`
- `homeRevampSnapshotProvider` -> derives `AsyncValue<HomeRevampSnapshot>` cleanly from the above + `currentNudgeSettingsProvider` + `homeClockProvider`
- `HomeRevampActionsController` (`keepAlive: true`) -> handles:
  - `shortenFlexibleTask(DayTask task, int targetDurationMin)` -> returns undo callback
  - `moveFlexibleTaskToTomorrow(DayTask task)` -> returns undo callback
  - `recordCheckin(DayTask task, CheckinOutcome outcome, {int? actualDurationMin})` -> returns undo callback (`clearCheckinForTask`)
  - `dismissCheckin(DayTask task)` -> adds `targetKey` to session dismissed set
  - `dismissFreshStart(List<String> periodKeys)` -> persists seen period keys

## Analytics (`lib/core/analytics/planb_analytics.dart`)

- Add `PlanBHomeRevampAnalytics` extension with strictly privacy-safe helpers (never accepting or logging task titles, dump titles, or label names):
  - `trackHomeCardShown({required String cardType, ...})` -> `'home_card_shown'`
  - `trackHomeCardTapped({required String cardType, required String action, ...})` -> `'home_card_tapped'`
- Track each visible card once per appearance in `HomeScreen` (deduplicated per date + card type + target key) and track every card button/chip tap.

## UI Components (`lib/features/home/presentation/`)

All widgets use `package:material_ui`, `tokens.dart` (`PlanBColorTokens`, `PlanBTypography`, `PlanBPrimitives`, `PlanBMetrics`), `>= 44 px` tap targets, semantic labels, Light + Dark parity, and 200% text-scale safety:

1. **Updated `HomeCountdownClock` & `HomeGreetingsBar`**
   - Add `CountdownFormat format = CountdownFormat.decimal` and `bool isWindDown = false`.
   - When `format == decimal`: exact same P05a value & `Ticker` tick rate; colour switches to `colors.textSecondary` (grey & quiet, no accent colour) in wind-down; subtitle becomes `"hours left · day is done"`.
   - When `format == hm`: shows `"16h 47m"` (minute granularity) with `"left today"` / `"left · day is done"`; grey & quiet in wind-down.
   - When `format == off`: hides countdown & subtitle (also respected in `HomeResponsiveCountdownCard` and `PlanBSideNav`).
2. **`HomeCountdownPayoffCard` (`home_countdown_payoff_card.dart`)**
   - Placed directly under countdown (Phone, Tablet, Desktop).
   - Left 4 px vertical label-colour bar, `"<dur> of it is for <Label>"` (hidden when null), `"Next Fixed task · <start> · in <dur>"` + `"Fixed"` soft pill (hidden when null). Hidden completely when both lines are empty, when `countdownFormat == off`, or in wind-down.
3. **`HomeSlackNoteCard` (`home_slack_note_card.dart`)**
   - Soft warning surface (`colors.colorsWarningLight`), `colors.semanticFlexible` border, dot + `"Only <dur> of slack left today"`, Figma body copy, and up to two `>= 44 px` pill chips (`"Shorten <title> · <dur>"`, `"Move <title> to tomorrow"`).
4. **`HomeWindDownCard` (`home_wind_down_card.dart`)**
   - Soft neutral surface (`colors.surfaceSecondary`), moon icon + `"Your committed day is done"`, `"Last Fixed task ended at <time>. ..."`, `"Plan tomorrow"` (pushes `/task/new?date=<tomorrow>`), and `"Dump what's on your mind"` (triggers `dumpFocusRequestProvider` + `context.go('/dump')`).
5. **`HomePastTaskCheckinCard` (`home_past_task_checkin_card.dart`)**
   - Card with label dot, `"<Title> · ended <time>"`, `"Flexible"` pill, `×` dismiss button, `"How did it go? Optional. If you skip this, it still counts as completed."`, and `"✓ As planned"` / `"Skipped"` / `"Ran over +"` pills.
   - Tapping `"Ran over +"` expands inline overrun picker (`+15m`, `+30m`, `+1h`, `Custom` opening `TaskDurationPickerSheet`).
6. **`HomeFreshStartCard` (`home_fresh_start_card.dart`)**
   - Brand Blue card (`colors.surfaceBrand`), eyebrow (`"NEW WEEK · MONDAY"` / `"NEW MONTH · ..."`), `"A fresh week. Want to place a few things?"`, dynamic waiting & fitting dump count copy, `"Plan my week"` (marks period seen + opens `/dump`), and `"Not now"` (marks period seen + hides card).
7. **`HomePriorityCardStack` (`home_priority_card_stack.dart`)**
   - Renders `snapshot.visibleCards` (max 2, in strict order `Over by > Slack > Check-in > Fresh start > Wind-down`) on Phone, Tablet, and Desktop.

## Verification & Definition of Done
- Unit tests (`test/features/home/domain/home_revamp_snapshot_test.dart`): payoff calculation, slack suggestions, check-in selection (Flexible only, never Fixed, untimed excluded), Fresh Start + DumpFit, Wind-down (midnight-crossing Sleep, `countsTomorrow`, untimed day), 2-card cap & exact priority order, and `CountdownFormat.hm`.
- Widget tests (`test/features/home/presentation/home_revamp_test.dart`): fake-clock show/hide tests for every card (including midnight-crossing Sleep & untimed day), countdown tick rate unchanged + wind-down grey colour + `decimal`/`hm`/`off` formats, Slack one-tap shorten/move + Undo, Check-in all 3 outcomes (`As planned`, `Skipped`, `Ran over +` quick picks & custom) + dismiss changes nothing, Fresh start `"Plan my week"` & `"Not now"` persistence, 2-card cap & order, analytics privacy (zero titles), and 200% text scale.
- Goldens (`test/goldens/p12a_home_revamp_goldens_test.dart` + update affected P05a/P10a Home goldens): Light & Dark across Phone (390w), Tablet (834w), and Desktop (1440w) for each new R1 state.
- `dart format`, `fvm flutter analyze` (0 warnings), `fvm flutter test --timeout 120s`, and cross-platform builds/runs (iOS Simulator, Chrome Wasm, Android APK).
- Write `plan/runner/reports/P12a.json` and append P12a entry to `docs/build-log.md`.
