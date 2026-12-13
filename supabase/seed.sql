-- PlanB local development seed data.
-- Creates one realistic demo user (demo@planb.app) with dates relative to current_date / now():
--   - Sleep 11:00 PM to 7:00 AM crossing midnight (start_minute = -60, duration_min = 480)
--   - Daily routine: Getting Ready, Lunch
--   - Weekday-repeating series: Deep Work (with one edited occurrence and one cancelled occurrence)
--   - One-off tasks: Gym (Fixed), an untimed Flexible task, and a Flexible task converted from Task Dump
--   - Todos: one overdue unticked, one today open, one today completed, one tomorrow
--   - Dump tasks: active typed, active voice, and one cleared linked to its created task

do $$
declare
  demo_user_id constant uuid := '11111111-1111-4111-8111-111111111111';

  lbl_sleep    constant uuid := '21111111-1111-4111-8111-111111111101';
  lbl_routine  constant uuid := '21111111-1111-4111-8111-111111111102';
  lbl_work     constant uuid := '21111111-1111-4111-8111-111111111103';
  lbl_health   constant uuid := '21111111-1111-4111-8111-111111111104';
  lbl_personal constant uuid := '21111111-1111-4111-8111-111111111105';

  ser_sleep    constant uuid := '31111111-1111-4111-8111-111111111101';
  ser_ready    constant uuid := '31111111-1111-4111-8111-111111111102';
  ser_work     constant uuid := '31111111-1111-4111-8111-111111111103';
  ser_lunch    constant uuid := '31111111-1111-4111-8111-111111111104';

  tsk_gym      constant uuid := '41111111-1111-4111-8111-111111111101';
  tsk_read     constant uuid := '41111111-1111-4111-8111-111111111102';
  tsk_roadmap  constant uuid := '41111111-1111-4111-8111-111111111103';
  tsk_work_edt constant uuid := '41111111-1111-4111-8111-111111111104';
  tsk_work_cxl constant uuid := '41111111-1111-4111-8111-111111111105';

  -- Guaranteed weekdays in the current ISO week (Monday = week_start).
  week_start   constant date := date_trunc('week', current_date)::date;
  wednesday    constant date := week_start + 2;
  friday       constant date := week_start + 4;
