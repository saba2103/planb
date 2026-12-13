# P05b Implementation Plan · Create and Edit Task

## Scope & Decisions
- Build the approved **Main design** only (D04 deferred: do not build R2 revamp frames "Fixed time nudge" or "Leisure = Anytime").
- Reuse P01 `material_ui` tokens & widgets (`PlanBTheme`, `PlanBButton`, `PlanBTextInput`, `PlanBChipSm`, `PlanBColourSwatchPicker`, `LabelColour`), P03 PowerSync repositories, and P04 pure-Dart domain modules (`DayTask`, `DayBudget`, `FixedOverlapChecker`, `RecurrenceEngine`, `RecurrenceSpec`, `SeriesEditor`).
- Keep the domain layer pure Dart (zero Flutter/`material_ui` imports) with injected `Clock`.
- Respect all PlanB non-negotiables: "task" / "Fixed" / "Flexible" / "Task Dump", wall-clock time storage, negative `start_minute` on end day for midnight-crossing tasks, labels own colours as palette keys, analytics never include titles, tap targets >= 44 px, 200% text scaling.

## Step 1 · Core Analytics (`lib/core/analytics/`)
- Add `PlanBAnalytics` interface, `NoOpPlanBAnalytics`, `RecordingPlanBAnalytics`, `durationBucket()`, and typed `trackTaskCreated` / `trackTaskEdited` helpers in `lib/core/analytics/planb_analytics.dart` (properties: `kind`, `duration_bucket`, `has_time`, `repeat_type`, `has_label`, `from_dump`, optional `edit_scope`; never `title`).
- Add `lib/core/analytics/analytics_provider.dart` (`@Riverpod(keepAlive: true)`), ready for P10b PostHog integration.

## Step 2 · Pure-Dart Task Form Domain (`lib/features/tasks/domain/`)
- `task_repeat_option.dart`: `TaskRepeatPreset` (`none`, `daily`, `weekly`, `weekdays`, `chosenWeekdays`, `custom`), `CustomRepeatEndType` (`never`, `onDate`, `afterCount`), `TaskRepeatConfig` (round-trip to/from `RecurrenceSpec` + `endsOn`, human-readable labels, analytics `repeatType`).
- `task_reminder_option.dart`: reminder choices (`Off`, `At start`, `5`, `10`, `15`, `30`, `60` min), default calculation (10 min for timed Fixed, Off for Flexible/untimed).
- `task_form_state.dart`: immutable `TaskFormState`, `TaskEditTarget`, `TaskFormConflict`, `TaskFormBudgetImpact`, calm validation messages, midnight-crossing normalization (`DayTask.normalizeMidnightCrossing`), conflict checking against `FixedOverlapChecker` (including repeat occurrences & midnight spillovers), and projected `DayBudget` impact.

## Step 3 · Transactional Repository Extensions (`lib/features/tasks/data/task_repository.dart`)
- Add `getExceptionsForSeries(String seriesId)` and `resolveEditTarget({required String id, DateTime? occurrenceDate})` (handles one-off `tasks.id`, `task_series.id`, and virtual `<seriesId>_YYYY-MM-DD` IDs).
- Add atomic single-transaction methods:
  - `createTaskAndClearDump(...)`: inserts `tasks` row + clears & links `dump_tasks` (`cleared_at`, `cleared_task_id`).
  - `createSeriesAndClearDump(...)`: inserts `task_series` row + clears & links `dump_tasks` (`cleared_at`, `cleared_series_id`).
  - `convertOneOffTaskToSeries(...)`: soft-deletes one-off `tasks` row + inserts `task_series`.
  - `convertSeriesToOneOffTask(...)`: ends/soft-deletes series (respecting edit scope) + inserts one-off `tasks` row.

## Step 4 · Create/Edit Task Sheet, Pickers & Scope Sheet (`lib/features/tasks/presentation/`)
- `task_form_controller.dart`: Riverpod controller managing form edits, edit target loading, dump-task title lookup, live Fixed conflict detection, live projected day budget, inline label creation (with case-insensitive duplicate guard), and atomic save + analytics.
- `task_sheet_page.dart`: responsive GoRouter `Page` — bottom sheet on phone (`< 600 px`), centered dialog on tablet (`600..1024 px`), right side panel on desktop (`> 1024 px`).
- `create_edit_task_sheet.dart`: main form adapting Figma `Add-Task-v2`, `Add-Task-Flexible`, `Add-Task-Conflict`, `Add-Task-Midnight`, and `Dark-CreateTask`, plus the `"Remind me"` row, Fixed-without-time highlight + `"Fixed tasks work best with a time"` hint, midnight 2-day bar card, Fixed conflict card with quick-fix chips (`Start at ...`, `Make it Flexible`), keyboard focus traversal, and Enter-to-save on web/desktop.
- Pickers & scope sheets:
  - `task_duration_picker_sheet.dart`: presets + custom hours & minutes.
  - `task_label_picker_sheet.dart`: Figma `2179:71248` + inline `"+ New label"` creator with `PlanBColourSwatchPicker`.
  - `task_repeat_picker_sheet.dart`: Figma `2179:71450` + 7 weekday circles.
  - `task_custom_repeat_sheet.dart`: Figma `2179:71654` (interval, Day/Week/Month, weekdays or monthly day, Ends never / on date / after N, live summary).
  - `task_reminder_picker_sheet.dart`: Off / At start / 5 / 10 / 15 / 30 / 60 min.
  - `task_edit_scope_sheet.dart`: Figma `2179:72489` (`This task` / `This and following tasks` / `All tasks`).

## Step 5 · Router & Home Wiring
- Wire `/task/new` (query params: `date`, `start`, `duration`, `title`, `fromDump`) and `/task/:id/edit` (query params: `date`, `scope`) in `lib/core/router/app_router.dart` using `PlanBTaskSheetPage`.
- Add `"Edit Task"` button to `TaskDetailPlaceholderScreen` so editing is reachable from Home before P06.
- Remove `CreateTaskPlaceholderScreen` after migrating references.

## Step 6 · Tests, Goldens & Platform Verification
- Pure-Dart domain unit tests (`test/features/tasks/domain/task_form_domain_test.dart`).
- In-memory PowerSync SQLite repository tests (`test/features/tasks/data/task_form_repository_test.dart`) covering every field combination, converted dump tasks, and all three edit scopes.
- Widget tests (`test/features/tasks/presentation/create_edit_task_sheet_test.dart`) covering form states, conflicts, midnight, pickers, edit scopes updating Home instantly, Home free-slot prefill, Enter-to-save, offline, and 200% text scale.
- Light & Dark golden tests (`test/goldens/p05b_create_task_goldens_test.dart`) for default, Flexible, label picker, repeat, custom repeat, conflict, midnight, and edit scope states.
- Run `dart format`, `flutter analyze`, `flutter test`, and verify on iOS Simulator, Chrome (`--wasm`), and Android build/emulator.
- Write `plan/runner/reports/P05b.json` and append P05b entry to `docs/build-log.md`.
