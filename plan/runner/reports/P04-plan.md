# P04 Implementation Plan · Domain Core (Time Maths, Repeats, Completion)

## Scope & Guardrails
- Build all of PlanB's time rules, recurrence expansion, and series editing as **pure Dart** in `lib/core/time/` and `lib/core/recurrence/`.
- **Zero** `package:flutter/*` or `package:material_ui/*` imports in `lib/core/time/` and `lib/core/recurrence/`.
- Import `package:rrule/rrule.dart` **only** inside `lib/core/recurrence/rrule_recurrence_engine.dart`.
- Extend `TaskRepository` (from P03) with `watchDay(date)` and `watchRange(from, to)` returning resolved `List<DayTask>` streams backed by `RecurrenceEngine`, plus `applySeriesMutationPlan(plan)` for atomic series edits/deletes.
- Achieve **>= 95% line coverage** across `lib/core/time/` and `lib/core/recurrence/`.

## Dependencies Added
- `rrule: ^0.2.18` (encapsulated exclusively inside `RruleRecurrenceEngine`).
- `timezone: ^0.11.2` (pure Dart embedded IANA database via `timezone/data/latest.dart`, works on Android, iOS, macOS, and Web Wasm for profile time zones and DST testing in `America/New_York`).

## File Plan

### 1. `lib/core/time/` (pure Dart)
1. `clock.dart` (extend existing P03 file):
   - Keep `Clock`, `SystemClock`, `FixedClock`; add `FixedClock.set(DateTime)` and `typedef FakeClock = FixedClock`.
2. `date_math.dart`:
   - `minutesPerDay = 1440`, `minutesPerHour = 60`.
   - `dateOnly(DateTime)` -> UTC midnight `DateTime.utc(y, m, d)` (matching `DateOnlyConverter`).
   - `addDays`, `daysBetween`, `isSameCalendarDate`, `formatIsoDate`.
   - `wallClockDateTime(DateTime date, int minuteOffset)` (handles negative `startMinute` and values `>= 1440` using floor division and Euclidean modulo).
   - `wallClockInstantKey(DateTime dt)` -> pure wall-clock comparison key independent of host vs `TZDateTime` epoch offsets.
   - `wallClockEpochMinutes(DateTime date, int minuteOffset)` -> absolute wall-clock minute coordinate for cross-midnight overlap checks.
3. `day_policy.dart`:
   - `DayPolicy(timeZone, budgetMinutesPerDay = 1440)` and `DayPolicy.fromProfile(ProfileModel?)`.
   - Idempotent `ensureTimeZonesInitialized()` using `timezone/data/latest.dart`.
   - `resolveLocation()` with safe fallback to `UTC` on invalid/unknown timezone strings.
   - `toZoned(DateTime)`, `today(Clock)`, `budgetMinutesForDate(DateTime)` (always 1440 even on 23h/25h DST days), `realDayLength(DateTime)`, `timeLeftToday(DateTime)`.
4. `day_task.dart`:
   - Immutable `DayTask` value type: `id`, `title`, `label` (`LabelModel?`), `kind` (`TaskKind`), `date` (date-only), `startMinute` (nullable), `durationMin`, `seriesId`, `occurrenceDate`, `remindOffsetMin`, `isException`.
   - Helpers: `isTimed`, `isUntimed`, `isRepeating`, `endMinute`, `startDateTime`, `endDateTime`, `crossesMidnight`.
   - Factories: `DayTask.fromTaskModel(...)`, `DayTask.fromSeriesOccurrence(...)`, `normalizeMidnightCrossing(...)`.
5. `day_budget.dart`:
   - Immutable `DayBudget`: `date`, `budgetMin`, `fixedMin`, `flexibleMin`, `plannedMin`, `availableMin` (`max(0, budgetMin - plannedMin)`), `overByMin` (`max(0, plannedMin - budgetMin)`), `untimedMin`, `taskCount`, `countsTomorrow` (`List<DayTask>`).
   - Midnight rule: a task crossing midnight (`startMinute < 0`) counts entirely on its `date` (the day it ends); on `date - 1` (the evening before), its minutes do not count (`0` min, not in `taskCount`) and it is returned in `countsTomorrow`.
