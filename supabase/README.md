# PlanB Supabase Backend

All database schema, Row Level Security (RLS) policies, triggers, and tests live as SQL files in this directory. **Never edit the hosted staging or production schema by hand** — migrations are applied exclusively through `.github/workflows/db-deploy.yml` on merge to `main`.

## Directory Layout

- `config.jsonc` — Local Supabase CLI configuration (`supabase init`).
- `migrations/` — Versioned SQL migrations:
  - `20261213000001_initial_schema.sql` — Tables (`profiles`, `labels`, `task_series`, `tasks`, `todos`, `dump_tasks`), constraints, indexes, `set_updated_at` triggers, and `handle_new_user` sign-up trigger.
  - `20261213000002_rls_and_powersync.sql` — Per-table RLS policies (`user_id = auth.uid()`) and the `powersync` logical replication publication.
- `tests/` — pgTAP tests (`01_schema_and_constraints.test.sql`, `02_rls_isolation.test.sql`).
- `seed.sql` — Realistic demo user (`demo@planb.app`) using dates relative to `current_date` / `now()`.
- `../powersync/sync-config.yaml` — PowerSync Sync Streams config syncing all seven tables per user (including soft-deleted rows).

## Local Development

Prerequisites: Docker Desktop running and Supabase CLI (`v3.6.0+`).

```bash
# Start local Postgres, Auth (GoTrue), PostgREST, and Kong
supabase start -x studio,mailpit,imgproxy,edge-runtime,logflare,vector,storage-api,realtime,supavisor

# Reset local DB, apply all migrations, and run seed.sql
supabase db reset --yes

# Run pgTAP schema, constraint, and RLS isolation tests
supabase test db

# Stop local containers when finished
supabase stop
```

## GitHub Actions Workflows & Required Secrets

| Workflow | Trigger | Required Repository Secrets |
|---|---|---|
| `.github/workflows/db-ci.yml` | Pull requests, manual dispatch | None (runs against local Docker Supabase) |
| `.github/workflows/db-deploy.yml` | Push to `main` (migration/config changes), manual dispatch | `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `STAGING_PROJECT_REF` |
| `.github/workflows/db-backup.yml` | Nightly at 02:00 IST (`30 20 * * *` UTC), manual dispatch | `SUPABASE_ACCESS_TOKEN`, `STAGING_PROJECT_REF`, `SUPABASE_DB_PASSWORD` (plus `PROD_PROJECT_REF` and `PROD_DB_PASSWORD` when production exists) |

## Nightly Backups & How to Restore

Because Supabase's free plan does not include automated backups, `.github/workflows/db-backup.yml` runs nightly at **02:00 IST** (and on manual `workflow_dispatch`), dumps `roles.sql.gz`, `schema.sql.gz`, and `data.sql.gz` via `supabase db dump` (`pg_dump`), verifies the gzip archives, and stores them as a **private GitHub Actions artifact retained for 30 days**.

### 1. Download a Backup Artifact

1. Open GitHub → **Actions** → **DB Nightly Backup**.
2. Select the target run (`planb-db-backup-prod-YYYY-MM-DD` or `planb-db-backup-staging-YYYY-MM-DD`).
3. Download and unzip the artifact locally into a temporary folder (for example `/tmp/planb-restore/`), which contains `roles.sql.gz`, `schema.sql.gz`, and `data.sql.gz`.

### 2. Test-Restore into Local Supabase (Recommended Before Any Prod Restore)

```bash
# 1. Start local Supabase and apply the exact repo migrations WITHOUT seed data
supabase start -x studio,mailpit,imgproxy,edge-runtime,logflare,vector,storage-api,realtime,supavisor
supabase db reset --no-seed --yes

# 2. Restore the data dump (data.sql sets session_replication_role = replica
#    so auth.users and public.* rows restore cleanly without duplicate trigger inserts)
export LOCAL_DB_URL="postgresql://postgres:postgres@127.0.0.1:54322/postgres"
gunzip -c /tmp/planb-restore/data.sql.gz | psql "$LOCAL_DB_URL" -v ON_ERROR_STOP=1

# 3. Verify restored row counts
psql "$LOCAL_DB_URL" -c "
  select
    (select count(*) from auth.users) as users,
    (select count(*) from public.profiles) as profiles,
    (select count(*) from public.labels) as labels,
    (select count(*) from public.task_series) as task_series,
    (select count(*) from public.tasks) as tasks,
    (select count(*) from public.todos) as todos,
    (select count(*) from public.dump_tasks) as dump_tasks;
"
```

### 3. Restore into a Hosted Supabase Project (Disaster Recovery)

1. Provision a clean Supabase project (or reset the target project to an empty database) and push the matching migrations via CI (`db-deploy.yml`) or apply `schema.sql.gz`:
   ```bash
   # If restoring into a blank Postgres database that does not have migrations applied:
   gunzip -c /tmp/planb-restore/schema.sql.gz | psql "$TARGET_DB_URL" -v ON_ERROR_STOP=1
   ```
2. Restore the data archive (use the Supabase **Session Pooler** or direct Postgres connection string from the Supabase Dashboard → Project Settings → Database):
   ```bash
   gunzip -c /tmp/planb-restore/data.sql.gz | psql "$TARGET_DB_URL" -v ON_ERROR_STOP=1
   ```
3. Verify row counts, check `select * from pg_publication_tables where pubname = 'powersync';`, and confirm PowerSync reconnects cleanly.
4. Remove temporary local dump files (`rm -rf /tmp/planb-restore`).