begin
  -- 1. Demo auth user (trigger on_auth_user_created inserts the matching profile).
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
    updated_at,
    confirmation_token,
    email_change,
    email_change_token_new,
    recovery_token
  ) values (
    '00000000-0000-0000-0000-000000000000',
    demo_user_id,
    'authenticated',
    'authenticated',
    'demo@planb.app',
    extensions.crypt('planb-local-demo-only', extensions.gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Aarav"}'::jsonb,
    now() - interval '30 days',
    now(),
    '',
    '',
    '',
    ''
  )
  on conflict (id) do nothing;

  insert into auth.identities (
    id,
    user_id,
    identity_data,
    provider,
    provider_id,
    last_sign_in_at,
    created_at,
    updated_at
  ) values (
    demo_user_id,
    demo_user_id,
    jsonb_build_object('sub', demo_user_id::text, 'email', 'demo@planb.app'),
    'email',
    demo_user_id::text,
    now(),
    now() - interval '30 days',
    now()
  )
  on conflict do nothing;

  update public.profiles
  set
    display_name = 'Aarav',
    time_zone = 'Asia/Kolkata',
    onboarding_done = true,
    theme = 'system',
    notify_task_default_min = 10,
    notify_morning_enabled = true,
    notify_morning_time = time '08:00:00',
    notify_evening_enabled = true,
    notify_evening_time = time '20:00:00'
  where id = demo_user_id;

  -- 2. Labels (palette keys only, resolved per theme on device).
  insert into public.labels (id, user_id, name, colour_key, sort_order) values
    (lbl_sleep,    demo_user_id, 'Sleep',    'grey',   0),
    (lbl_routine,  demo_user_id, 'Routine',  'light',  1),
    (lbl_work,     demo_user_id, 'Work',     'blue',   2),
    (lbl_health,   demo_user_id, 'Health',   'green',  3),
    (lbl_personal, demo_user_id, 'Personal', 'orange', 4)
  on conflict (id) do nothing;

  -- 3. Repeating task series.
  insert into public.task_series (
    id, user_id, title, label_id, kind, start_minute, duration_min,
    rrule, starts_on, ends_on, remind_offset_min
  ) values
    -- Sleep 11:00 PM (-60) to 7:00 AM (+420) = 480 min, counts on the wake-up day.
    (
      ser_sleep, demo_user_id, 'Sleep', lbl_sleep, 'fixed', -60, 480,
      'FREQ=DAILY', current_date - 21, null, null
    ),
    -- Getting Ready 7:00 AM to 7:45 AM.
    (
      ser_ready, demo_user_id, 'Getting Ready', lbl_routine, 'fixed', 420, 45,
      'FREQ=DAILY', current_date - 21, null, 10
    ),
    -- Weekday-repeating Work block: 9:30 AM to 12:30 PM.
    (
      ser_work, demo_user_id, 'Deep Work', lbl_work, 'fixed', 570, 180,
      'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR', current_date - 21, null, 10
    ),
    -- Lunch 1:00 PM to 1:45 PM (Flexible).
    (
      ser_lunch, demo_user_id, 'Lunch', lbl_routine, 'flexible', 780, 45,
      'FREQ=DAILY', current_date - 21, null, null
    )
  on conflict (id) do nothing;

  -- 4. One-off tasks & single-occurrence exceptions on the weekday Work series.
  insert into public.tasks (
    id, user_id, title, label_id, kind, date, start_minute, duration_min,
    remind_offset_min, series_id, occurrence_date, is_cancelled
  ) values
    -- Gym 6:00 PM to 7:00 PM today (Fixed).
    (
      tsk_gym, demo_user_id, 'Gym', lbl_health, 'fixed',
      current_date, 1080, 60, 15, null, null, false
    ),
    -- Untimed Flexible task today (shows in "Anytime today").
    (
      tsk_read, demo_user_id, 'Read 20 pages', lbl_personal, 'flexible',
      current_date, null, 45, null, null, null, false
    ),
    -- Flexible task today converted from Task Dump.
    (
      tsk_roadmap, demo_user_id, 'Review Q4 roadmap', lbl_work, 'flexible',
      current_date, 900, 60, null, null, null, false
    ),
    -- Edited occurrence of weekday Deep Work (Wednesday moved to 10:00 AM, 2h 30m).
    (
      tsk_work_edt, demo_user_id, 'Deep Work (Sprint Planning)', lbl_work, 'fixed',
      wednesday, 600, 150, 10, ser_work, wednesday, false
    ),
    -- Cancelled occurrence of weekday Deep Work (Friday).
    (
      tsk_work_cxl, demo_user_id, 'Deep Work', lbl_work, 'fixed',
      friday, 570, 180, 10, ser_work, friday, true
    )
  on conflict (id) do nothing;

  -- 5. Todos (including one overdue unticked item).
  insert into public.todos (id, user_id, title, date, done_at, sort_order) values
    (
      '51111111-1111-4111-8111-111111111101',
      demo_user_id, 'Send tax receipts to accountant', current_date - 2, null, 0
    ),
    (
      '51111111-1111-4111-8111-111111111102',
      demo_user_id, 'Buy running shoes', current_date, null, 0
    ),
    (
      '51111111-1111-4111-8111-111111111103',
      demo_user_id, 'Confirm dentist appointment', current_date, now() - interval '2 hours', 1
    ),
    (
      '51111111-1111-4111-8111-111111111104',
      demo_user_id, 'Pack charger for weekend trip', current_date + 1, null, 0
    )
  on conflict (id) do nothing;

  -- 6. Dump tasks (typed active, voice active, and one cleared linked to its task).
  insert into public.dump_tasks (
    id, user_id, title, source, sort_order, cleared_at, cleared_task_id, cleared_series_id
  ) values
    (
      '61111111-1111-4111-8111-111111111101',
      demo_user_id, 'Research standing desk converters', 'typed', 0, null, null, null
    ),
    (
      '61111111-1111-4111-8111-111111111102',
      demo_user_id, 'Call Mom about flights', 'voice', 1, null, null, null
    ),
    (
      '61111111-1111-4111-8111-111111111103',
      demo_user_id, 'Review Q4 roadmap', 'typed', 2,
      now() - interval '3 hours', tsk_roadmap, null
    )
  on conflict (id) do nothing;
end $$;
