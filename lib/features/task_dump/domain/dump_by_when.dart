import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';

/// "By when?" choice on capture (Figma R4 `2197:78744`). Stored as
/// `dump_tasks.due_date`; [none] stores `null`.
enum DumpByWhen { none, thisWeek, pickDate }

/// The `due_date` stored for "This week": the last day of the user's planning
/// week containing [today].
DateTime dumpThisWeekDueDate(DateTime today, WeekStart weekStart) =>
    weekStart.endOfWeek(today);

/// Quick "How long?" chips on capture (Q38), in minutes. "Other" opens the
/// existing duration picker.
const List<int> kDumpDurationPresets = <int>[15, 30, 60, 120];

/// Row subtitle with the optional duration appended: `"Added on 12 Mar · 30m"`.
String dumpRowSubtitle(String addedSubtitle, DumpTaskModel item) {
  final minutes = item.durationMin;
  if (minutes == null || minutes <= 0) return addedSubtitle;
  return '$addedSubtitle · ${formatDurationLower(minutes)}';
}

/// Whether [item]'s by-when date has passed (calculated, never stored).
bool isDumpOverdue(DumpTaskModel item, DateTime today) {
  final due = item.dueDate;
  return due != null && dateOnly(due).isBefore(dateOnly(today));
}

/// Calm row tag: `"By Sun, 21 Dec"`, or `"Was due Fri, 19 Dec"` once passed.
String? formatDumpByWhenTag(DumpTaskModel item, DateTime today) {
  final due = item.dueDate;
  if (due == null) return null;
  final label = formatDumpShortWeekdayDate(due);
  return isDumpOverdue(item, today) ? 'Was due $label' : 'By $label';
}

/// The optional when + by-when choices made while capturing a dump task.
@immutable
class DumpCaptureHints {
  const DumpCaptureHints({
    this.whenSlot,
    this.byWhen = DumpByWhen.none,
    this.pickedDate,
    this.durationMin,
  });

  static const DumpCaptureHints empty = DumpCaptureHints();

  final DumpWhenSlot? whenSlot;
  final DumpByWhen byWhen;

  /// The date chosen with "Pick a date" (used when [byWhen] is
  /// [DumpByWhen.pickDate]).
  final DateTime? pickedDate;

  /// Optional duration in minutes ("How long?", Q38). Never required.
  final int? durationMin;

  bool get isEmpty =>
      whenSlot == null && byWhen == DumpByWhen.none && durationMin == null;

  /// The `due_date` to store.
  DateTime? dueDate(DateTime today, WeekStart weekStart) => switch (byWhen) {
    DumpByWhen.none => null,
    DumpByWhen.thisWeek => dumpThisWeekDueDate(today, weekStart),
    DumpByWhen.pickDate => pickedDate == null ? null : dateOnly(pickedDate!),
  };

  DumpCaptureHints withWhen(DumpWhenSlot? slot) => DumpCaptureHints(
    whenSlot: slot,
    byWhen: byWhen,
    pickedDate: pickedDate,
    durationMin: durationMin,
  );

  DumpCaptureHints withByWhen(DumpByWhen value, {DateTime? pickedDate}) =>
      DumpCaptureHints(
        whenSlot: whenSlot,
        byWhen: value,
        pickedDate: value == DumpByWhen.pickDate ? pickedDate : null,
        durationMin: durationMin,
      );

  /// Sets or clears (`null`) the optional duration.
  DumpCaptureHints withDuration(int? minutes) => DumpCaptureHints(
    whenSlot: whenSlot,
    byWhen: byWhen,
    pickedDate: pickedDate,
    durationMin: minutes != null && minutes > 0 ? minutes : null,
  );

  @override
  bool operator ==(Object other) =>
      other is DumpCaptureHints &&
      whenSlot == other.whenSlot &&
      byWhen == other.byWhen &&
      pickedDate == other.pickedDate &&
      durationMin == other.durationMin;

  @override
  int get hashCode => Object.hash(whenSlot, byWhen, pickedDate, durationMin);
}
