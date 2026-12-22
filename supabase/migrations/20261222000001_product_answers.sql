-- PlanB P15: Saba's 22 Dec 2026 answers.
--   1. Q38/Q28: optional duration on dump tasks (Fit uses it first).
--   2. Q37: stable sleep flag on the series (and one-off task) onboarding
--      creates, so renaming the sleep task keeps the evening dump working.
-- No new tables: the existing RLS policies (user_id = auth.uid()) and the
-- PowerSync publication already cover these columns, and the sync rules use
-- SELECT *.

-- 1. dump_tasks: optional duration in minutes
alter table public.dump_tasks
  add column duration_min integer
    check (duration_min is null or duration_min > 0);

-- 2. Sleep flag (null or false = not the sleep task)
alter table public.task_series
  add column is_sleep boolean;

alter table public.tasks
  add column is_sleep boolean;
