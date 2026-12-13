# P02 · Implementation Plan — Supabase Schema, RLS, Tests, Sync Rules, Backups & Dart Models

## Goal
Define PlanB's complete PostgreSQL schema as versioned SQL migrations under `supabase/`, protect every table with Row Level Security (`user_id = auth.uid()`), prove cross-user isolation and data integrity with pgTAP tests, provide a realistic `supabase/seed.sql` using relative dates, configure PowerSync sync rules (`powersync/sync-rules.yaml`), add GitHub Actions workflows for DB CI, staging migration deployment, and nightly backups, and create matching Freezed Dart data models in each feature's `data/` folder.

Deferred decision honoured:
- **D02 (Revamp R2 check-in / R4 by-when):** No revamp fields added in P02; schema covers the approved MVP only.

---

## Step-by-Step Plan

### 1. Supabase project config & migrations (`supabase/`)
- Run `supabase init` to generate the local Supabase config (`supabase/config.jsonc`), keeping existing `supabase/migrations/` and `supabase/tests/` folders intact and ensuring `seed.sql` is enabled in config.
- Create SQL migrations under `supabase/migrations/`:
  1. `20261213000001_initial_schema.sql`:
     - Helper trigger function `public.set_updated_at()` (`set search_path = ''`) to keep `updated_at = now()` on every update.
     - Six tables, each with `id uuid primary key` (default `gen_random_uuid()` on non-profile tables), `user_id uuid not null references auth.users(id) on delete cascade`, `created_at timestamptz not null default now()`, `updated_at timestamptz not null default now()`, `deleted_at timestamptz`:
       - `public.profiles`: `id = user_id` (both referencing `auth.users(id) on delete cascade`, `check (id = user_id)`), `display_name text`, `time_zone text not null default 'UTC'`, `onboarding_done boolean not null default false`, `theme text not null default 'system'` (`'light' | 'dark' | 'system'`), `notify_task_default_min integer default 10` (`null` or `>= 0`), `notify_morning_enabled boolean not null default true`, `notify_morning_time time not null default time '08:00:00'`, `notify_evening_enabled boolean not null default true`, `notify_evening_time time not null default time '20:00:00'`.
       - `public.labels`: `name text not null`, `colour_key text not null` checked against the 8 Figma palette keys (`'red'`, `'green'`, `'pink'`, `'blue'`, `'yellow'`, `'orange'`, `'grey'`, `'light'`), `sort_order integer not null default 0`. Partial unique index on `(user_id, lower(name)) where deleted_at is null`. Index on `(user_id)`.
       - `public.task_series`: `title text not null`, `label_id uuid references public.labels(id) on delete set null`, `kind text not null` (`'fixed' | 'flexible'`), `start_minute integer` (`null` or between `-1439` and `1439`), `duration_min integer not null` (`> 0`), `rrule text not null`, `starts_on date not null`, `ends_on date` (`null` or `>= starts_on`), `remind_offset_min integer` (`null` or `>= 0`). Index on `(user_id)`.
       - `public.tasks`: `title text not null`, `label_id uuid references public.labels(id) on delete set null`, `kind text not null` (`'fixed' | 'flexible'`), `date date not null`, `start_minute integer` (`null` or between `-1439` and `1439`), `duration_min integer not null` (`> 0`), `remind_offset_min integer` (`null` or `>= 0`), `series_id uuid references public.task_series(id) on delete cascade`, `occurrence_date date`, `is_cancelled boolean not null default false`. Check `(series_id is null) = (occurrence_date is null)`. Partial unique index on `(series_id, occurrence_date) where deleted_at is null and series_id is not null`. Index on `(user_id, date)`.
       - `public.todos`: `title text not null`, `date date not null`, `done_at timestamptz`, `sort_order integer not null default 0`. Index on `(user_id, date)`.
       - `public.dump_tasks`: `title text not null`, `source text not null default 'typed'` (`'typed' | 'voice'`), `sort_order integer not null default 0`, `cleared_at timestamptz`, `cleared_task_id uuid references public.tasks(id) on delete set null`, `cleared_series_id uuid references public.task_series(id) on delete set null`. Checks: cannot link both `cleared_task_id` and `cleared_series_id`; linking either requires `cleared_at is not null`. Index on `(user_id)`.
     - Attach `BEFORE UPDATE` `set_updated_at` trigger to all six tables.
     - Create `public.handle_new_user()` (`security definer`, `set search_path = ''`) and trigger `on_auth_user_created` on `auth.users` to auto-create the `profiles` row on sign-up.
  2. `20261213000002_rls_and_powersync.sql`:
     - Enable RLS on all six tables.
     - Create explicit `SELECT`, `INSERT`, `UPDATE`, `DELETE` policies for `authenticated` on all six tables enforcing `(select auth.uid()) = user_id` (and `with check` on insert/update). `anon` receives no access.
     - Create PostgreSQL logical replication publication `powersync` covering all six public tables for PowerSync sync.

