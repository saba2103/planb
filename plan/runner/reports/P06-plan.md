# P06 · Calendar, Task Detail and repeat edit/delete — Implementation Plan

## Scope & Decisions
- Build the approved Main design only (Figma `PlanB/Calendar` `2157:50484`, `Agenda` `2157:50320` / `2157:50378`, `Dark/Calendar` `2183:74397`, `PlanB/Task-Detail` `2157:50561`, `PlanB/Task-Detail-Repeating` `2179:72092`, `PlanB/Task-Delete-Scope` `2179:72598`, reusing P05b's `TaskEditScopeSheet` `2179:72489`).
- Honour deferred decision **D04**: do NOT build Revamp R2 "Task Detail: How did it go" check-in. Out of scope: drag-to-move blocks.
- Preserve PlanB terminology everywhere (`task`, `Fixed`, `Flexible`, `Task Dump`, `Anytime`).
- All domain layout & date logic stays pure Dart (zero Flutter/`material_ui` imports) with injected `Clock`.

## Architecture & Files

### 1. Repository, Analytics & Domain Core Updates
- `lib/features/tasks/data/task_repository.dart`:
  - Add `restoreTask(String id)` to clear `deleted_at = NULL` and update `updated_at` for one-off task delete Undo.
- `lib/features/tasks/data/task_series_repository.dart`:
  - Add `watchTaskSeriesById(String id)` reactive stream for live repeat-rule summary updates in Task Detail.
- `lib/core/analytics/planb_analytics.dart`:
  - Add `trackTaskDeleted` helper (`kind`, `duration_bucket`, `has_time`, `is_repeating`, `has_label`, optional `delete_scope`; never titles).
- `lib/features/tasks/domain/task_repeat_option.dart`:
  - Add `detailSummary(DateTime anchorDate)` producing human-readable repeat pills (`"Daily"`, `"Mon – Fri"`, `"Every Mon, Wed, Fri"`, `"Every Monday"`, or custom summary).

### 2. Calendar Domain (`lib/features/calendar/domain/`)
- `calendar_day_snapshot.dart` (pure Dart):
  - `CalendarDaySnapshot`: wraps `HomeDaySnapshot` (guarantees identical `DayBudget`, `timedTasks`, `untimedTasks`, `countsTomorrow`, and `timelineSegments` between Home, Calendar, and Task Detail) plus `CalendarGridBlock` layout items.
  - `CalendarGridBlock`: positioned timed block (`startMinute`, `endMinute`, `task`, `isCountsTomorrow`, `columnIndex`, `columnCount`, `columnSpan`).
  - `computeCalendarGridBlocks`: interval-graph connected-component column packing so non-overlapping tasks take full width and overlapping Flexible tasks (or Flexible overlapping Fixed) sit side by side cleanly; midnight-crossing tasks on their own day start at `0` (`12 AM`) through `endMinute`; evening-before `countsTomorrow` tasks render from `1440 + startMinute` to `1440` with `isCountsTomorrow: true`.
  - Pure date helpers: `parseIsoDateOrNull`, `daysInMonth`, `shiftMonthClampingDay`, `formatMonthYear` (e.g. `"December, 2026"`).

### 3. Calendar Presentation (`lib/features/calendar/presentation/`)
- `calendar_providers.dart` (+ `.g.dart`):
  - `calendarDayTasksProvider(DateTime date)`: watches `[date, date + 1 day]` via `taskRepositoryProvider.watchRange`.
  - `calendarDaySnapshotProvider(DateTime date)`: builds `CalendarDaySnapshot` from `calendarDayTasksProvider` + `homeDayPolicyProvider`.
- `calendar_month_header.dart`: `<` and `>` arrows (`>= 44 px` tap targets), centered `"Month, Year"`, subtle `"Today"` chip when viewing another date.
- `calendar_date_strip.dart`: horizontally scrolling date chips for the selected month (`"21 Thu"`), auto-scrolled to center the selected date; today outlined in Brand Blue, selected filled Brand Blue.
- `calendar_anytime_strip.dart`: shown above the hour grid when `untimedTasks.isNotEmpty`; displays `"Anytime"` header with unplaced duration total and tappable untimed task pills opening Task Detail.
- `calendar_hour_grid.dart`: 24-hour grid (`72 px/hr`, `12 AM`–`12 AM`), tappable empty hour rows (`>= 44 px` tall) opening `/task/new?date=<YYYY-MM-DD>&start=<hour*60>`, positioned `CalendarTaskBlock` cards (label colour + contrasting text, name, `Fixed`/`Flexible` tag, duration, time range, side-by-side layout for overlapping Flexible tasks, faded dashed `"Counts tomorrow"` blocks for evening-before spillover), and a **red now line** (red pill with current time + 2 px red line across the grid) when viewing today.
- `calendar_screen.dart`:
  - Blue header (`PlanBTitleBar.section(title: 'Calendar', tone: PlanBTitleBarTone.blue, showBackButton: false, trailingAction: white compact New Task button)`).
  - Month header -> Date chip strip -> mini 24h timeline (`HomeMiniTimeline` updated to accept nullable `nowMinuteOfDay`) -> Anytime strip (when untimed tasks exist) -> scrollable Hour Grid (scrolled to `now` on open when viewing today, or 7 AM / first task on other days) -> `PlanBFooter(tagline: PlanBFooter.calendarTagline)`.
  - Calm empty-day notice above the grid when `snapshot.isEmpty` while keeping all 24 hours tappable, plus calm loading and error states.
- Remove `calendar_placeholder_screen.dart`.

### 4. Task Detail & Repeat Delete Scope (`lib/features/tasks/presentation/`)
- `task_detail_providers.dart` (+ `.g.dart`):
  - Reactive providers for loading a task/occurrence by `(id, date)`, watching that day's `HomeDaySnapshot` (exact same tasks as Home & Calendar), and watching the repeating series rule for live repeat summary display.
  - `TaskDetailActions`: soft-delete one-off task + restore for Undo; delete repeating task via `SeriesEditor.planDelete` + `taskRepository.applySeriesMutationPlan` for all three scopes (`thisTask`, `thisAndFollowing`, `allTasks`); privacy-safe analytics emission.
- `pickers/task_delete_scope_sheet.dart`:
  - Matches Figma `PlanB/Task-Delete-Scope` (`2179:72598`): title `"Delete repeating task"`, subtitle `"“<title>” repeats <summary>."`, 3 radio rows (`This task`, `This and following tasks`, `All tasks`) with formatted date subtitles, `"Cancel"` outline button and destructive red (`colors.colorsError`) `"Delete"` button.
- `task_detail_mini_timeline.dart`:
  - Matches Figma `2157:50561` mini timeline: 24h bar with all timed tasks of the day outlined in their label colour and the currently active task solid-filled in its label colour.
- `task_detail_sheet.dart`:
  - Rendered inside `PlanBTaskSheetPage` (bottom sheet on phone, centered dialog on tablet, right side panel on desktop) so route `/task/:id?date=YYYY-MM-DD` works natively with browser back on web.
  - Top bar: `<` back/close button and red trash icon button (`>= 44 px` targets, semantic labels).
  - Centered header: inverted duration pill (`formatDurationLong`, e.g. `"3 hours"`), bold task title, time range (`"11 AM – 2 PM"` or `"Anytime today"` + midnight note if applicable), centered chip wrap (label chip with colour dot when labeled, `Fixed`/`Flexible` chip, and blue-tinted repeat pill with icon + repeat summary e.g. `"Every Mon, Wed, Fri"`).
  - Swipeable `PageView` carousel (`viewportFraction: 0.82`) of all tasks for that day, peeking neighbouring coloured cards; swiping updates the displayed task and highlights it in the mini timeline below.
  - Full-width secondary `"Edit"` button opening P05b's `/task/:id/edit?date=YYYY-MM-DD`.
  - One-off delete -> soft delete, close sheet, show Undo SnackBar restoring the task.
  - Repeating delete -> open `TaskDeleteScopeSheet`, apply chosen scope via `SeriesEditor`, close sheet, show confirmation SnackBar.
- Remove `task_detail_placeholder_screen.dart`.

### 5. Routing (`lib/core/router/app_router.dart`)
- Calendar branch: `/calendar` and child route `/calendar/:date` both rendering `CalendarScreen` (invalid date falls back to today; selecting a date updates `/calendar/YYYY-MM-DD` via `context.go` for shareable web URLs).
- Task Detail route: `/task/:id` uses `PlanBTaskSheetPage` with `TaskDetailSheet(taskId: id, occurrenceDate: date)` so browser back closes the sheet on web.

### 6. Tests, Goldens & Platform Verification
- Pure-Dart unit tests (`test/features/calendar/domain/calendar_day_snapshot_test.dart`):
  - Overlap column packing (non-overlapping, 2-way, 3-way, staggered cascades), midnight-crossing own-day & evening-before `countsTomorrow` blocks, month shifting & clamping, ISO date parsing, `TaskRepeatConfig.detailSummary`.
- Repository / offline tests (`test/features/tasks/data/task_delete_and_undo_test.dart`):
  - One-off soft delete + `restoreTask` Undo; repeating edit & delete in all three scopes (`thisTask`, `thisAndFollowing`, `allTasks`) verified offline against real `:memory:` PowerSync SQLite.
- Widget & integration tests (`test/features/calendar/presentation/calendar_and_task_detail_test.dart`):
  - Agreement test with realistic seed data: Calendar, Home, and Task Detail agree on tasks, durations, and times for the same day.
  - Tapping an empty hour opens Create Task pre-filled with date and start time.
  - Tapping a task block opens Task Detail; swiping the carousel switches tasks; tapping Edit opens Create/Edit Task; browser back / `router.pop()` closes the sheet cleanly.
  - One-off delete + Undo snackbar restores the task in UI and DB.
  - Repeating delete via `TaskDeleteScopeSheet` in all three scopes (`This task`, `This and following tasks`, `All tasks`) updates Calendar/Home immediately.
  - Empty, normal, loading, error states and 200% text scaling with zero overflow.
- Golden tests (`test/goldens/p06_calendar_detail_goldens_test.dart` + update 6 `p01/calendar_*.png` goldens):
  - Calendar: normal (with overlapping Flexible + midnight spillover + now line), empty, with Anytime strip — Light & Dark.
  - Task Detail: one-off, repeating — Light & Dark.
  - Scope sheets: Edit scope sheet & Delete scope sheet — Light & Dark.
- Verification: `dart format`, `fvm flutter analyze`, `fvm flutter test --timeout 120s`, and builds/runs on iOS Simulator, Chrome (`--wasm`), and Android APK (noting AVD availability).
