begin;

select plan(59);

-- Seed two isolated users (User A and User B) and data in all seven tables as postgres.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '00000000-0000-0000-0000-000000000000',
    '10000000-0000-4000-8000-00000000000a',
    'authenticated', 'authenticated', 'user-a@planb.test', 'hash', now(),
    '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"User A"}'::jsonb,
    now(), now()
  ),
  (
    '00000000-0000-4000-8000-000000000000',
    '20000000-0000-4000-8000-00000000000b',
    'authenticated', 'authenticated', 'user-b@planb.test', 'hash', now(),
    '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"User B"}'::jsonb,
    now(), now()
  );

-- Labels for A and B
insert into public.labels (id, user_id, name, colour_key, sort_order) values
  ('11000000-0000-4000-8000-00000000000a', '10000000-0000-4000-8000-00000000000a', 'Work A', 'blue', 0),
  ('21000000-0000-4000-8000-00000000000b', '20000000-0000-4000-8000-00000000000b', 'Work B', 'red', 0);

-- Task series for A and B
insert into public.task_series (
  id, user_id, title, label_id, kind, start_minute, duration_min, rrule, starts_on
) values
  (
    '12000000-0000-4000-8000-00000000000a',
    '10000000-0000-4000-8000-00000000000a',
    'Series A', '11000000-0000-4000-8000-00000000000a',
    'fixed', 540, 60, 'FREQ=DAILY', current_date
  ),
  (
    '22000000-0000-4000-8000-00000000000b',
    '20000000-0000-4000-8000-00000000000b',
    'Series B', '21000000-0000-4000-8000-00000000000b',
    'fixed', 600, 60, 'FREQ=DAILY', current_date
  );

-- Tasks for A and B
insert into public.tasks (
  id, user_id, title, label_id, kind, date, start_minute, duration_min
) values
  (
    '13000000-0000-4000-8000-00000000000a',
    '10000000-0000-4000-8000-00000000000a',
    'Task A', '11000000-0000-4000-8000-00000000000a',
    'flexible', current_date, 720, 45
  ),
  (
    '23000000-0000-4000-8000-00000000000b',
    '20000000-0000-4000-8000-00000000000b',
    'Task B', '21000000-0000-4000-8000-00000000000b',
    'flexible', current_date, 780, 45
  );

-- Todos for A and B
insert into public.todos (id, user_id, title, date, sort_order) values
  ('14000000-0000-4000-8000-00000000000a', '10000000-0000-4000-8000-00000000000a', 'Todo A', current_date, 0),
  ('24000000-0000-4000-8000-00000000000b', '20000000-0000-4000-8000-00000000000b', 'Todo B', current_date, 0);

-- Dump tasks for A and B
insert into public.dump_tasks (id, user_id, title, source, sort_order) values
  ('15000000-0000-4000-8000-00000000000a', '10000000-0000-4000-8000-00000000000a', 'Dump A', 'typed', 0),
  ('25000000-0000-4000-8000-00000000000b', '20000000-0000-4000-8000-00000000000b', 'Dump B', 'voice', 0);

-- Task check-ins for A and B
insert into public.task_checkins (id, user_id, task_id, occurrence_date, outcome) values
  (
    '16000000-0000-4000-8000-00000000000a',
    '10000000-0000-4000-8000-00000000000a',
    '13000000-0000-4000-8000-00000000000a',
    current_date,
    'as_planned'
  ),
  (
    '26000000-0000-4000-8000-00000000000b',
    '20000000-0000-4000-8000-00000000000b',
    '23000000-0000-4000-8000-00000000000b',
    current_date,
    'skipped'
  );

-- =============================================================================
-- Act as authenticated User A
-- =============================================================================
set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"10000000-0000-4000-8000-00000000000a","role":"authenticated"}',
  true
);

