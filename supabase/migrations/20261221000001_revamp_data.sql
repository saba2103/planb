-- PlanB P11 revamp data migration (D02-D09):
--   1. New table public.task_checkins (optional post-task check-ins; silence
--      still counts as completed, tasks are never marked done).
--   2. public.todos.when_slot ('morning' | 'afternoon' | 'evening' | 'any').
--   3. public.dump_tasks.when_slot ('morning' | 'afternoon' | 'evening' | 'later')
--      and public.dump_tasks.due_date ("by when").
--   4. public.profiles revamp settings: countdown_format, evening_dump_enabled,
--      new_week_prompt_enabled, checkin_enabled, slack_note_enabled, week_start.
--   5. RLS policies and PowerSync replication for task_checkins.

-- 1. task_checkins
create table public.task_checkins (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  task_id uuid references public.tasks (id) on delete cascade,
  series_id uuid references public.task_series (id) on delete cascade,
  occurrence_date date,
  outcome text not null
    check (outcome in ('as_planned', 'skipped', 'ran_over')),
  actual_duration_min integer
    check (actual_duration_min is null or actual_duration_min > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  constraint task_checkins_target_check check (
    (task_id is not null and series_id is null)
    or (task_id is null and series_id is not null and occurrence_date is not null)
  ),
  constraint task_checkins_ran_over_requires_actual check (
    outcome <> 'ran_over'
    or (actual_duration_min is not null and actual_duration_min > 0)
  )
);

-- One live check-in per single task or repeating series occurrence.
create unique index task_checkins_task_active_uidx
  on public.task_checkins (task_id)
  where deleted_at is null and task_id is not null;

create unique index task_checkins_series_occurrence_active_uidx
  on public.task_checkins (series_id, occurrence_date)
  where deleted_at is null and series_id is not null;

create index task_checkins_user_date_idx
  on public.task_checkins (user_id, occurrence_date);

create index task_checkins_series_id_idx
  on public.task_checkins (series_id)
  where series_id is not null;

create trigger task_checkins_set_updated_at
  before update on public.task_checkins
  for each row execute function public.set_updated_at();

alter table public.task_checkins enable row level security;

create policy "task_checkins_select_own"
  on public.task_checkins for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "task_checkins_insert_own"
  on public.task_checkins for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "task_checkins_update_own"
  on public.task_checkins for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "task_checkins_delete_own"
  on public.task_checkins for delete
  to authenticated
  using ((select auth.uid()) = user_id);

alter publication powersync add table public.task_checkins;

-- 2. todos: optional when_slot
alter table public.todos
  add column when_slot text
    check (
      when_slot is null
      or when_slot in ('morning', 'afternoon', 'evening', 'any')
    );

-- 3. dump_tasks: optional when_slot and due_date ("by when")
alter table public.dump_tasks
  add column when_slot text
    check (
      when_slot is null
      or when_slot in ('morning', 'afternoon', 'evening', 'later')
    ),
  add column due_date date;

-- 4. profiles: countdown format, nudges, and week_start
alter table public.profiles
  add column countdown_format text not null default 'decimal'
    check (countdown_format in ('decimal', 'hm', 'off')),
  add column evening_dump_enabled boolean not null default true,
  add column new_week_prompt_enabled boolean not null default true,
  add column checkin_enabled boolean not null default true,
  add column slack_note_enabled boolean not null default true,
  add column week_start text not null default 'monday'
    check (week_start in ('monday', 'sunday'));
