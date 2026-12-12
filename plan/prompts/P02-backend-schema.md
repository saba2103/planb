# P02 · Supabase schema, RLS, tests and nightly backup
**Phase 2 · Backend.** **Needs:** P00, Saba's Supabase staging project. **Revamp dependency:** ⚠️ two revamp ideas would add fields (R2 "How did it go" check-in, R4 dump "by when"). Finish the revamp review before running this, or run it as is and add a migration later.

~~~text
Read AGENTS.md, docs/decisions.md and docs/planb-tech-stack.md sections 4, 5, 6, 7 and 10. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: the database for PlanB, defined entirely as SQL migrations in the repo, protected by row level security, with tests proving one user can never see another's data, and a nightly backup because the Supabase free plan has none.

Build (in supabase/):
1. `supabase init` config and migrations for these tables. Every table: id uuid primary key (generated on the device, no default needed but allow gen_random_uuid() as fallback), user_id uuid not null references auth.users on delete cascade, created_at, updated_at (trigger keeps it current), deleted_at nullable (soft delete).
   - profiles: id = auth user id, display_name, time_zone (IANA string), onboarding_done bool, theme (light/dark/system), notify_task_default_min int default 10, notify_morning_enabled bool default true, notify_morning_time time default 08:00, notify_evening_enabled bool default true, notify_evening_time time default 20:00.
   - labels: name, colour_key text (palette key such as 'blue', check constraint on the allowed keys), sort_order. Unique (user_id, lower(name)) where deleted_at is null.
   - task_series: title, label_id nullable, kind ('fixed'|'flexible'), start_minute int nullable (may be negative, down to -1439, for tasks that start the evening before), duration_min int > 0, rrule text not null, starts_on date, ends_on date nullable, remind_offset_min int nullable (null = no reminder).
   - tasks: title, label_id nullable, kind, date, start_minute nullable, duration_min, remind_offset_min nullable, series_id nullable, occurrence_date nullable, is_cancelled bool default false. Check: series_id and occurrence_date are both null or both set. Unique (series_id, occurrence_date) where deleted_at is null.
   - todos: title, date, done_at nullable, sort_order.
   - dump_tasks: title, source ('typed'|'voice'), sort_order, cleared_at nullable, cleared_task_id nullable, cleared_series_id nullable.
   - Indexes for (user_id, date) on tasks and todos, (user_id) on series and labels.
2. RLS on every table: select/insert/update/delete only where user_id = auth.uid(). A trigger creates the profiles row on sign-up.
3. RLS tests with pgTAP in supabase/tests/: for every table, user A cannot select, update or delete user B's rows, and cannot insert a row with B's user_id. Also check constraint tests.
4. seed.sql with a demo user's realistic day (sleep 11 PM to 7 AM crossing midnight, getting ready, work, gym, lunch, an untimed flexible task, a weekday-repeating series with one cancelled and one edited occurrence, todos with one overdue, dump tasks with one cleared). Use current dates relative to now().
5. powersync/sync-rules.yaml: one bucket per user syncing all six tables filtered by user_id (see PowerSync's Supabase guide). Include soft-deleted rows so deletes reach other devices.
6. GitHub Actions:
   - `db-ci.yml` on pull requests: start local Supabase, apply migrations, run pgTAP tests.
   - `db-deploy.yml` on merge to main: `supabase db push` to staging (secrets: SUPABASE_ACCESS_TOKEN, SUPABASE_DB_PASSWORD, STAGING_PROJECT_REF).
   - `db-backup.yml` nightly at 02:00 IST: pg_dump the production database (when a PROD_PROJECT_REF secret exists, else staging), gzip, upload as a private artifact kept 30 days or to a private storage bucket. Document how to restore in supabase/README.md.
7. Dart side: freezed models for each table in the matching feature's data/ folder, mapping snake_case columns.

Out of scope: the PowerSync client and any UI.

Acceptance criteria:
- [ ] `supabase db reset` locally applies all migrations and the seed without errors.
- [ ] pgTAP tests pass in CI and cover every table for cross-user read, write, update and delete.
- [ ] Migrations are applied to the staging project by CI, never by hand.
- [ ] Backup workflow runs on manual trigger and produces a restorable dump (test a restore into local Supabase and note it in the build log).
- [ ] No table stores completed, available time or colours as hex.
- [ ] plan/runner/reports/P02.json is written and docs/build-log.md has a P02 entry.
~~~
