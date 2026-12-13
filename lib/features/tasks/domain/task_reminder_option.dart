import 'package:planb/features/tasks/domain/task_kind.dart';

/// Supported per-task reminder offsets in minutes
/// (`null` = Off, `0` = At start).
const List<int?> kTaskReminderOptions = <int?>[null, 0, 5, 10, 15, 30, 60];

/// Default reminder offset for timed Fixed tasks when profile has no override.
const int kDefaultFixedReminderMin = 10;

/// Computes the default `remind_offset_min` for a new task.
///
/// Rules (`docs/decisions.md` & P05b):
/// - Untimed tasks never have a reminder (`null`).
/// - Timed Fixed tasks default to 10 min before (or profile default).
/// - Flexible tasks default to Off (`null`).
int? defaultRemindOffsetMin({
  required TaskKind kind,
  required bool hasTime,
  int? profileDefaultMin = kDefaultFixedReminderMin,
}) {
  if (!hasTime) return null;
  if (kind == TaskKind.fixed) {
    return profileDefaultMin;
  }
  return null;
}

/// Human-readable label for a `remind_offset_min` value.
String formatReminderOffset(int? offsetMin) {
  if (offsetMin == null) return 'Off';
  if (offsetMin == 0) return 'At start';
  if (offsetMin == 60) return '1 hour before';
  return '$offsetMin min before';
}

/// Short option label shown inside the Remind me picker sheet.
String formatReminderOptionLabel(int? offsetMin) {
  if (offsetMin == null) return 'Off';
  if (offsetMin == 0) return 'At start';
  if (offsetMin == 60) return '60 min before';
  return '$offsetMin min before';
}
