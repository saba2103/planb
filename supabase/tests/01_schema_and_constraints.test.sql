begin;

select plan(42);

-- 1. Core tables exist and have RLS enabled.
select has_table('public', 'profiles', 'profiles table exists');
select has_table('public', 'labels', 'labels table exists');
select has_table('public', 'task_series', 'task_series table exists');
select has_table('public', 'tasks', 'tasks table exists');
select has_table('public', 'todos', 'todos table exists');
select has_table('public', 'dump_tasks', 'dump_tasks table exists');

select is(
  (
    select count(*)::int
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname in ('profiles', 'labels', 'task_series', 'tasks', 'todos', 'dump_tasks')
      and c.relrowsecurity = true
  ),
  6,
  'all six PlanB tables have RLS enabled'
);

-- 2. No table stores calculated values (completed, available time) or hex colours.
select is(
  (
    select count(*)::int
    from information_schema.columns
    where table_schema = 'public'
      and table_name in ('profiles', 'labels', 'task_series', 'tasks', 'todos', 'dump_tasks')
      and column_name in (
        'completed',
        'is_completed',
        'completed_at',
        'available_min',
        'available_minutes',
        'available_time',
        'colour_hex',
        'color_hex',
        'hex_colour',
        'hex_color'
      )
  ),
  0,
  'no table stores completed, available time, or hex colour columns'
);

-- 3. Required indexes exist.
select has_index('public', 'tasks', 'tasks_user_date_idx', 'tasks has (user_id, date) index');
select has_index('public', 'todos', 'todos_user_date_idx', 'todos has (user_id, date) index');
select has_index('public', 'task_series', 'task_series_user_id_idx', 'task_series has (user_id) index');
select has_index('public', 'labels', 'labels_user_id_idx', 'labels has (user_id) index');

-- 4. PowerSync publication covers all six tables.
select is(
  (
    select count(*)::int
    from pg_publication_tables
    where pubname = 'powersync'
      and schemaname = 'public'
      and tablename in ('profiles', 'labels', 'task_series', 'tasks', 'todos', 'dump_tasks')
  ),
  6,
  'powersync publication includes all six PlanB tables'
);

-- 5. Sign-up trigger creates profile with expected defaults.
insert into auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at
) values (
  '00000000-0000-0000-0000-000000000000',
  'aaaaaaaa-0001-4000-8000-000000000001',
  'authenticated',
  'authenticated',
  'constraints-a@planb.test',
  'not-a-real-hash',
  now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"Maya"}'::jsonb,
  now(),
  now()
);

select is(
  (select display_name from public.profiles where id = 'aaaaaaaa-0001-4000-8000-000000000001'),
  'Maya',
  'handle_new_user trigger creates profile with display_name from metadata'
);

select is(
  (select user_id from public.profiles where id = 'aaaaaaaa-0001-4000-8000-000000000001'),
  'aaaaaaaa-0001-4000-8000-000000000001'::uuid,
  'handle_new_user sets profile user_id = id'
);

select is(
  (select theme from public.profiles where id = 'aaaaaaaa-0001-4000-8000-000000000001'),
  'system',
  'profile defaults theme to system'
);

select is(
  (select notify_task_default_min from public.profiles where id = 'aaaaaaaa-0001-4000-8000-000000000001'),
  10,
  'profile defaults notify_task_default_min to 10'
);

select is(
  (select notify_morning_time from public.profiles where id = 'aaaaaaaa-0001-4000-8000-000000000001'),
  time '08:00:00',
  'profile defaults notify_morning_time to 08:00'
);

select is(
  (select notify_evening_time from public.profiles where id = 'aaaaaaaa-0001-4000-8000-000000000001'),
  time '20:00:00',
  'profile defaults notify_evening_time to 20:00'
);

-- 6. updated_at trigger advances updated_at on update.
update public.profiles
set updated_at = '2020-01-01T00:00:00Z'
where id = 'aaaaaaaa-0001-4000-8000-000000000001';

