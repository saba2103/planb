# P11 · Implementation Plan — Revamp data: check-ins, when / by when, nudge settings

**Branch:** `p11-revamp-data`
**Scope:** Backend schema, PowerSync sync & local SQLite schema, Freezed data models, offline-first repositories, and pure-Dart domain services for the approved science-backed revamp (D02–D09). Zero UI changes (P12a–P14c).

---

## 1. Supabase Migration, Seed Data & pgTAP Tests

### New migration: `supabase/migrations/20261221000001_revamp_data.sql` (old migrations untouched)
1. **`public.task_checkins`**
   - Columns:
     - `id uuid primary key default gen_random_uuid()`
     - `user_id uuid not null references auth.users (id) on delete cascade`
     - `task_id uuid references public.tasks (id) on delete cascade`
     - `series_id uuid references public.task_series (id) on delete cascade`
     - `occurrence_date date`
     - `outcome text not null check (outcome in ('as_planned', 'skipped', 'ran_over'))`
     - `actual_duration_min integer check (actual_duration_min is null or actual_duration_min > 0)`
     - `created_at timestamptz not null default now()`
     - `updated_at timestamptz not null default now()`
     - `deleted_at timestamptz`
   - Constraints:
     - `task_checkins_target_check`: `((task_id is not null and series_id is null) or (task_id is null and series_id is not null and occurrence_date is not null))` — enforces that either `task_id` or `(series_id, occurrence_date)` is set and prevents ambiguous dual-target rows.
     - `task_checkins_ran_over_requires_actual`: `(outcome <> 'ran_over' or (actual_duration_min is not null and actual_duration_min > 0))`
   - Indexes:
     - `task_checkins_task_active_uidx`: unique on `(task_id) where deleted_at is null and task_id is not null`
     - `task_checkins_series_occurrence_active_uidx`: unique on `(series_id, occurrence_date) where deleted_at is null and series_id is not null`
     - `task_checkins_user_date_idx`: index on `(user_id, occurrence_date)`
     - `task_checkins_series_id_idx`: index on `(series_id) where series_id is not null`
   - Trigger: `task_checkins_set_updated_at` calling `public.set_updated_at()`.
   - RLS: enable RLS + `select`, `insert`, `update`, `delete` policies for `authenticated` where `(select auth.uid()) = user_id` (zero `anon` access).
   - Replication: `alter publication powersync add table public.task_checkins;`.
2. **`public.todos`**:
   - Add `when_slot text check (when_slot is null or when_slot in ('morning', 'afternoon', 'evening', 'any'))`.
3. **`public.dump_tasks`**:
   - Add `when_slot text check (when_slot is null or when_slot in ('morning', 'afternoon', 'evening', 'later'))`.
   - Add `due_date date`.
4. **`public.profiles`**:
   - Add `countdown_format text not null default 'decimal' check (countdown_format in ('decimal', 'hm', 'off'))`.
   - Add `evening_dump_enabled boolean not null default true`.
   - Add `new_week_prompt_enabled boolean not null default true`.
   - Add `checkin_enabled boolean not null default true`.
   - Add `slack_note_enabled boolean not null default true`.
   - Add `week_start text not null default 'monday' check (week_start in ('monday', 'sunday'))`.

### Seed data: `supabase/seed.sql`
- Keep existing demo rows intact.
- Add a repeating `Gym` series (`ser_gym`, `flexible`, 60 min, `FREQ=WEEKLY;BYDAY=MO,WE,FR`, starting `current_date - 21`).
- Add past check-ins:
  - Multiple `ran_over` check-ins on `ser_gym` (e.g. 75, 80, 80, 85 min) so `DurationHint` works immediately against seed data.
  - An `as_planned` check-in (on `ser_lunch` yesterday) and a `skipped` check-in (on `ser_lunch` 2 days ago), plus a single-task check-in if needed.
- Add active dump tasks with `when_slot` (`morning`, `evening`, `later`) and `due_date` (including "this week" end-of-week date).
- Set optional `when_slot` on a couple of seeded todos.