6. `free_slots.dart`:
   - Immutable `FreeSlot(startMinute, endMinute)` with `start`, `end`, `length` / `durationMin`.
   - `FreeSlots.compute(date, tasks, countsTomorrow)`: ignores untimed tasks, merges overlapping timed intervals (e.g. overlapping Flexible tasks), includes evening-before spillover `[1440 + startMinute, 1440]` of `countsTomorrow` tasks so occupied late-night hours aren't marked free, and returns a single `0..1440` (12 AM – 12 AM, 24H) slot on an empty day.
7. `fixed_overlap_checker.dart`:
   - `FixedOverlapChecker.findConflicts(candidate, existing, ignoreTaskId)` and `hasConflict(...)`.
   - Flexible and untimed tasks never conflict; timed Fixed tasks conflict iff half-open wall-clock intervals `[start, end)` overlap (including repeat occurrences and midnight-crossing Fixed tasks).
8. `completion.dart`:
   - `isTaskCompleted(DayTask, DateTime now)` and `isTaskCompletedAt(DayTask, clock: ..., policy: ...)`: timed tasks complete once wall-clock `now >= endDateTime`; untimed tasks complete once `now >= end of task.date` (`00:00` of next day).
   - `CompletionSummary` and `computeCompletionSummary(tasks, now, from, to)` for planned vs completed minutes and counts (total, Fixed, Flexible).
9. `todo_rules.dart`:
   - `isTodoOverdue(TodoModel, DateTime today)` = `!isDeleted && !isDone && dateOnly(todo.date).isBefore(dateOnly(today))`.
   - `overdueTodoCount`, `overdueTodos`, plus clock/policy convenience wrappers.
10. `countdown.dart`:
    - `hoursLeftToday(DateTime now, {DayPolicy? policy})` -> real-clock time until next local midnight in hours (`double`, sub-second microsecond precision; handles `TZDateTime` and `DayPolicy` across DST transitions).
    - `formatHoursLeftToday(DateTime now, {DayPolicy? policy})` -> `toStringAsFixed(5)`.
    - `formatHoursLeftLabel(...)` -> `"<N.NNNNN> hours left today"`.
11. `duration_formatting.dart`:
    - `formatDurationUpper(int minutes)` -> `"4H"`, `"5H 30M"`, `"45M"`, `"24H"`, `"0M"`.
    - `formatDurationLower(int minutes)` -> `"19h 20m"`, `"8h"`, `"45m"`, `"0h"`.
    - `formatDurationLong(int minutes)` -> `"3 hours"`, `"1 hour"`, `"45 mins"`, `"1h 30m"`.
    - `formatMinuteOfDay(int minute)` -> `"12 AM"`, `"11 AM"`, `"2 PM"`, `"8:30 PM"` (handles negative and `>= 1440` via Euclidean modulo).
    - `formatTimeRange(int startMinute, int endMinute)` -> `"11 AM – 2 PM"`, `"3 PM – 8:30 PM"`, `"12 AM – 12 AM"`, `"11 PM – 7 AM"`.
    - `formatTaskTimeRange(DayTask)`.
12. `time.dart` barrel export.

### 2. `lib/core/recurrence/` (pure Dart)
1. `recurrence_spec.dart`:
   - `RecurrenceFrequency` (`daily`, `weekly`, `monthly`), `RecurrenceWeekday` (`monday`..`sunday` with RFC 5545 two-letter codes), immutable `RecurrenceSpec` with factories (`daily`, `weekly`, `weekdays`, `monthly`, `custom`) and validation.
2. `recurrence_engine.dart`:
   - `abstract interface class RecurrenceEngine` (`expandOccurrenceDates`, `expandSeries`, `resolveRange`, `buildRrule`, `parseRrule`, `isValidRrule`).
3. `rrule_recurrence_engine.dart` (**sole `package:rrule` importer**):
   - Normalizes bare `'FREQ=...'` and `'RRULE:FREQ=...'` inputs; emits canonical bare RRULE strings without `'RRULE:'` prefix.
   - Clamps `[after, before]` against `[series.startsOn, series.endsOn]` so `rrule`'s `after >= start` / `before >= start` assertions are always upheld.
   - Applies exceptions cleanly: cancelled exceptions suppress the series occurrence; edited exceptions replace it (including when moved to a different `date` than `occurrenceDate`).
