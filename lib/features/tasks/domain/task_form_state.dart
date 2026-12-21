import 'package:meta/meta.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_hint.dart';
import 'package:planb/core/time/fixed_overlap_checker.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';

/// Quick duration presets shown in the Duration picker (in minutes).
const List<int> kTaskDurationPresets = <int>[
  15,
  30,
  45,
  60,
  90,
  120,
  180,
  240,
  480,
];

/// Default duration for a brand-new task when no free-slot duration is passed.
const int kDefaultTaskDurationMin = 60;

/// Maximum duration for a single task (24 hours = 1,440 minutes).
const int kMaxTaskDurationMin = minutesPerDay;

/// Describes the persisted task or repeating series currently being edited.
@immutable
class TaskEditTarget {
  const TaskEditTarget.oneOff(TaskModel this.task)
    : series = null,
      occurrenceDate = null,
      existingException = null;

  TaskEditTarget.repeating({
    required TaskSeriesModel this.series,
    required DateTime occurrenceDate,
    this.existingException,
  }) : task = null,
       occurrenceDate = dateOnly(occurrenceDate);

  final TaskModel? task;
  final TaskSeriesModel? series;
  final DateTime? occurrenceDate;
  final TaskModel? existingException;

  bool get isRepeating => series != null;

  /// The resolved [DayTask] ID to exclude when checking self-overlap or
  /// projected day budget for a single occurrence.
  String get currentOccurrenceId {
    if (task != null) return task!.id;
    if (existingException != null) return existingException!.id;
    return DayTask.virtualOccurrenceId(series!.id, occurrenceDate!);
  }
}

/// Describes an active timed Fixed-vs-Fixed overlap conflict.
@immutable
class TaskFormConflict {
  TaskFormConflict({
    required this.conflictingTask,
    required DateTime conflictDate,
    this.suggestedStartMinute,
  }) : conflictDate = dateOnly(conflictDate);

  final DayTask conflictingTask;
  final DateTime conflictDate;

  /// Suggested replacement start minute (`0..1439`) right after
  /// [conflictingTask] ends, if valid on the user's selected day.
  final int? suggestedStartMinute;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskFormConflict &&
          conflictingTask == other.conflictingTask &&
          conflictDate == other.conflictDate &&
          suggestedStartMinute == other.suggestedStartMinute;

  @override
  int get hashCode =>
      Object.hash(conflictingTask, conflictDate, suggestedStartMinute);
}

/// Projected day budget on the task's effective counting day after saving.
@immutable
class TaskFormBudgetImpact {
  TaskFormBudgetImpact({required this.budget, required DateTime effectiveDate})
    : effectiveDate = dateOnly(effectiveDate);

  final DayBudget budget;
  final DateTime effectiveDate;

  int get availableAfterMin => budget.availableMin;
  int get overByMin => budget.overByMin;
  bool get isOverBudget => budget.isOverBudget;
}

/// Calm field-level validation result for [TaskFormState].
@immutable
class TaskFormValidation {
  const TaskFormValidation({
    this.titleError,
    this.durationError,
    this.repeatError,
  });

  final String? titleError;
  final String? durationError;
  final String? repeatError;

  bool get isValid =>
      titleError == null && durationError == null && repeatError == null;
}

/// Pure-Dart immutable state for the Create / Edit Task form.
///
/// In UI, [date] is always the user-chosen start day and [startMinute] is
/// nullable `0..1439` (minutes after [date]'s local midnight). When
/// `startMinute + durationMin > 1440`, [storageSchedule] applies PlanB's
/// midnight-crossing rule (`date + 1`, `startMinute - 1440`).
@immutable
class TaskFormState {
  TaskFormState({
    required DateTime date,
    this.title = '',
    this.startMinute,
    this.durationMin = kDefaultTaskDurationMin,
    this.kind = TaskKind.fixed,
    this.labelId,
    TaskRepeatConfig? repeat,
    this.remindOffsetMin,
    this.remindManuallyEdited = false,
    this.fromDumpId,
    this.editTarget,
    this.fixedScope,
    this.conflict,
    this.budgetImpact,
    this.durationHint,
    this.isLeisure = false,
    this.startTimeSetByUser = false,
    this.titleError,
    this.durationError,
    this.repeatError,
    this.generalError,
    this.isLoading = false,
    this.isSaving = false,
  }) : date = dateOnly(date),
       repeat = repeat ?? const TaskRepeatConfig.none();

