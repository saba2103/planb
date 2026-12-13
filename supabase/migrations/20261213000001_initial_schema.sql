-- PlanB initial schema: core tables, constraints, indexes, and triggers.
-- Rules (see AGENTS.md and docs/decisions.md):
--   - Every table uses device-generated UUID ids (gen_random_uuid() fallback),
--     user_id referencing auth.users(id), created_at, updated_at, and deleted_at.
--   - Wall-clock time storage: date + nullable start_minute (-1439..1439) + duration_min.
--   - Never store calculated values (completed, available time, free slots, overdue)
--     or hex colours (labels own palette keys resolved per theme on the client).

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- 1. profiles (one row per auth user; id = user_id = auth.users.id)
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  user_id uuid not null unique references auth.users (id) on delete cascade,
  display_name text,
  time_zone text not null default 'UTC'
    check (char_length(trim(time_zone)) > 0),
  onboarding_done boolean not null default false,
  theme text not null default 'system'
    check (theme in ('light', 'dark', 'system')),
  notify_task_default_min integer default 10
    check (notify_task_default_min is null or notify_task_default_min >= 0),
  notify_morning_enabled boolean not null default true,
  notify_morning_time time without time zone not null default time '08:00:00',
  notify_evening_enabled boolean not null default true,
  notify_evening_time time without time zone not null default time '20:00:00',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  constraint profiles_id_matches_user_id check (id = user_id)
);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Auto-create profile row when a user signs up via Supabase Auth.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, user_id, display_name)
  values (
    new.id,
    new.id,
    nullif(
      trim(
        coalesce(
          new.raw_user_meta_data ->> 'full_name',
          new.raw_user_meta_data ->> 'name',
          ''
        )
      ),
      ''
    )
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. labels (each label owns a palette key, never a hex colour)
create table public.labels (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null check (char_length(trim(name)) > 0),
  colour_key text not null check (
    colour_key in (
      'red',
      'green',
      'pink',
      'blue',
      'yellow',
      'orange',
      'grey',
      'light'
    )
  ),
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create unique index labels_user_name_active_uidx
  on public.labels (user_id, lower(name))
  where deleted_at is null;

create index labels_user_id_idx
  on public.labels (user_id);

create trigger labels_set_updated_at
  before update on public.labels
  for each row execute function public.set_updated_at();

-- 3. task_series (repeating task rules expanded on device with rrule)
create table public.task_series (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (char_length(trim(title)) > 0),
  label_id uuid references public.labels (id) on delete set null,
  kind text not null check (kind in ('fixed', 'flexible')),
  start_minute integer
    check (start_minute is null or (start_minute >= -1439 and start_minute <= 1439)),
  duration_min integer not null check (duration_min > 0),
  rrule text not null check (char_length(trim(rrule)) > 0),
  starts_on date not null,
  ends_on date,
  remind_offset_min integer
    check (remind_offset_min is null or remind_offset_min >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  constraint task_series_ends_after_starts
    check (ends_on is null or ends_on >= starts_on)
);

create index task_series_user_id_idx
  on public.task_series (user_id);

create trigger task_series_set_updated_at
  before update on public.task_series
  for each row execute function public.set_updated_at();

-- 4. tasks (one-off tasks and single-occurrence overrides/cancellations)
create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (char_length(trim(title)) > 0),
  label_id uuid references public.labels (id) on delete set null,
  kind text not null check (kind in ('fixed', 'flexible')),
  date date not null,
  start_minute integer
    check (start_minute is null or (start_minute >= -1439 and start_minute <= 1439)),
  duration_min integer not null check (duration_min > 0),
  remind_offset_min integer
    check (remind_offset_min is null or remind_offset_min >= 0),
  series_id uuid references public.task_series (id) on delete cascade,
  occurrence_date date,
  is_cancelled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  constraint tasks_series_occurrence_pair
    check ((series_id is null) = (occurrence_date is null))
);

create unique index tasks_series_occurrence_active_uidx
  on public.tasks (series_id, occurrence_date)
  where deleted_at is null and series_id is not null;

create index tasks_user_date_idx
  on public.tasks (user_id, date);

create index tasks_series_id_idx
  on public.tasks (series_id)
  where series_id is not null;

create trigger tasks_set_updated_at
  before update on public.tasks
  for each row execute function public.set_updated_at();

-- 5. todos (date-scoped checklist items; never count against the 24h budget)
create table public.todos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (char_length(trim(title)) > 0),
  date date not null,
  done_at timestamptz,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index todos_user_date_idx
  on public.todos (user_id, date);

create trigger todos_set_updated_at
  before update on public.todos
  for each row execute function public.set_updated_at();

-- 6. dump_tasks (Task Dump and Voice Dump items; cleared, never deleted on convert)
create table public.dump_tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (char_length(trim(title)) > 0),
  source text not null default 'typed' check (source in ('typed', 'voice')),
  sort_order integer not null default 0,
  cleared_at timestamptz,
  cleared_task_id uuid references public.tasks (id) on delete set null,
  cleared_series_id uuid references public.task_series (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  constraint dump_tasks_single_cleared_target
    check (not (cleared_task_id is not null and cleared_series_id is not null)),
  constraint dump_tasks_cleared_link_requires_cleared_at
    check (
      (cleared_task_id is null and cleared_series_id is null)
      or cleared_at is not null
    )
);

create index dump_tasks_user_id_idx
  on public.dump_tasks (user_id);

create trigger dump_tasks_set_updated_at
  before update on public.dump_tasks
  for each row execute function public.set_updated_at();