4. `series_editor.dart`:
   - `SeriesEditScope` (`thisTask`, `thisAndFollowing`, `allTasks`), `SeriesTaskChanges`, `SeriesMutationPlan`.
   - `SeriesEditor.planEdit(...)` and `SeriesEditor.planDelete(...)`:
     - `thisTask`: upsert exception row (or `isCancelled: true` for delete).
     - `thisAndFollowing`: set old series `endsOn = occDate - 1 day`, insert new series from `occDate` (for edit), soft-delete old active exceptions on/after `occDate`. Handles boundary when `occDate <= series.startsOn` without violating `ends_on >= starts_on`.
     - `allTasks`: update series in place, keep cancellations, soft-delete single-occurrence edits (for edit); soft-delete series + all active exceptions (for delete).
5. `recurrence_provider.dart` (+ `.g.dart`):
   - `@Riverpod(keepAlive: true) RecurrenceEngine recurrenceEngine(Ref ref) => const RruleRecurrenceEngine();` (pure Dart, `riverpod_annotation` only).
6. `recurrence.dart` barrel export.

### 3. Repository Integration (`lib/features/tasks/data/`)
- Update `TaskRepository`:
  - Accept injectable `RecurrenceEngine recurrenceEngine = const RruleRecurrenceEngine()`.
  - Add `watchDay(DateTime date)` and `watchRange(DateTime from, DateTime to)` using `db.watch('SELECT 1', triggerOnTables: const ['tasks', 'task_series', 'labels'])` + atomic `db.readTransaction` resolving active series, tasks/exceptions (matching `date` OR `occurrence_date` in range), and labels into sorted `List<DayTask>`.
  - Add `getDay`, `getRange`, and `applySeriesMutationPlan(SeriesMutationPlan)` (atomic `db.writeTransaction`).
  - Wire `recurrenceEngineProvider` into `taskRepositoryProvider` and regenerate `.g.dart`.

### 4. Tests & Verification
- Pure Dart table-driven unit tests in `test/core/time/` and `test/core/recurrence/` covering every required scenario:
  - Empty day, 24h exactly, over 24h, untimed tasks
  - Midnight-crossing sleep (11 PM to 7 AM -> 8h next day, 0h previous day, `countsTomorrow`, evening free slots & overlap)
  - Free slots with overlapping Flexible tasks, back-to-back tasks, untimed tasks, full day
  - Fixed overlap including repeat occurrences, midnight-crossing Fixed tasks, `ignoreTaskId`, Flexible/untimed non-conflicts
  - Every repeat type: daily, weekly, chosen weekdays, custom (interval, by weekday, monthly by day-of-month, `UNTIL` date, `COUNT`), round-trip `buildRrule`/`parseRrule`
  - All three edit scopes (`thisTask`, `thisAndFollowing`, `allTasks`) and all three delete scopes (including `startsOn` boundary, moved exceptions, cancelled occurrences, keeping cancellations while dropping edits)
  - Completion just before, at, and after end minute (timed, untimed, midnight-crossing) and range planned-vs-completed totals
  - Overdue todos across date boundaries (before today, today, tomorrow, ticked, deleted)
  - Countdown at `00:00:00`, `12:00:00`, `23:59:59`, and DST spring-forward (`2026-03-08`) + fall-back (`2026-11-01`) in `America/New_York`
  - Duration and time-range formatting matching Figma copy (`"4H"`, `"5H 30M"`, `"11 AM – 2 PM"`, `"19h 20m"`, `"12 AM – 12 AM"`)
- Repository integration tests in `test/features/tasks/data/task_repository_watch_test.dart` against an in-memory PowerSync SQLite database verifying `watchDay`, `watchRange`, reactive updates on `tasks`/`task_series`/`labels`, exceptions, cancellations, moved occurrences, and `applySeriesMutationPlan`.
- Import guard test verifying zero Flutter/`material_ui` imports in `lib/core/time` and `lib/core/recurrence`, and `package:rrule` imported only in `rrule_recurrence_engine.dart`.
- Coverage verification via `fvm flutter test --coverage` computing exact line coverage for `lib/core/time/` and `lib/core/recurrence/` (>= 95%).
- Full checks: `dart format`, `flutter analyze`, `flutter test`, and cross-platform builds/runs (iOS Simulator, Chrome Wasm, Android debug APK).