  /// Constructs initial form state from an existing [TaskEditTarget].
  factory TaskFormState.fromEditTarget({
    required TaskEditTarget target,
    required RecurrenceEngine recurrenceEngine,
    SeriesEditScope? fixedScope,
  }) {
    if (target.isRepeating) {
      final series = target.series!;
      final exc = target.existingException;
      final storedDate = exc?.date ?? target.occurrenceDate!;
      final storedStart = exc != null ? exc.startMinute : series.startMinute;
      final durationMin = exc?.durationMin ?? series.durationMin;
      final display = _toDisplaySchedule(storedDate, storedStart);
      final repeat = TaskRepeatConfig.fromSeries(series, recurrenceEngine);
      return TaskFormState(
        title: exc?.title ?? series.title,
        date: display.date,
        startMinute: display.startMinute,
        durationMin: durationMin,
        kind: exc?.kind ?? series.kind,
        labelId: exc != null ? exc.labelId : series.labelId,
        repeat: repeat,
        remindOffsetMin: exc != null
            ? exc.remindOffsetMin
            : series.remindOffsetMin,
        remindManuallyEdited: true,
        startTimeSetByUser: true,
        editTarget: target,
        fixedScope: fixedScope,
      );
    }

    final task = target.task!;
    final display = _toDisplaySchedule(task.date, task.startMinute);
    return TaskFormState(
      title: task.title,
      date: display.date,
      startMinute: display.startMinute,
      durationMin: task.durationMin,
      kind: task.kind,
      labelId: task.labelId,
      remindOffsetMin: task.remindOffsetMin,
      remindManuallyEdited: true,
      startTimeSetByUser: true,
      editTarget: target,
    );
  }

  final String title;
  final DateTime date;
  final int? startMinute;
  final int durationMin;
  final TaskKind kind;
  final String? labelId;
  final TaskRepeatConfig repeat;
  final int? remindOffsetMin;
  final bool remindManuallyEdited;
  final String? fromDumpId;
  final TaskEditTarget? editTarget;
  final SeriesEditScope? fixedScope;
  final TaskFormConflict? conflict;
  final TaskFormBudgetImpact? budgetImpact;

  /// Calculated "usually takes" hint for the current title / series, if any.
  final DurationHint? durationHint;

  /// Whether the selected label is a leisure label (R2 Leisure = Anytime).
  final bool isLeisure;

  /// Whether the start time was picked by the user in this form (or loaded
  /// from an existing task). Pre-filled launch times are defaults.
  final bool startTimeSetByUser;
  final String? titleError;
  final String? durationError;
  final String? repeatError;
  final String? generalError;
  final bool isLoading;
  final bool isSaving;

  bool get isEdit => editTarget != null;
  bool get isEditingRepeating => editTarget?.isRepeating ?? false;
  bool get hasTime => startMinute != null;

  /// Whether start + duration crosses midnight onto the following day.
  bool get crossesMidnight =>
      startMinute != null && startMinute! + durationMin > minutesPerDay;

  /// Storage `(date, startMinute)` normalized with PlanB's midnight rule.
  ({DateTime date, int? startMinute}) get storageSchedule =>
      DayTask.normalizeMidnightCrossing(
        date: date,
        startMinute: startMinute,
        durationMin: durationMin,
      );

  /// The day whose 24h budget this task counts toward.
  DateTime get effectiveCountDate => storageSchedule.date;