### pgTAP tests (`supabase/tests/`)
- Update `01_schema_and_constraints.test.sql`:
  - Verify 7 tables exist, all 7 have RLS, no forbidden calculated/hex columns across all 7 tables, `powersync` publication covers all 7 tables.
  - Test new `profiles` defaults & check constraints (`countdown_format`, `week_start`, nudge booleans).
  - Test `todos.when_slot` valid/invalid values.
  - Test `dump_tasks.when_slot` & `due_date` valid/invalid values.
  - Test `task_checkins` constraints (`outcome`, `actual_duration_min` required when `ran_over` & `> 0`, target check, partial unique indexes on active `task_id` and active `(series_id, occurrence_date)`, reuse after soft delete, `updated_at` trigger).
- Update `02_rls_isolation.test.sql`:
  - Add User A / User B cross-tenant SELECT / INSERT / UPDATE / DELETE / user_id-reassignment and `anon` zero-visibility tests for `task_checkins`.
- Update `03_delete_account.test.sql`:
  - Verify `delete_my_account('DELETE')` cascades `task_checkins` for User A and leaves User B's `task_checkins` intact.

---

## 2. PowerSync Sync, Local Schema, Connector & Freezed Models

1. `powersync/sync-rules.yaml`: add `SELECT * FROM task_checkins WHERE user_id = bucket.user_id`.
2. `lib/core/db/powersync_schema.dart`:
   - Add new columns to `profiles`, `todos`, and `dump_tasks`.
   - Add `task_checkins` table + indexes.
3. `lib/core/db/supabase_connector.dart`:
   - Add `evening_dump_enabled`, `new_week_prompt_enabled`, `checkin_enabled`, `slack_note_enabled` to `_postgresBooleanColumns`.
4. New pure-Dart enums & models:
   - `lib/features/tasks/domain/checkin_outcome.dart` (`CheckinOutcome`)
   - `lib/features/tasks/data/task_checkin_model.dart` (`TaskCheckinModel` + Freezed/JSON + target key helpers)
   - `lib/features/todo/domain/todo_when_slot.dart` (`TodoWhenSlot`)
   - `lib/features/task_dump/domain/dump_when_slot.dart` (`DumpWhenSlot`)
   - `lib/features/settings/domain/countdown_format.dart` (`CountdownFormat`)
   - `lib/features/settings/domain/week_start.dart` (`WeekStart` with `startOfWeek` & `endOfWeek` date math)
   - `lib/features/settings/domain/nudge_settings.dart` (`NudgeSettings`)
5. Update existing Freezed models (`ProfileModel`, `TodoModel`, `DumpTaskModel`) and run `build_runner`.

---

## 3. Repositories (Offline-First Local SQLite via PowerSync)

1. **`CheckinRepository`** (`lib/features/tasks/data/checkin_repository.dart` + Riverpod provider):
   - `watchCheckins`, `watchCheckinsInRange`, `watchCheckinForTask`, `getCheckinForTask`, `getCheckinsInRange`, `getAllActiveCheckins`.
   - `recordCheckin` / `recordCheckinForTarget`: validates outcome & target, updates existing active row or inserts a new UUID row in a write transaction, clears `actual_duration_min` when changing away from `ran_over`.
   - `clearCheckinForTask` / `clearCheckinForTarget` / `clearCheckinById`: soft-deletes (`deleted_at = now`).
   - Maps repeating `DayTask`s (both virtual and exception rows) consistently to `(series_id, occurrence_date)` with `task_id = null`, and one-off `DayTask`s to `(task_id, occurrence_date)` with `series_id = null`.
2. **`ProfileRepository`**:
   - Update `upsertProfile` with the 6 new columns.
   - Add getters/streams (`getNudgeSettings`, `watchNudgeSettings`, `getCountdownFormat`, `getWeekStart`, `isEveningDumpEnabled`, `isNewWeekPromptEnabled`, `isCheckinEnabled`, `isSlackNoteEnabled`) and setters (`updateCountdownFormat`, `updateEveningDumpEnabled`, `updateNewWeekPromptEnabled`, `updateCheckinEnabled`, `updateSlackNoteEnabled`, `updateWeekStart`, `updateNudgeSettings`).
3. **`TodoRepository`** & **`DumpTaskRepository`**:
   - Persist `when_slot` on todos (`createTodo`, `updateTodo`, `updateTodoWhenSlot`).
   - Persist `when_slot` & `due_date` on dump tasks (`createDumpTask`, `createDumpTaskAtTop`, `updateDumpTask`, `updateDumpTaskScheduleHints`).

---

