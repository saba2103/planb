begin;

select plan(20);

-- P15 (Saba, 22 Dec 2026): dump_tasks.duration_min (Q38/Q28) and the sleep
-- flag on task_series / tasks (Q37).

-- 1. Columns
select has_column('public', 'dump_tasks', 'duration_min', 'dump_tasks.duration_min exists');
select col_type_is('public', 'dump_tasks', 'duration_min', 'integer', 'dump_tasks.duration_min is integer');
select col_is_null('public', 'dump_tasks', 'duration_min', 'dump_tasks.duration_min is nullable');
select has_column('public', 'task_series', 'is_sleep', 'task_series.is_sleep exists');
select col_type_is('public', 'task_series', 'is_sleep', 'boolean', 'task_series.is_sleep is boolean');
select col_is_null('public', 'task_series', 'is_sleep', 'task_series.is_sleep is nullable');
select has_column('public', 'tasks', 'is_sleep', 'tasks.is_sleep exists');
select col_type_is('public', 'tasks', 'is_sleep', 'boolean', 'tasks.is_sleep is boolean');

-- Two users with one row each.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '00000000-0000-0000-0000-000000000000',
    '70000000-0000-4000-8000-00000000000a',
    'authenticated', 'authenticated', 'p15-a@planb.test', 'hash', now(),
    '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '80000000-0000-4000-8000-00000000000b',
    'authenticated', 'authenticated', 'p15-b@planb.test', 'hash', now(),
    '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
  );

insert into public.task_series (
  id, user_id, title, kind, start_minute, duration_min, rrule, starts_on, is_sleep
) values
  ('71000000-0000-4000-8000-00000000000a', '70000000-0000-4000-8000-00000000000a',
   'Sleep', 'fixed', -60, 480, 'FREQ=DAILY', current_date, true),
  ('81000000-0000-4000-8000-00000000000b', '80000000-0000-4000-8000-00000000000b',
   'Sleep', 'fixed', -60, 480, 'FREQ=DAILY', current_date, true);

insert into public.dump_tasks (id, user_id, title, source, duration_min) values
  ('72000000-0000-4000-8000-00000000000a', '70000000-0000-4000-8000-00000000000a', 'Dump A', 'typed', 30),
  ('82000000-0000-4000-8000-00000000000b', '80000000-0000-4000-8000-00000000000b', 'Dump B', 'typed', 45);

-- 2. Constraints and defaults
select throws_ok(
  $$ update public.dump_tasks set duration_min = 0 where id = '72000000-0000-4000-8000-00000000000a' $$,
  '23514', null, 'dump_tasks rejects duration_min = 0'
);
select throws_ok(
  $$ update public.dump_tasks set duration_min = -15 where id = '72000000-0000-4000-8000-00000000000a' $$,
  '23514', null, 'dump_tasks rejects negative duration_min'
);
select lives_ok(
  $$ update public.dump_tasks set duration_min = null where id = '72000000-0000-4000-8000-00000000000a' $$,
  'dump_tasks accepts clearing duration_min'
);
select is(
  (select duration_min from public.dump_tasks where id = '72000000-0000-4000-8000-00000000000a'),
  null,
  'cleared dump duration reads back as null'
);
select lives_ok(
  $$
    insert into public.tasks (user_id, title, kind, date, start_minute, duration_min, is_sleep)
    values ('70000000-0000-4000-8000-00000000000a', 'Rest', 'fixed', current_date, -60, 480, true)
  $$,
  'tasks accepts is_sleep on a one-off task'
);

-- 3. RLS as User A
set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"70000000-0000-4000-8000-00000000000a","role":"authenticated"}',
  true
);

with updated as (
  update public.dump_tasks set duration_min = 60
  where id = '72000000-0000-4000-8000-00000000000a' returning id
)
select is((select count(*)::int from updated), 1, 'User A can set duration on own dump task');

with updated as (
  update public.dump_tasks set duration_min = 5
  where id = '82000000-0000-4000-8000-00000000000b' returning id
)
select is((select count(*)::int from updated), 0, 'User A cannot set duration on User B dump task');

with updated as (
  update public.task_series set title = 'Rest'
  where id = '71000000-0000-4000-8000-00000000000a' returning is_sleep
)
select is((select is_sleep from updated), true, 'Renaming own sleep series keeps is_sleep');

with updated as (
  update public.task_series set is_sleep = false
  where id = '81000000-0000-4000-8000-00000000000b' returning id
)
select is((select count(*)::int from updated), 0, 'User A cannot change User B is_sleep');

select is(
  (select count(*)::int from public.task_series where is_sleep),
  1,
  'User A only sees own sleep series'
);

-- 4. User B rows intact
reset role;
select set_config('request.jwt.claims', '', true);

select is(
  (select duration_min from public.dump_tasks where id = '82000000-0000-4000-8000-00000000000b'),
  45,
  'User B dump duration intact'
);
select is(
  (select is_sleep from public.task_series where id = '81000000-0000-4000-8000-00000000000b'),
  true,
  'User B sleep flag intact'
);

select * from finish();

rollback;