### 2. pgTAP tests (`supabase/tests/`)
- `01_schema_and_constraints.test.sql`: verifies tables, RLS enabled, absence of forbidden columns (`completed`, `available_*`, hex colour fields), `handle_new_user` sign-up trigger, `set_updated_at` trigger, all CHECK and partial UNIQUE constraints across all six tables, indexes, and the `powersync` publication.
- `02_rls_isolation.test.sql`: seeds User A and User B across all six tables, then tests as User A (`authenticated`), User B (`authenticated`), and `anon` that cross-user `SELECT`, `INSERT` (forged `user_id`), `UPDATE`, and `DELETE` are blocked on every single table, while own-row operations succeed.

### 3. Seed data (`supabase/seed.sql`)
- Creates a deterministic demo user in `auth.users` (`demo@planb.app`), updates their auto-created profile (`Asia/Kolkata`, `onboarding_done = true`), creates 5 palette-keyed labels, and populates a realistic day relative to `current_date` / `now()`:
  - Sleep 11:00 PM – 7:00 AM crossing midnight (`start_minute = -60`, `duration_min = 480`, daily `task_series`)
  - Getting Ready (daily `task_series`), Lunch (daily `task_series`)
  - Weekday-repeating Deep Work (`FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR`) with one edited occurrence and one cancelled occurrence in `tasks`
  - One-off timed Fixed task (Gym), untimed Flexible task (`start_minute = null`), and converted Flexible task
  - Todos: one overdue (`current_date - 2`, unticked), today open, today completed, and tomorrow
  - Dump tasks: typed active, voice active, and one cleared linked to its created task

### 4. PowerSync sync rules (`powersync/sync-rules.yaml`)
- Define single `user_data` bucket parameterized by `SELECT request.user_id() AS user_id` syncing all six tables filtered by `user_id = bucket.user_id`, including soft-deleted rows (no `deleted_at IS NULL` filter).

### 5. GitHub Actions workflows & documentation
- `.github/workflows/db-ci.yml`: on `pull_request` and `workflow_dispatch`, installs Supabase CLI, starts local Supabase, runs `supabase db reset`, and runs `supabase test db`.
- `.github/workflows/db-deploy.yml`: on push to `main` (when `supabase/migrations/**` or config changes) and `workflow_dispatch`, pushes migrations to staging via `supabase db push --remote="$STAGING_PROJECT_REF" --password "$SUPABASE_DB_PASSWORD" --yes` using secrets `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `STAGING_PROJECT_REF`.
- `.github/workflows/db-backup.yml`: nightly at `02:00 IST` (`30 20 * * *` UTC) and `workflow_dispatch`, dumps production if `PROD_PROJECT_REF` is configured else staging, gzips and verifies the SQL dump, and uploads as a 30-day private artifact.
- `supabase/README.md`: documents local workflow, migration rules, PowerSync publication, and step-by-step restore instructions (local and remote).

### 6. Dart Freezed data models & unit tests
- Add pure-Dart JSON converters in `lib/core/db/json_converters.dart` (`DateOnlyConverter`, `NullableDateOnlyConverter`, `SqlBoolConverter`, `UtcDateTimeConverter`, `NullableUtcDateTimeConverter`) so models serialize cleanly with both Postgres JSON (`YYYY-MM-DD`, `bool`) and PowerSync SQLite (`0`/`1` booleans).
- Annotate `TaskKind` (`lib/features/tasks/domain/task_kind.dart`) with `@JsonEnum(valueField: 'key')` (keeping it pure Dart).
- Add pure-Dart enums `ThemePreference` (`lib/features/settings/domain/theme_preference.dart`) and `DumpTaskSource` (`lib/features/task_dump/domain/dump_task_source.dart`).
- Create Freezed models mapping exact snake_case DB columns:
  - `lib/features/settings/data/profile_model.dart`
  - `lib/features/settings/data/label_model.dart`
  - `lib/features/tasks/data/task_series_model.dart`
  - `lib/features/tasks/data/task_model.dart`
  - `lib/features/todo/data/todo_model.dart`
  - `lib/features/task_dump/data/dump_task_model.dart`
- Run `build_runner` to generate `.freezed.dart` and `.g.dart` files.
- Add thorough unit tests in `test/features/` verifying snake_case JSON round-trips, SQLite `0`/`1` boolean parsing, nullable fields, negative `start_minute`, and ensuring no forbidden fields (`completed`, `available_*`, hex colour) exist on any model.

### 7. Verification
- Start local Supabase (`supabase start`), run `supabase db reset`, and run `supabase test db` — verify all pgTAP tests pass.
- Test backup & restore locally: dump the seeded local database with `pg_dump` / `supabase db dump`, gzip it, restore into a clean local database/reset, and verify row counts match.
- Run `fvm dart format --output=none --set-exit-if-changed lib test`, `fvm flutter analyze`, and `fvm flutter test`.
- Verify app runs/builds across platforms (iOS simulator, Chrome `--wasm`, Android APK check).
- Write `plan/runner/reports/P02.json` and append P02 entry to `docs/build-log.md`.