  /// End minute on [date] (may exceed `1440` when crossing midnight).
  int? get displayEndMinute =>
      startMinute == null ? null : startMinute! + durationMin;

  /// True when Type is Fixed and Time is unset (shows the calm Fixed time
  /// suggestion while still allowing save).
  bool get isFixedWithoutTime => kind == TaskKind.fixed && startMinute == null;

  /// True for a Flexible task with a leisure label (defaults to Anytime).
  bool get isLeisureFlexible => isLeisure && kind == TaskKind.flexible;

  /// Effective reminder offset to persist (`null` whenever untimed).
  int? get effectiveRemindOffsetMin => hasTime ? remindOffsetMin : null;

  /// Whether the Repeat picker is editable in the current mode.
  bool get canEditRepeat => fixedScope != SeriesEditScope.thisTask;

  /// Validates all fields with calm, specific messages.
  TaskFormValidation validate() {
    String? nextTitleError;
    if (title.trim().isEmpty) {
      nextTitleError = 'Give this task a name.';
    }

    String? nextDurationError;
    if (durationMin <= 0) {
      nextDurationError = 'Choose a duration of at least 1 minute.';
    } else if (durationMin > kMaxTaskDurationMin) {
      nextDurationError = 'A task can be at most 24 hours.';
    }

    String? nextRepeatError;
    if (repeat.preset == TaskRepeatPreset.custom &&
        repeat.endType == CustomRepeatEndType.onDate) {
      final endDate = repeat.endDate;
      if (endDate == null) {
        nextRepeatError = 'Choose an end date for this repeat.';
      } else if (dateOnly(endDate).isBefore(effectiveCountDate)) {
        nextRepeatError = 'Repeat end date must be on or after the task date.';
      }
    }

    return TaskFormValidation(
      titleError: nextTitleError,
      durationError: nextDurationError,
      repeatError: nextRepeatError,
    );
  }

