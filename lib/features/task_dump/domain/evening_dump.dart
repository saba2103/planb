import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Minutes before the Sleep task's start that the evening dump prompt fires.
const int kEveningDumpLeadMin = 30;

/// Notification and card copy. Makes no sleep promise (Figma R4 note).
const String kEveningDumpPromptTitle = 'Anything on your mind for tomorrow?';

/// Legacy match for users onboarded before the sleep flag (P15): a Fixed
/// task whose label or title is "Sleep" (case-insensitive, trimmed).
bool isSleepTask(DayTask task) {
  if (task.kind != TaskKind.fixed) return false;
  bool isSleep(String? name) => name?.trim().toLowerCase() == 'sleep';
  return isSleep(task.title) || isSleep(task.label?.name);
}

/// The sleep tasks in [tasks] (Q37).
///
/// - Tasks carrying the onboarding sleep flag ([DayTask.isSleep]) win, so a
///   renamed or retimed sleep task still counts.
/// - [flagInUse] is `true` once any of the user's rows (deleted ones too) has
///   ever carried the flag. Then nothing else counts: if the user deleted
///   their sleep task, there is no sleep task.
/// - Otherwise (onboarded before the flag existed) the old title or label
///   "Sleep" match is the fallback.
List<DayTask> sleepTasks(Iterable<DayTask> tasks, {bool flagInUse = false}) {
  final list = tasks.toList(growable: false);
  final flagged = list.where((t) => t.isSleep).toList(growable: false);
  if (flagged.isNotEmpty || flagInUse) return flagged;
  return list.where(isSleepTask).toList(growable: false);
}

/// One evening's prompt: fires [kEveningDumpLeadMin] before [sleepStart].
/// Both are wall-clock values in the user's time zone.
@immutable
class EveningDumpPrompt {
  const EveningDumpPrompt({required this.fireAt, required this.sleepStart});

  final DateTime fireAt;
  final DateTime sleepStart;

  /// The calendar evening the prompt belongs to.
  DateTime get eveningDate => dateOnly(fireAt);

  /// Minute of day the Sleep task starts (for "10 PM" copy).
  int get sleepStartMinute => sleepStart.hour * 60 + sleepStart.minute;

  /// Minute of day the prompt fires (for the "9:30 PM" eyebrow).
  int get fireMinute => fireAt.hour * 60 + fireAt.minute;

  /// Whether [nowWall] is inside `[fireAt, sleepStart)`.
  bool isActiveAt(DateTime nowWall) =>
      !nowWall.isBefore(fireAt) && nowWall.isBefore(sleepStart);

  @override
  bool operator ==(Object other) =>
      other is EveningDumpPrompt &&
      fireAt == other.fireAt &&
      sleepStart == other.sleepStart;

  @override
  int get hashCode => Object.hash(fireAt, sleepStart);

  @override
  String toString() => 'EveningDumpPrompt(fireAt: $fireAt, sleep: $sleepStart)';
}

/// One prompt per evening, before the earliest timed Sleep task starting that
/// evening, sorted by fire time. Midnight-crossing Sleep tasks (negative
/// `start_minute`) resolve to their real start the evening before.
List<EveningDumpPrompt> eveningDumpPrompts(
  Iterable<DayTask> tasks, {
  bool flagInUse = false,
}) {
  final byEvening = <DateTime, EveningDumpPrompt>{};
  for (final task in sleepTasks(tasks, flagInUse: flagInUse)) {
    if (!task.isTimed) continue;
    final start = task.startDateTime!;
    final prompt = EveningDumpPrompt(
      fireAt: start.subtract(const Duration(minutes: kEveningDumpLeadMin)),
      sleepStart: start,
    );
    final existing = byEvening[prompt.eveningDate];
    if (existing == null || start.isBefore(existing.sleepStart)) {
      byEvening[prompt.eveningDate] = prompt;
    }
  }
  return byEvening.values.toList()
    ..sort((a, b) => a.fireAt.compareTo(b.fireAt));
}

/// The prompt active at [nowWall], or `null`. Used for the in-app prompt on
/// web, where there is no local notification.
EveningDumpPrompt? activeEveningDumpPrompt(
  Iterable<DayTask> tasks,
  DateTime nowWall, {
  bool flagInUse = false,
}) {
  for (final prompt in eveningDumpPrompts(tasks, flagInUse: flagInUse)) {
    if (prompt.isActiveAt(nowWall)) return prompt;
  }
  return null;
}

/// The next prompt that hasn't passed its Sleep start yet, or `null`.
EveningDumpPrompt? nextEveningDumpPrompt(
  Iterable<DayTask> tasks,
  DateTime nowWall, {
  bool flagInUse = false,
}) {
  for (final prompt in eveningDumpPrompts(tasks, flagInUse: flagInUse)) {
    if (nowWall.isBefore(prompt.sleepStart)) return prompt;
  }
  return null;
}