select ok(
  (select updated_at > '2025-01-01T00:00:00Z'::timestamptz
   from public.profiles
   where id = 'aaaaaaaa-0001-4000-8000-000000000001'),
  'set_updated_at trigger keeps updated_at current on update'
);

-- 7. profiles constraints.
select throws_ok(
  $$
    update public.profiles
    set theme = 'sepia'
    where id = 'aaaaaaaa-0001-4000-8000-000000000001'
  $$,
  '23514',
  null,
  'profiles rejects invalid theme value'
);

select throws_ok(
  $$
    update public.profiles
    set notify_task_default_min = -5
    where id = 'aaaaaaaa-0001-4000-8000-000000000001'
  $$,
  '23514',
  null,
  'profiles rejects negative notify_task_default_min'
);

-- 8. labels constraints & partial unique index.
select lives_ok(
  $$
    insert into public.labels (id, user_id, name, colour_key, sort_order)
    values (
      'bbbbbbbb-0001-4000-8000-000000000001',
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Work',
      'blue',
      0
    )
  $$,
  'labels accepts valid palette colour_key'
);

select throws_ok(
  $$
    insert into public.labels (user_id, name, colour_key)
    values ('aaaaaaaa-0001-4000-8000-000000000001', 'BadHex', '#002DFF')
  $$,
  '23514',
  null,
  'labels rejects hex colour in colour_key'
);

select throws_ok(
  $$
    insert into public.labels (user_id, name, colour_key)
    values ('aaaaaaaa-0001-4000-8000-000000000001', 'work', 'green')
  $$,
  '23505',
  null,
  'labels rejects case-insensitive duplicate active name for same user'
);

update public.labels
set deleted_at = now()
where id = 'bbbbbbbb-0001-4000-8000-000000000001';

select lives_ok(
  $$
    insert into public.labels (id, user_id, name, colour_key)
    values (
      'bbbbbbbb-0001-4000-8000-000000000002',
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Work',
      'blue'
    )
  $$,
  'labels allows reusing a name after soft delete'
);

-- 9. task_series constraints.
select lives_ok(
  $$
    insert into public.task_series (
      id, user_id, title, label_id, kind, start_minute, duration_min, rrule, starts_on
    ) values (
      'cccccccc-0001-4000-8000-000000000001',
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Sleep',
      'bbbbbbbb-0001-4000-8000-000000000002',
      'fixed',
      -60,
      480,
      'FREQ=DAILY',
      current_date
    )
  $$,
  'task_series accepts negative start_minute (-60) for midnight-crossing tasks'
);

select throws_ok(
  $$
    insert into public.task_series (
      user_id, title, kind, start_minute, duration_min, rrule, starts_on
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Too early',
      'fixed',
      -1440,
      60,
      'FREQ=DAILY',
      current_date
    )
  $$,
  '23514',
  null,
  'task_series rejects start_minute < -1439'
);

select throws_ok(
  $$
    insert into public.task_series (
      user_id, title, kind, start_minute, duration_min, rrule, starts_on
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Zero duration',
      'fixed',
      480,
      0,
      'FREQ=DAILY',
      current_date
    )
  $$,
  '23514',
  null,
  'task_series rejects duration_min <= 0'
);

select throws_ok(
  $$
    insert into public.task_series (
      user_id, title, kind, duration_min, rrule, starts_on
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Bad kind',
      'negotiable',
      30,
      'FREQ=DAILY',
      current_date
    )
  $$,
  '23514',
  null,
  'task_series rejects invalid kind (e.g. negotiable)'
);

select throws_ok(
  $$
    insert into public.task_series (
      user_id, title, kind, duration_min, rrule, starts_on, ends_on
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Backwards range',
      'flexible',
      30,
      'FREQ=DAILY',
      current_date,
      current_date - 1
    )
  $$,
  '23514',
  null,
  'task_series rejects ends_on before starts_on'
);

-- 10. tasks constraints & partial unique index on (series_id, occurrence_date).
select lives_ok(
  $$
    insert into public.tasks (
      id, user_id, title, kind, date, start_minute, duration_min
    ) values (
      'dddddddd-0001-4000-8000-000000000001',
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Untimed flexible task',
      'flexible',
      current_date,
      null,
      45
    )
  $$,
  'tasks accepts untimed task (start_minute null) with both series_id and occurrence_date null'
);