  TaskFormState copyWith({
    String? title,
    DateTime? date,
    int? startMinute,
    bool clearStartMinute = false,
    int? durationMin,
    TaskKind? kind,
    String? labelId,
    bool clearLabelId = false,
    TaskRepeatConfig? repeat,
    int? remindOffsetMin,
    bool clearRemindOffsetMin = false,
    bool? remindManuallyEdited,
    String? fromDumpId,
    TaskEditTarget? editTarget,
    SeriesEditScope? fixedScope,
    TaskFormConflict? conflict,
    bool clearConflict = false,
    TaskFormBudgetImpact? budgetImpact,
    bool clearBudgetImpact = false,
    DurationHint? durationHint,
    bool clearDurationHint = false,
    bool? isLeisure,
    bool? startTimeSetByUser,
    String? titleError,
    bool clearTitleError = false,
    String? durationError,
    bool clearDurationError = false,
    String? repeatError,
    bool clearRepeatError = false,
    String? generalError,
    bool clearGeneralError = false,
    bool? isLoading,
    bool? isSaving,
  }) {
    return TaskFormState(
      title: title ?? this.title,
      date: date ?? this.date,
      startMinute: clearStartMinute ? null : (startMinute ?? this.startMinute),
      durationMin: durationMin ?? this.durationMin,
      kind: kind ?? this.kind,
      labelId: clearLabelId ? null : (labelId ?? this.labelId),
      repeat: repeat ?? this.repeat,
      remindOffsetMin: clearRemindOffsetMin
          ? null
          : (remindOffsetMin ?? this.remindOffsetMin),
      remindManuallyEdited: remindManuallyEdited ?? this.remindManuallyEdited,
      fromDumpId: fromDumpId ?? this.fromDumpId,
      editTarget: editTarget ?? this.editTarget,
      fixedScope: fixedScope ?? this.fixedScope,
      conflict: clearConflict ? null : (conflict ?? this.conflict),
      budgetImpact: clearBudgetImpact
          ? null
          : (budgetImpact ?? this.budgetImpact),
      durationHint: clearDurationHint
          ? null
          : (durationHint ?? this.durationHint),
      isLeisure: isLeisure ?? this.isLeisure,
      startTimeSetByUser: startTimeSetByUser ?? this.startTimeSetByUser,
      titleError: clearTitleError ? null : (titleError ?? this.titleError),
      durationError: clearDurationError
          ? null
          : (durationError ?? this.durationError),
      repeatError: clearRepeatError ? null : (repeatError ?? this.repeatError),
      generalError: clearGeneralError
          ? null
          : (generalError ?? this.generalError),
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

/// Converts a persisted `(date, startMinute)` back to display form coordinates
/// where `startMinute` is always `0..1439` (or `null` when untimed).
({DateTime date, int? startMinute}) _toDisplaySchedule(
  DateTime storedDate,
  int? storedStartMinute,
) {
  final d = dateOnly(storedDate);
  if (storedStartMinute == null) {
    return (date: d, startMinute: null);
  }
  if (storedStartMinute < 0) {
    return (
      date: addDays(d, -1),
      startMinute: storedStartMinute + minutesPerDay,
    );
  }
  return (date: d, startMinute: storedStartMinute);
}

/// Checks whether [state] conflicts with any timed Fixed task in
/// [existingTasks] (including repeat occurrences and midnight-crossing Fixed
/// tasks).
///
/// Flexible and untimed tasks always return `null`.
TaskFormConflict? detectFormConflict({
  required TaskFormState state,
  required List<DayTask> existingTasks,
  required RecurrenceEngine recurrenceEngine,
  SeriesEditScope? editScope,
  int repeatHorizonDays = 90,
  int maxCheckedOccurrences = 60,
}) {
  if (state.kind != TaskKind.fixed ||
      state.startMinute == null ||
      state.durationMin <= 0) {
    return null;
  }

  final schedule = state.storageSchedule;
  final effectiveScope = editScope ?? state.fixedScope;

  // Exclude self (or whole series being replaced) so a task never conflicts
  // with itself while editing.
  final filteredExisting = _excludeSelfForConflictCheck(
    existingTasks: existingTasks,
    editTarget: state.editTarget,
    editScope: effectiveScope,
  );

  // Build candidate dates to check (single date, or expanded repeat dates).
  final candidateDates = <DateTime>[];
  final shouldExpandRepeat =
      state.repeat.isRepeating && effectiveScope != SeriesEditScope.thisTask;

  if (shouldExpandRepeat) {
    final anchorStart =
        (effectiveScope == SeriesEditScope.allTasks &&
            state.editTarget?.series != null)
        ? dateOnly(state.editTarget!.series!.startsOn)
        : schedule.date;
    final spec = state.repeat.toRecurrenceSpec(anchorStart);
    if (spec != null) {
      final nowUtc = DateTime.utc(2026);
      final tempSeries = TaskSeriesModel(
        id: '__candidate_series__',
        userId: '__candidate__',
        title: state.title.trim().isEmpty ? 'Task' : state.title.trim(),
        kind: state.kind,
        startMinute: schedule.startMinute,
        durationMin: state.durationMin,
        rrule: recurrenceEngine.buildRrule(spec),
        startsOn: anchorStart,
        endsOn: state.repeat.effectiveEndsOn(),
        createdAt: nowUtc,
        updatedAt: nowUtc,
      );
      final checkFrom = schedule.date;
      final checkTo = addDays(schedule.date, repeatHorizonDays);
      final expanded = recurrenceEngine.expandOccurrenceDates(
        tempSeries,
        from: checkFrom,
        to: checkTo,
      );
      candidateDates.addAll(expanded.take(maxCheckedOccurrences));
    }
  }

  if (candidateDates.isEmpty) {
    candidateDates.add(schedule.date);
  }

  for (final candDate in candidateDates) {
    final candidate = DayTask(
      id: '__candidate__',
      title: state.title.trim().isEmpty ? 'Task' : state.title.trim(),
      kind: state.kind,
      date: candDate,
      startMinute: schedule.startMinute,
      durationMin: state.durationMin,
    );
    final conflicts = FixedOverlapChecker.findConflicts(
      candidate: candidate,
      existing: filteredExisting,
    );
    if (conflicts.isNotEmpty) {
      final first = conflicts.first;
      final suggested = _suggestNextStartMinute(
        conflictingTask: first,
        userStartDate: state.date,
      );
      return TaskFormConflict(
        conflictingTask: first,
        conflictDate: candDate,
        suggestedStartMinute: suggested,
      );
    }
  }

  return null;
}

List<DayTask> _excludeSelfForConflictCheck({
  required List<DayTask> existingTasks,
  required TaskEditTarget? editTarget,
  required SeriesEditScope? editScope,
}) {
  if (editTarget == null) return existingTasks;
  if (!editTarget.isRepeating) {
    final selfId = editTarget.task!.id;
    return existingTasks.where((t) => t.id != selfId).toList(growable: false);
  }

  final seriesId = editTarget.series!.id;
  final occDate = editTarget.occurrenceDate!;
  final selfId = editTarget.currentOccurrenceId;

  if (editScope == null) {
    // Live preview before the user chooses an edit scope: never self-conflict
    // with other occurrences of the same series being edited.
    return existingTasks
        .where((t) => t.seriesId != seriesId && t.id != selfId)
        .toList(growable: false);
  }

  switch (editScope) {
    case SeriesEditScope.thisTask:
      return existingTasks.where((t) => t.id != selfId).toList(growable: false);
    case SeriesEditScope.thisAndFollowing:
      return existingTasks
          .where((t) {
            if (t.seriesId != seriesId) return true;
            final tOcc = t.occurrenceDate ?? t.date;
            return dateOnly(tOcc).isBefore(occDate);
          })
          .toList(growable: false);
    case SeriesEditScope.allTasks:
      return existingTasks
          .where((t) => t.seriesId != seriesId)
          .toList(growable: false);
  }
}

int? _suggestNextStartMinute({
  required DayTask conflictingTask,
  required DateTime userStartDate,
}) {
  if (!conflictingTask.isTimed) return null;
  final conflictEndEpoch =
      wallClockEpochMinutes(
        conflictingTask.date,
        conflictingTask.startMinute!,
      ) +
      conflictingTask.durationMin;
  final dayStartEpoch = wallClockEpochMinutes(userStartDate, 0);
  final relative = conflictEndEpoch - dayStartEpoch;
  if (relative >= 0 && relative < minutesPerDay) {
    return relative;
  }
  return null;
}

/// Computes the projected [DayBudget] for `state.effectiveCountDate` including
/// the draft task (and excluding the old version of the task if editing).
TaskFormBudgetImpact computeFormBudgetImpact({
  required TaskFormState state,
  required List<DayTask> existingTasks,
  LabelModel? selectedLabel,
}) {
  final schedule = state.storageSchedule;
  final effectiveDate = schedule.date;
  final editId = state.editTarget?.currentOccurrenceId;

  final projected = <DayTask>[
    for (final task in existingTasks)
      if (editId == null || task.id != editId) task,
  ];

  if (state.durationMin > 0) {
    projected.add(
      DayTask(
        id: '__draft_preview__',
        title: state.title.trim().isEmpty ? 'Task' : state.title.trim(),
        label: selectedLabel,
        kind: state.kind,
        date: effectiveDate,
        startMinute: schedule.startMinute,
        durationMin: state.durationMin,
      ),
    );
  }

  final budget = DayBudget.compute(date: effectiveDate, tasks: projected);
  return TaskFormBudgetImpact(budget: budget, effectiveDate: effectiveDate);
}