-- 1. profiles
select is(
  (select count(*)::int from public.profiles where user_id = '20000000-0000-4000-8000-00000000000b'),
  0,
  'profiles: User A cannot select User B profile'
);
select is(
  (select count(*)::int from public.profiles where user_id = '10000000-0000-4000-8000-00000000000a'),
  1,
  'profiles: User A can select own profile'
);
select throws_ok(
  $$
    insert into public.profiles (id, user_id, display_name)
    values (
      '20000000-0000-4000-8000-00000000000b',
      '20000000-0000-4000-8000-00000000000b',
      'Forged B'
    )
  $$,
  '42501',
  null,
  'profiles: User A cannot insert row with User B user_id'
);
with updated as (
  update public.profiles
  set display_name = 'Hacked B'
  where id = '20000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from updated), 0, 'profiles: User A cannot update User B profile');
with deleted as (
  delete from public.profiles
  where id = '20000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from deleted), 0, 'profiles: User A cannot delete User B profile');

-- 2. labels
select is(
  (select count(*)::int from public.labels where user_id = '20000000-0000-4000-8000-00000000000b'),
  0,
  'labels: User A cannot select User B labels'
);
select is(
  (select count(*)::int from public.labels where user_id = '10000000-0000-4000-8000-00000000000a'),
  1,
  'labels: User A can select own labels'
);
select throws_ok(
  $$
    insert into public.labels (user_id, name, colour_key)
    values ('20000000-0000-4000-8000-00000000000b', 'Injected', 'blue')
  $$,
  '42501',
  null,
  'labels: User A cannot insert label for User B'
);
with updated as (
  update public.labels
  set name = 'Hacked B'
  where id = '21000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from updated), 0, 'labels: User A cannot update User B label');
with deleted as (
  delete from public.labels
  where id = '21000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from deleted), 0, 'labels: User A cannot delete User B label');

-- 3. task_series
select is(
  (select count(*)::int from public.task_series where user_id = '20000000-0000-4000-8000-00000000000b'),
  0,
  'task_series: User A cannot select User B series'
);
select is(
  (select count(*)::int from public.task_series where user_id = '10000000-0000-4000-8000-00000000000a'),
  1,
  'task_series: User A can select own series'
);
select throws_ok(
  $$
    insert into public.task_series (user_id, title, kind, duration_min, rrule, starts_on)
    values (
      '20000000-0000-4000-8000-00000000000b',
      'Injected Series', 'fixed', 30, 'FREQ=DAILY', current_date
    )
  $$,
  '42501',
  null,
  'task_series: User A cannot insert series for User B'
);
with updated as (
  update public.task_series
  set title = 'Hacked Series B'
  where id = '22000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from updated), 0, 'task_series: User A cannot update User B series');
with deleted as (
  delete from public.task_series
  where id = '22000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from deleted), 0, 'task_series: User A cannot delete User B series');

-- 4. tasks
select is(
  (select count(*)::int from public.tasks where user_id = '20000000-0000-4000-8000-00000000000b'),
  0,
  'tasks: User A cannot select User B tasks'
);
select is(
  (select count(*)::int from public.tasks where user_id = '10000000-0000-4000-8000-00000000000a'),
  1,
  'tasks: User A can select own tasks'
);
select throws_ok(
  $$
    insert into public.tasks (user_id, title, kind, date, duration_min)
    values (
      '20000000-0000-4000-8000-00000000000b',
      'Injected Task', 'flexible', current_date, 30
    )
  $$,
  '42501',
  null,
  'tasks: User A cannot insert task for User B'
);
with updated as (
  update public.tasks
  set title = 'Hacked Task B'
  where id = '23000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from updated), 0, 'tasks: User A cannot update User B task');
with deleted as (
  delete from public.tasks
  where id = '23000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from deleted), 0, 'tasks: User A cannot delete User B task');

-- 5. todos
select is(
  (select count(*)::int from public.todos where user_id = '20000000-0000-4000-8000-00000000000b'),
  0,
  'todos: User A cannot select User B todos'
);
select is(
  (select count(*)::int from public.todos where user_id = '10000000-0000-4000-8000-00000000000a'),
  1,
  'todos: User A can select own todos'
);
select throws_ok(
  $$
    insert into public.todos (user_id, title, date)
    values ('20000000-0000-4000-8000-00000000000b', 'Injected Todo', current_date)
  $$,
  '42501',
  null,
  'todos: User A cannot insert todo for User B'
);
with updated as (
  update public.todos
  set title = 'Hacked Todo B'
  where id = '24000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from updated), 0, 'todos: User A cannot update User B todo');
with deleted as (
  delete from public.todos
  where id = '24000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from deleted), 0, 'todos: User A cannot delete User B todo');

-- 6. dump_tasks
select is(
  (select count(*)::int from public.dump_tasks where user_id = '20000000-0000-4000-8000-00000000000b'),
  0,
  'dump_tasks: User A cannot select User B dump tasks'
);
select is(
  (select count(*)::int from public.dump_tasks where user_id = '10000000-0000-4000-8000-00000000000a'),
  1,
  'dump_tasks: User A can select own dump tasks'
);
select throws_ok(
  $$
    insert into public.dump_tasks (user_id, title, source)
    values ('20000000-0000-4000-8000-00000000000b', 'Injected Dump', 'typed')
  $$,
  '42501',
  null,
  'dump_tasks: User A cannot insert dump task for User B'
);
with updated as (
  update public.dump_tasks
  set title = 'Hacked Dump B'
  where id = '25000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from updated), 0, 'dump_tasks: User A cannot update User B dump task');
with deleted as (
  delete from public.dump_tasks
  where id = '25000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from deleted), 0, 'dump_tasks: User A cannot delete User B dump task');

-- 7. task_checkins
select is(
  (select count(*)::int from public.task_checkins where user_id = '20000000-0000-4000-8000-00000000000b'),
  0,
  'task_checkins: User A cannot select User B check-ins'
);
select is(
  (select count(*)::int from public.task_checkins where user_id = '10000000-0000-4000-8000-00000000000a'),
  1,
  'task_checkins: User A can select own check-ins'
);
select throws_ok(
  $$
    insert into public.task_checkins (user_id, series_id, occurrence_date, outcome)
    values (
      '20000000-0000-4000-8000-00000000000b',
      '22000000-0000-4000-8000-00000000000b',
      current_date,
      'as_planned'
    )
  $$,
  '42501',
  null,
  'task_checkins: User A cannot insert check-in for User B'
);
with updated as (
  update public.task_checkins
  set outcome = 'as_planned'
  where id = '26000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from updated), 0, 'task_checkins: User A cannot update User B check-in');
with deleted as (
  delete from public.task_checkins
  where id = '26000000-0000-4000-8000-00000000000b'
  returning id
)
select is((select count(*)::int from deleted), 0, 'task_checkins: User A cannot delete User B check-in');

-- User A cannot reassign their own row to User B (WITH CHECK on UPDATE).
select throws_ok(
  $$
    update public.tasks
    set user_id = '20000000-0000-4000-8000-00000000000b'
    where id = '13000000-0000-4000-8000-00000000000a'
  $$,
  '42501',
  null,
  'tasks: User A cannot reassign own task user_id to User B'
);
select throws_ok(
  $$
    update public.task_checkins
    set user_id = '20000000-0000-4000-8000-00000000000b'
    where id = '16000000-0000-4000-8000-00000000000a'
  $$,
  '42501',
  null,
  'task_checkins: User A cannot reassign own check-in user_id to User B'
);

-- User A CAN write/update/delete own rows across all six tables.
select lives_ok(
  $$
    update public.profiles
    set display_name = 'User A Updated'
    where id = '10000000-0000-4000-8000-00000000000a'
  $$,
  'profiles: User A can update own profile'
);
select lives_ok(
  $$
    insert into public.labels (id, user_id, name, colour_key)
    values ('11000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-00000000000a', 'Personal A', 'green')
  $$,
  'labels: User A can insert own label'
);
select lives_ok(
  $$
    delete from public.labels
    where id = '11000000-0000-4000-8000-000000000002'
  $$,
  'labels: User A can delete own label'
);
select lives_ok(
  $$
    insert into public.task_series (user_id, title, kind, duration_min, rrule, starts_on)
    values ('10000000-0000-4000-8000-00000000000a', 'Own Series', 'flexible', 30, 'FREQ=DAILY', current_date)
  $$,
  'task_series: User A can insert own series'
);
select lives_ok(
  $$
    insert into public.tasks (user_id, title, kind, date, duration_min)
    values ('10000000-0000-4000-8000-00000000000a', 'Own Task', 'fixed', current_date, 30)
  $$,
  'tasks: User A can insert own task'
);
select lives_ok(
  $$
    insert into public.todos (user_id, title, date)
    values ('10000000-0000-4000-8000-00000000000a', 'Own Todo', current_date)
  $$,
  'todos: User A can insert own todo'
);
select lives_ok(
  $$
    insert into public.dump_tasks (user_id, title, source)
    values ('10000000-0000-4000-8000-00000000000a', 'Own Dump', 'typed')
  $$,
  'dump_tasks: User A can insert own dump task'
);
select lives_ok(
  $$
    insert into public.task_checkins (user_id, series_id, occurrence_date, outcome, actual_duration_min)
    values (
      '10000000-0000-4000-8000-00000000000a',
      '12000000-0000-4000-8000-00000000000a',
      current_date,
      'ran_over',
      80
    )
  $$,
  'task_checkins: User A can insert own check-in'
);

-- =============================================================================
-- Act as anon (unauthenticated): zero visibility across all seven tables
-- =============================================================================
set local role anon;
select set_config('request.jwt.claims', '', true);

select is((select count(*)::int from public.profiles), 0, 'anon sees 0 profiles');
select is((select count(*)::int from public.labels), 0, 'anon sees 0 labels');
select is((select count(*)::int from public.task_series), 0, 'anon sees 0 task_series');
select is((select count(*)::int from public.tasks), 0, 'anon sees 0 tasks');
select is((select count(*)::int from public.todos), 0, 'anon sees 0 todos');
select is((select count(*)::int from public.dump_tasks), 0, 'anon sees 0 dump_tasks');
select is((select count(*)::int from public.task_checkins), 0, 'anon sees 0 task_checkins');

-- =============================================================================
-- Verify as postgres that User B's rows remain completely intact
-- =============================================================================
reset role;
select set_config('request.jwt.claims', '', true);

select is(
  (select display_name from public.profiles where id = '20000000-0000-4000-8000-00000000000b'),
  'User B',
  'profiles: User B row intact after User A cross-tenant attempts'
);
select is(
  (select name from public.labels where id = '21000000-0000-4000-8000-00000000000b'),
  'Work B',
  'labels: User B row intact after User A cross-tenant attempts'
);
select is(
  (select title from public.task_series where id = '22000000-0000-4000-8000-00000000000b'),
  'Series B',
  'task_series: User B row intact after User A cross-tenant attempts'
);
select is(
  (select title from public.tasks where id = '23000000-0000-4000-8000-00000000000b'),
  'Task B',
  'tasks: User B row intact after User A cross-tenant attempts'
);
select is(
  (select title from public.todos where id = '24000000-0000-4000-8000-00000000000b'),
  'Todo B',
  'todos: User B row intact after User A cross-tenant attempts'
);
select is(
  (select title from public.dump_tasks where id = '25000000-0000-4000-8000-00000000000b'),
  'Dump B',
  'dump_tasks: User B row intact after User A cross-tenant attempts'
);
select is(
  (select outcome from public.task_checkins where id = '26000000-0000-4000-8000-00000000000b'),
  'skipped',
  'task_checkins: User B row intact after User A cross-tenant attempts'
);

select * from finish();

rollback;
