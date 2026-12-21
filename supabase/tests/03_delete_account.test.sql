begin;

select plan(19);

-- Seed two isolated users (User A and User B) and data in all seven tables.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '00000000-0000-0000-0000-000000000000',
    '30000000-0000-4000-8000-00000000000a',
    'authenticated', 'authenticated', 'delete-a@planb.test', 'hash', now(),
    '{"provider":"google","providers":["google"]}'::jsonb, '{"full_name":"Delete A"}'::jsonb,
    now(), now()
  ),
  (
    '00000000-0000-4000-8000-000000000000',
    '40000000-0000-4000-8000-00000000000b',
    'authenticated', 'authenticated', 'keep-b@planb.test', 'hash', now(),
    '{"provider":"apple","providers":["apple"]}'::jsonb, '{"full_name":"Keep B"}'::jsonb,
    now(), now()
  );

insert into public.labels (id, user_id, name, colour_key, sort_order) values
  ('31000000-0000-4000-8000-00000000000a', '30000000-0000-4000-8000-00000000000a', 'Work A', 'blue', 0),
  ('41000000-0000-4000-8000-00000000000b', '40000000-0000-4000-8000-00000000000b', 'Work B', 'green', 0);

insert into public.task_series (
  id, user_id, title, label_id, kind, start_minute, duration_min, rrule, starts_on
) values
  (
    '32000000-0000-4000-8000-00000000000a',
    '30000000-0000-4000-8000-00000000000a',
    'Sleep A', '31000000-0000-4000-8000-00000000000a',
    'fixed', -60, 480, 'FREQ=DAILY', current_date
  ),
  (
    '42000000-0000-4000-8000-00000000000b',
    '40000000-0000-4000-8000-00000000000b',
    'Sleep B', '41000000-0000-4000-8000-00000000000b',
    'fixed', -60, 480, 'FREQ=DAILY', current_date
  );

insert into public.tasks (
  id, user_id, title, label_id, kind, date, start_minute, duration_min
) values
  (
    '33000000-0000-4000-8000-00000000000a',
    '30000000-0000-4000-8000-00000000000a',
    'Task A', '31000000-0000-4000-8000-00000000000a',
    'flexible', current_date, 600, 60
  ),
  (
    '43000000-0000-4000-8000-00000000000b',
    '40000000-0000-4000-8000-00000000000b',
    'Task B', '41000000-0000-4000-8000-00000000000b',
    'flexible', current_date, 660, 60
  );

insert into public.todos (id, user_id, title, date, sort_order) values
  ('34000000-0000-4000-8000-00000000000a', '30000000-0000-4000-8000-00000000000a', 'Todo A', current_date, 0),
  ('44000000-0000-4000-8000-00000000000b', '40000000-0000-4000-8000-00000000000b', 'Todo B', current_date, 0);

insert into public.dump_tasks (id, user_id, title, source, sort_order) values
  ('35000000-0000-4000-8000-00000000000a', '30000000-0000-4000-8000-00000000000a', 'Dump A', 'typed', 0),
  ('45000000-0000-4000-8000-00000000000b', '40000000-0000-4000-8000-00000000000b', 'Dump B', 'voice', 0);

insert into public.task_checkins (id, user_id, task_id, occurrence_date, outcome) values
  (
    '36000000-0000-4000-8000-00000000000a',
    '30000000-0000-4000-8000-00000000000a',
    '33000000-0000-4000-8000-00000000000a',
    current_date,
    'as_planned'
  ),
  (
    '46000000-0000-4000-8000-00000000000b',
    '40000000-0000-4000-8000-00000000000b',
    '43000000-0000-4000-8000-00000000000b',
    current_date,
    'skipped'
  );

-- 1. Anonymous role cannot execute delete_my_account
set local role anon;
select throws_ok(
  $$select public.delete_my_account('DELETE')$$,
  '42501',
  null,
  'anon role cannot execute delete_my_account'
);

-- 2. Authenticated User A with wrong confirmation fails
reset role;
set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-00000000000a","role":"authenticated"}',
  true
);

select throws_ok(
  $$select public.delete_my_account('nope')$$,
  '22023',
  null,
  'delete_my_account rejects wrong confirmation text'
);

-- 3. Authenticated User A with DELETE succeeds and cascades all rows
select lives_ok(
  $$select public.delete_my_account('DELETE')$$,
  'authenticated user can delete own account with DELETE confirmation'
);

-- Verify as postgres that User A is completely gone across auth.users and all 6 tables
reset role;

select is(
  (select count(*)::int from auth.users where id = '30000000-0000-4000-8000-00000000000a'),
  0, 'User A removed from auth.users'
);
select is(
  (select count(*)::int from public.profiles where user_id = '30000000-0000-4000-8000-00000000000a'),
  0, 'User A profiles cascaded'
);
select is(
  (select count(*)::int from public.labels where user_id = '30000000-0000-4000-8000-00000000000a'),
  0, 'User A labels cascaded'
);
select is(
  (select count(*)::int from public.task_series where user_id = '30000000-0000-4000-8000-00000000000a'),
  0, 'User A task_series cascaded'
);
select is(
  (select count(*)::int from public.tasks where user_id = '30000000-0000-4000-8000-00000000000a'),
  0, 'User A tasks cascaded'
);
select is(
  (select count(*)::int from public.todos where user_id = '30000000-0000-4000-8000-00000000000a'),
  0, 'User A todos cascaded'
);
select is(
  (select count(*)::int from public.dump_tasks where user_id = '30000000-0000-4000-8000-00000000000a'),
  0, 'User A dump_tasks cascaded'
);
select is(
  (select count(*)::int from public.task_checkins where user_id = '30000000-0000-4000-8000-00000000000a'),
  0, 'User A task_checkins cascaded'
);

-- Verify User B is 100% untouched
select is(
  (select count(*)::int from auth.users where id = '40000000-0000-4000-8000-00000000000b'),
  1, 'User B remains in auth.users'
);
select is(
  (select count(*)::int from public.profiles where user_id = '40000000-0000-4000-8000-00000000000b'),
  1, 'User B profile preserved'
);
select is(
  (select count(*)::int from public.labels where user_id = '40000000-0000-4000-8000-00000000000b'),
  1, 'User B labels preserved'
);
select is(
  (select count(*)::int from public.task_series where user_id = '40000000-0000-4000-8000-00000000000b'),
  1, 'User B task_series preserved'
);
select is(
  (select count(*)::int from public.tasks where user_id = '40000000-0000-4000-8000-00000000000b'),
  1, 'User B tasks preserved'
);
select is(
  (select count(*)::int from public.todos where user_id = '40000000-0000-4000-8000-00000000000b'),
  1, 'User B todos preserved'
);
select is(
  (select count(*)::int from public.dump_tasks where user_id = '40000000-0000-4000-8000-00000000000b'),
  1, 'User B dump_tasks preserved'
);
select is(
  (select count(*)::int from public.task_checkins where user_id = '40000000-0000-4000-8000-00000000000b'),
  1, 'User B task_checkins preserved'
);

select * from finish();

rollback;
