import 'package:planb/core/time/completion.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Whether Task Detail shows the optional "How did it go?" check-in (R2).
///
/// Only for Flexible tasks whose end time has passed at wall-clock [now]
/// (untimed tasks end with their day), and only when check-ins are enabled.
bool showTaskDetailCheckin({
  required DayTask task,
  required DateTime now,
  required bool checkinEnabled,
}) {
  if (!checkinEnabled) return false;
  if (task.kind != TaskKind.flexible) return false;
  return hasTaskEnded(task, now);
}