## 4. Pure-Dart Domain Services (Zero Flutter Imports, Fake-Clock Testable)

All exported cleanly from `lib/core/time/` (or feature `domain/` where feature-specific):
1. **Completion & Check-in Completion Stats** (`lib/core/time/completion.dart` + `lib/features/charts/domain/charts_service.dart` + `charts_providers.dart`):
   - `CheckinIndex` for matching `TaskCheckinModel` to `DayTask` (single task, virtual series occurrence, or exception row).
   - `hasTaskEnded(DayTask, DateTime now)` and updated `isTaskCompleted(DayTask, DateTime now, {TaskCheckinModel? checkin})` — skipped check-in returns `false`; no check-in, `as_planned`, and `ran_over` still count as completed once end time passes (or end of day for untimed).
   - `CheckinCompletionStats` + `computeCheckinCompletionStats(tasks, checkins, now, from, to)`: returns `asPlannedCount`, `ranOverCount`, `skippedCount`, `noCheckinCount`, `upcomingCount`, plus minute totals and derived `completedCount`/`completedMin` (never stored).
   - Wire optional `checkins` through `computeCompletionSummary`, `ChartsService`, and `chartsViewSnapshotProvider` so skipped tasks are excluded from completed totals in Charts.
2. **`DurationHint`** (`lib/core/time/duration_hint.dart`):
   - `DurationHintCalculator.compute(...)` from up to last 10 non-skipped check-in occurrences matching case-insensitive title or `seriesId`.
   - Requires `>= 3` samples and `|typicalMin - plannedDurationMin| >= 10`.
   - Computes median actual duration rounded to nearest 5 minutes (`min 5`), returning `DurationHint(typicalMin, sampleCount, plannedDurationMin, ranOverCount)`.
3. **`SlackCalculator`** (`lib/core/time/slack_calculator.dart`):
   - Computes `SlackStatus` from `DayBudget.compute` for today (respecting midnight-crossing tasks and untimed tasks).
   - Flags `isSlackLow = hasPlannedTasks && availableMin < 60` (`lowSlackThresholdMin = 60`).
4. **`DayPhase`** (`lib/core/time/day_phase.dart`):
   - `DayPhaseCalculator.evaluate(...)` -> `DayPhase.windDown` once today has at least one Fixed task, no untimed Fixed tasks, and the latest Fixed task of today has ended (`now >= lastFixedEnd`).
5. **`FreshStart`** (`lib/core/time/fresh_start.dart`):
   - `FreshStartCalculator.evaluate(...)` -> `true` on first open on `weekStart` day (Monday or Sunday) and/or 1st of the month, once per period (`week:YYYY-MM-DD`, `month:YYYY-MM`), respecting `new_week_prompt_enabled`.
   - Pure-Dart `FreshStartStore` interface + `InMemoryFreshStartStore`.
6. **`DumpFit`** (`lib/core/time/dump_fit.dart`):
   - Uses `FreeSlots.compute` directly to evaluate which waiting (`!isCleared && !isDeleted`) dump tasks fit into a given `FreeSlot`, a day's free slots, or a date range's free slots.
   - Fits when known duration `<= freeBlock.durationMin`; untimed/unknown-duration waiting dump tasks are listed (`untimedTasks`, `listedTasks`) and NOT counted in `fittingCount`.
   - Includes a history-based duration resolver helper (`durationResolverFromHistory`) for deriving known durations from past tasks/check-ins.

---

## 5. Verification & Reporting

1. Run `supabase db reset` and `supabase test db` against local Docker Supabase.
2. Run `dart run build_runner build --delete-conflicting-outputs`.
3. Write comprehensive unit tests covering every domain service (including midnight-crossing tasks, series occurrences, skipped tasks counting as not completed, DST/timezone handling, edge thresholds) and real SQLite PowerSync repository tests (offline persistence + `ps_crud` queue + connector boolean normalization).
4. Run `dart format --output=none --set-exit-if-changed .`, `fvm flutter analyze`, and `fvm flutter test --timeout 120s`.
5. Verify cross-platform compilation: `fvm flutter build web --wasm`, `fvm flutter build ios --simulator --no-codesign`, `fvm flutter build apk --debug`.
6. Append P11 entry (documenting all new tables/columns) to `docs/build-log.md`, write `plan/runner/reports/P11.json`, and make final commit.
