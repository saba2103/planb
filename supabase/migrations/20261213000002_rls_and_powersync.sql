-- Row Level Security for every PlanB table + PowerSync replication publication.
-- Every table restricts SELECT, INSERT, UPDATE, and DELETE to authenticated
-- users where user_id = auth.uid(). Anonymous access is denied.

-- 1. profiles
alter table public.profiles enable row level security;

create policy "profiles_select_own"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "profiles_insert_own"
  on public.profiles for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "profiles_delete_own"
  on public.profiles for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- 2. labels
alter table public.labels enable row level security;

create policy "labels_select_own"
  on public.labels for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "labels_insert_own"
  on public.labels for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "labels_update_own"
  on public.labels for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "labels_delete_own"
  on public.labels for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- 3. task_series
alter table public.task_series enable row level security;

create policy "task_series_select_own"
  on public.task_series for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "task_series_insert_own"
  on public.task_series for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "task_series_update_own"
  on public.task_series for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "task_series_delete_own"
  on public.task_series for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- 4. tasks
alter table public.tasks enable row level security;

create policy "tasks_select_own"
  on public.tasks for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "tasks_insert_own"
  on public.tasks for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "tasks_update_own"
  on public.tasks for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "tasks_delete_own"
  on public.tasks for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- 5. todos
alter table public.todos enable row level security;

create policy "todos_select_own"
  on public.todos for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "todos_insert_own"
  on public.todos for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "todos_update_own"
  on public.todos for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "todos_delete_own"
  on public.todos for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- 6. dump_tasks
alter table public.dump_tasks enable row level security;

create policy "dump_tasks_select_own"
  on public.dump_tasks for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "dump_tasks_insert_own"
  on public.dump_tasks for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "dump_tasks_update_own"
  on public.dump_tasks for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "dump_tasks_delete_own"
  on public.dump_tasks for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- PowerSync logical replication publication covering all six synced tables.
create publication powersync for table
  public.profiles,
  public.labels,
  public.task_series,
  public.tasks,
  public.todos,
  public.dump_tasks;
