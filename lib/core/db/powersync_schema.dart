import 'package:powersync/powersync.dart';

/// PowerSync local SQLite schema mirroring PlanB's seven Supabase Postgres
/// tables (`supabase/migrations/` and `powersync/sync-config.yaml`).
///
/// Note: PowerSync implicitly creates a TEXT primary key `id` column on every
/// table, so `id` is intentionally omitted from each `Table` column list.
/// Booleans are stored as SQLite integers (`0` / `1`) and parsed by
/// `SqlBoolConverter`.
const planBPowerSyncSchema = Schema([
  Table(
    'profiles',
    [
      Column.text('user_id'),
      Column.text('display_name'),
      Column.text('time_zone'),
      Column.integer('onboarding_done'),
      Column.text('theme'),
      Column.integer('notify_task_default_min'),
      Column.integer('notify_morning_enabled'),
      Column.text('notify_morning_time'),
      Column.integer('notify_evening_enabled'),
      Column.text('notify_evening_time'),
      Column.text('countdown_format'),
      Column.integer('evening_dump_enabled'),
      Column.integer('new_week_prompt_enabled'),
      Column.integer('checkin_enabled'),
      Column.integer('slack_note_enabled'),
      Column.text('week_start'),
      Column.text('created_at'),
      Column.text('updated_at'),
      Column.text('deleted_at'),
    ],
    indexes: [
      Index('profiles_user_id', [IndexedColumn('user_id')]),
    ],
  ),
  Table(
    'labels',
    [
      Column.text('user_id'),
      Column.text('name'),
      Column.text('colour_key'),
      Column.integer('sort_order'),
      Column.text('created_at'),
      Column.text('updated_at'),
      Column.text('deleted_at'),
    ],
    indexes: [
      Index('labels_user_id', [IndexedColumn('user_id')]),
    ],
  ),
  Table(
    'task_series',
    [
      Column.text('user_id'),
      Column.text('title'),
      Column.text('label_id'),
      Column.text('kind'),
      Column.integer('start_minute'),
      Column.integer('duration_min'),
      Column.text('rrule'),
      Column.text('starts_on'),
      Column.text('ends_on'),
      Column.integer('remind_offset_min'),
      Column.integer('is_sleep'),
      Column.text('created_at'),
      Column.text('updated_at'),
      Column.text('deleted_at'),
    ],
    indexes: [
      Index('task_series_user_id', [IndexedColumn('user_id')]),
    ],
  ),
  Table(
    'tasks',
    [
      Column.text('user_id'),
      Column.text('title'),
      Column.text('label_id'),
      Column.text('kind'),
      Column.text('date'),
      Column.integer('start_minute'),
      Column.integer('duration_min'),
      Column.integer('remind_offset_min'),
      Column.text('series_id'),
      Column.text('occurrence_date'),
      Column.integer('is_cancelled'),
      Column.integer('is_sleep'),
      Column.text('created_at'),
      Column.text('updated_at'),
      Column.text('deleted_at'),
    ],
    indexes: [
      Index('tasks_user_date', [
        IndexedColumn('user_id'),
        IndexedColumn('date'),
      ]),
      Index('tasks_series_id', [IndexedColumn('series_id')]),
    ],
  ),
  Table(
    'todos',
    [
      Column.text('user_id'),
      Column.text('title'),
      Column.text('date'),
      Column.text('done_at'),
      Column.integer('sort_order'),
      Column.text('when_slot'),
      Column.text('created_at'),
      Column.text('updated_at'),
      Column.text('deleted_at'),
    ],
    indexes: [
      Index('todos_user_date', [
        IndexedColumn('user_id'),
        IndexedColumn('date'),
      ]),
    ],
  ),
  Table(
    'dump_tasks',
    [
      Column.text('user_id'),
      Column.text('title'),
      Column.text('source'),
      Column.integer('sort_order'),
      Column.text('when_slot'),
      Column.text('due_date'),
      Column.integer('duration_min'),
      Column.text('cleared_at'),
      Column.text('cleared_task_id'),
      Column.text('cleared_series_id'),
      Column.text('created_at'),
      Column.text('updated_at'),
      Column.text('deleted_at'),
    ],
    indexes: [
      Index('dump_tasks_user_id', [IndexedColumn('user_id')]),
    ],
  ),
  Table(
    'task_checkins',
    [
      Column.text('user_id'),
      Column.text('task_id'),
      Column.text('series_id'),
      Column.text('occurrence_date'),
      Column.text('outcome'),
      Column.integer('actual_duration_min'),
      Column.text('created_at'),
      Column.text('updated_at'),
      Column.text('deleted_at'),
    ],
    indexes: [
      Index('task_checkins_user_date', [
        IndexedColumn('user_id'),
        IndexedColumn('occurrence_date'),
      ]),
      Index('task_checkins_task_id', [IndexedColumn('task_id')]),
      Index('task_checkins_series_occ', [
        IndexedColumn('series_id'),
        IndexedColumn('occurrence_date'),
      ]),
    ],
  ),
  // Local-only table for resumable onboarding progress; never queued to
  // ps_crud / Supabase and automatically wiped on sign-out via
  // disconnectAndClear().
  Table.localOnly('onboarding_progress', [
    Column.integer('step_index'),
    Column.text('draft_json'),
    Column.text('updated_at'),
  ]),
]);
