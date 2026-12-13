import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Checks PlanB's Fixed-task overlap rule.
///
/// Rules:
/// - Timed [TaskKind.fixed] tasks cannot overlap other timed [TaskKind.fixed]
///   tasks (including repeat occurrences and midnight-crossing Fixed tasks).
/// - [TaskKind.flexible] tasks never conflict with anything.
/// - Untimed tasks (even Fixed) never conflict with anything.
/// - Back-to-back tasks (one ends at the exact minute another starts) do not
///   overlap.
abstract final class FixedOverlapChecker {
  /// Returns all timed Fixed tasks in [existing] whose wall-clock time range
  /// overlaps [candidate].
  ///
  /// Pass [ignoreTaskId] when editing an existing task so it does not conflict
  /// with itself.
  static List<DayTask> findConflicts({
    required DayTask candidate,
    required Iterable<DayTask> existing,
    String? ignoreTaskId,
  }) {
    if (candidate.kind != TaskKind.fixed || !candidate.isTimed) {
      return const <DayTask>[];
    }

    final candStart = wallClockEpochMinutes(
      candidate.date,
      candidate.startMinute!,
    );
    final candEnd = candStart + candidate.durationMin;

    final conflicts = <DayTask>[];
    for (final other in existing) {
      if (other.kind != TaskKind.fixed || !other.isTimed) continue;
      if (ignoreTaskId != null && other.id == ignoreTaskId) continue;

      final otherStart = wallClockEpochMinutes(other.date, other.startMinute!);
      final otherEnd = otherStart + other.durationMin;

      if (candStart < otherEnd && otherStart < candEnd) {
        conflicts.add(other);
      }
    }

    conflicts.sort(DayTask.compare);
    return List<DayTask>.unmodifiable(conflicts);
  }

  /// Returns `true` if [candidate] conflicts with any timed Fixed task in
  /// [existing].
  static bool hasConflict({
    required DayTask candidate,
    required Iterable<DayTask> existing,
    String? ignoreTaskId,
  }) => findConflicts(
    candidate: candidate,
    existing: existing,
    ignoreTaskId: ignoreTaskId,
  ).isNotEmpty;
}