select throws_ok(
  $$
    insert into public.tasks (
      user_id, title, kind, date, duration_min, series_id, occurrence_date
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Half series',
      'fixed',
      current_date,
      60,
      'cccccccc-0001-4000-8000-000000000001',
      null
    )
  $$,
  '23514',
  null,
  'tasks rejects series_id set without occurrence_date'
);

select throws_ok(
  $$
    insert into public.tasks (
      user_id, title, kind, date, duration_min, series_id, occurrence_date
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Half occurrence',
      'fixed',
      current_date,
      60,
      null,
      current_date
    )
  $$,
  '23514',
  null,
  'tasks rejects occurrence_date set without series_id'
);

select lives_ok(
  $$
    insert into public.tasks (
      id, user_id, title, kind, date, start_minute, duration_min, series_id, occurrence_date
    ) values (
      'dddddddd-0001-4000-8000-000000000002',
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Sleep edited',
      'fixed',
      current_date,
      -30,
      450,
      'cccccccc-0001-4000-8000-000000000001',
      current_date
    )
  $$,
  'tasks accepts exception row with both series_id and occurrence_date set'
);

select throws_ok(
  $$
    insert into public.tasks (
      user_id, title, kind, date, duration_min, series_id, occurrence_date
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Duplicate occurrence',
      'fixed',
      current_date,
      450,
      'cccccccc-0001-4000-8000-000000000001',
      current_date
    )
  $$,
  '23505',
  null,
  'tasks rejects duplicate active (series_id, occurrence_date)'
);

update public.tasks
set deleted_at = now()
where id = 'dddddddd-0001-4000-8000-000000000002';

select lives_ok(
  $$
    insert into public.tasks (
      user_id, title, kind, date, duration_min, series_id, occurrence_date, is_cancelled
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Sleep cancelled',
      'fixed',
      current_date,
      480,
      'cccccccc-0001-4000-8000-000000000001',
      current_date,
      true
    )
  $$,
  'tasks allows replacing a soft-deleted (series_id, occurrence_date) exception row'
);

-- 11. todos constraints.
select throws_ok(
  $$
    insert into public.todos (user_id, title, date)
    values ('aaaaaaaa-0001-4000-8000-000000000001', '   ', current_date)
  $$,
  '23514',
  null,
  'todos rejects blank title'
);

-- 12. dump_tasks constraints.
select throws_ok(
  $$
    insert into public.dump_tasks (user_id, title, source)
    values ('aaaaaaaa-0001-4000-8000-000000000001', 'Voice note', 'audio')
  $$,
  '23514',
  null,
  'dump_tasks rejects invalid source value'
);

select throws_ok(
  $$
    insert into public.dump_tasks (
      user_id, title, source, cleared_at, cleared_task_id, cleared_series_id
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Both targets',
      'typed',
      now(),
      'dddddddd-0001-4000-8000-000000000001',
      'cccccccc-0001-4000-8000-000000000001'
    )
  $$,
  '23514',
  null,
  'dump_tasks rejects setting both cleared_task_id and cleared_series_id'
);

select throws_ok(
  $$
    insert into public.dump_tasks (
      user_id, title, source, cleared_task_id
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Missing cleared_at',
      'typed',
      'dddddddd-0001-4000-8000-000000000001'
    )
  $$,
  '23514',
  null,
  'dump_tasks rejects cleared_task_id without cleared_at'
);

select lives_ok(
  $$
    insert into public.dump_tasks (
      user_id, title, source, cleared_at, cleared_task_id
    ) values (
      'aaaaaaaa-0001-4000-8000-000000000001',
      'Valid cleared dump task',
      'voice',
      now(),
      'dddddddd-0001-4000-8000-000000000001'
    )
  $$,
  'dump_tasks accepts cleared voice task linked to a single task'
);

select * from finish();

rollback;
