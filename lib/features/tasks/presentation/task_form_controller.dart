import 'dart:async';

import 'package:meta/meta.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/recurrence_provider.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/duration_hint.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/leisure_labels.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/domain/task_reminder_option.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'task_form_controller.g.dart';

/// Suggested values shown on top of a task's saved values when the Edit Task
/// screen opens (Home slack note, Q30). Nothing is written until the user
/// saves. Round-trips through the edit route's query so it survives a web
/// refresh. Never carries titles.
@immutable
class TaskEditPrefill {
  const TaskEditPrefill({this.durationMin, this.date});

  /// Reads `prefillDuration` / `prefillDate`; returns `null` when neither
  /// holds a valid value.
  static TaskEditPrefill? fromQueryParameters(Map<String, String> query) {
    final duration = int.tryParse(query[durationKey] ?? '');
    final date = TaskFormController._tryParseIsoDate(query[dateKey]);
    final validDuration = duration != null && duration > 0 ? duration : null;
    if (validDuration == null && date == null) return null;
    return TaskEditPrefill(durationMin: validDuration, date: date);
  }

  static const String durationKey = 'prefillDuration';
  static const String dateKey = 'prefillDate';

  final int? durationMin;
  final DateTime? date;

  Map<String, String> toQueryParameters() => <String, String>{
    if (durationMin != null) durationKey: '$durationMin',
    if (date != null) dateKey: formatIsoDate(date!),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskEditPrefill &&
          durationMin == other.durationMin &&
          date == other.date;

  @override
  int get hashCode => Object.hash(durationMin, date);
}

/// Launch arguments for `/task/new` and `/task/:id/edit`.
@immutable
class TaskFormLaunchArgs {
  const TaskFormLaunchArgs.create({
    this.date,
    this.startMinute,
    this.durationMin,
    this.title,
    this.fromDumpId,
    this.initialKind = TaskKind.fixed,
    this.initialRepeatPreset,
  }) : editId = null,
       initialScope = null,
       prefill = null;

  const TaskFormLaunchArgs.edit({
    required String this.editId,
    this.date,
    this.initialScope,
    this.prefill,
  }) : startMinute = null,
       durationMin = null,
       title = null,
       fromDumpId = null,
       initialKind = TaskKind.fixed,
       initialRepeatPreset = null;

  final String? editId;
  final String? date;
  final int? startMinute;
  final int? durationMin;
  final String? title;
  final String? fromDumpId;
  final TaskKind initialKind;
  final TaskRepeatPreset? initialRepeatPreset;
  final SeriesEditScope? initialScope;

  /// Edit only: suggested values applied over the loaded task.
  final TaskEditPrefill? prefill;

  bool get isEdit => editId != null && editId!.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskFormLaunchArgs &&
          editId == other.editId &&
          date == other.date &&
          startMinute == other.startMinute &&
          durationMin == other.durationMin &&
          title == other.title &&
          fromDumpId == other.fromDumpId &&
          initialKind == other.initialKind &&
          initialRepeatPreset == other.initialRepeatPreset &&
          initialScope == other.initialScope &&
          prefill == other.prefill;

  @override
  int get hashCode => Object.hash(
    editId,
    date,
    startMinute,
    durationMin,
    title,
    fromDumpId,
    initialKind,
    initialRepeatPreset,
    initialScope,
    prefill,
  );
}

enum TaskSaveStatus { saved, needsEditScope, conflict, validationError, error }

@immutable
class TaskSaveOutcome {
  const TaskSaveOutcome(this.status, {this.message});

  final TaskSaveStatus status;
  final String? message;
}

/// Manages Create / Edit Task form state, live conflict & budget previews,
/// inline label creation, atomic persistence, and privacy-safe analytics.
@riverpod
class TaskFormController extends _$TaskFormController {
  int _feedbackGeneration = 0;

  /// Past occurrences with check-ins, loaded once for the "usually takes"
  /// hint. `null` until loaded.
  List<DurationHintSample>? _hintSamples;
  Timer? _hintDebounce;

  /// Delay before recomputing the hint while the user types a title.
  static const Duration hintDebounce = Duration(milliseconds: 400);

  @override
  TaskFormState build(TaskFormLaunchArgs args) {
    ref.onDispose(() => _hintDebounce?.cancel());
    final clock = ref.read(clockProvider);
    final profile = ref.read(currentProfileProvider).asData?.value;
    final policy = DayPolicy(timeZone: profile?.timeZone ?? 'UTC');
    final today = policy.today(clock);

    final parsedDate = _tryParseIsoDate(args.date) ?? today;

    if (args.isEdit) {
      unawaited(
        Future<void>.microtask(() => _loadEditTarget(args, parsedDate)),
      );
      return TaskFormState(
        date: parsedDate,
        fixedScope: args.initialScope,
        isLoading: true,
      );
    }

    final initialStart =
        args.startMinute != null &&
            args.startMinute! >= 0 &&
            args.startMinute! < minutesPerDay
        ? args.startMinute
        : null;
    final initialDuration = args.durationMin != null && args.durationMin! > 0
        ? args.durationMin!.clamp(1, kMaxTaskDurationMin)
        : kDefaultTaskDurationMin;
    final initialKind = args.initialKind;
    final initialRemind = defaultRemindOffsetMin(
      kind: initialKind,
      hasTime: initialStart != null,
      profileDefaultMin: profile == null
          ? kDefaultFixedReminderMin
          : profile.notifyTaskDefaultMin,
    );

    final initialRepeat = switch (args.initialRepeatPreset) {
      TaskRepeatPreset.daily => TaskRepeatConfig.daily(),
      TaskRepeatPreset.weekly => TaskRepeatConfig.weekly(parsedDate),
      TaskRepeatPreset.weekdays => TaskRepeatConfig.weekdays(),
      _ => const TaskRepeatConfig.none(),
    };

    final initialState = TaskFormState(
      title: args.title?.trim() ?? '',
      date: parsedDate,
      startMinute: initialStart,
      durationMin: initialDuration,
      kind: initialKind,
      repeat: initialRepeat,
      remindOffsetMin: initialRemind,
      fromDumpId: args.fromDumpId,
    );

    unawaited(Future<void>.microtask(() => _initializeCreate(args)));
    return initialState;
  }

  Future<void> _initializeCreate(TaskFormLaunchArgs args) async {
    if (!ref.mounted) return;
    if (args.fromDumpId != null &&
        args.fromDumpId!.isNotEmpty &&
        state.title.trim().isEmpty) {
      try {
        final dump = await ref
            .read(dumpTaskRepositoryProvider)
            .getDumpTask(args.fromDumpId!);
        if (!ref.mounted) return;
        if (dump != null && state.title.trim().isEmpty) {
          state = state.copyWith(title: dump.title);
        }
      } on Object {
        // Ignore dump lookup errors; user can still type the title.
      }
    }
    if (!ref.mounted) return;
    await _refreshScheduleFeedback();
    await _loadHintSamples();
  }

  Future<void> _loadEditTarget(
    TaskFormLaunchArgs args,
    DateTime fallbackDate,
  ) async {
    if (!ref.mounted) return;
    try {
      final occDate = _tryParseIsoDate(args.date);
      final target = await ref
          .read(taskRepositoryProvider)
          .resolveEditTarget(id: args.editId!, occurrenceDate: occDate);
      if (!ref.mounted) return;
      if (target == null) {
        state = state.copyWith(
          isLoading: false,
          generalError: 'Could not find that task.',
        );
        return;
      }
      final engine = ref.read(recurrenceEngineProvider);
      final loaded = TaskFormState.fromEditTarget(
        target: target,
        recurrenceEngine: engine,
        fixedScope: args.initialScope,
      );
      final prefill = args.prefill;
      state = loaded.copyWith(
        isLeisure: _isLeisureLabelId(loaded.labelId),
        durationMin: prefill?.durationMin?.clamp(1, kMaxTaskDurationMin),
        date: prefill?.date == null ? null : dateOnly(prefill!.date!),
      );
      await _refreshScheduleFeedback();
      await _loadHintSamples();
    } on Object {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        generalError: 'Could not load this task. Please try again.',
      );
    }
  }

  void setTitle(String value) {
    state = state.copyWith(
      title: value,
      clearTitleError: true,
      clearGeneralError: true,
    );
    _hintDebounce?.cancel();
    _hintDebounce = Timer(hintDebounce, () {
      if (ref.mounted) _recomputeHint();
    });
  }

  /// Applies the "usually takes" duration from the current hint.
  void applyDurationHint() {
    final hint = state.durationHint;
    if (hint == null) return;
    setDurationMin(hint.typicalMin);
  }

  void setDate(DateTime value) {
    final normalized = dateOnly(value);
    var nextRepeat = state.repeat;
    if (nextRepeat.preset == TaskRepeatPreset.weekly) {
      nextRepeat = TaskRepeatConfig.weekly(normalized);
    }
    state = state.copyWith(
      date: normalized,
      repeat: nextRepeat,
      clearRepeatError: true,
      clearGeneralError: true,
    );
    unawaited(_refreshScheduleFeedback());
  }

  void setKind(TaskKind kind) {
    if (state.kind == kind) return;
    final profile = ref.read(currentProfileProvider).asData?.value;
    final nextRemind = state.remindManuallyEdited
        ? state.effectiveRemindOffsetMin
        : defaultRemindOffsetMin(
            kind: kind,
            hasTime: state.hasTime,
            profileDefaultMin: profile == null
                ? kDefaultFixedReminderMin
                : profile.notifyTaskDefaultMin,
          );
    state = state.copyWith(
      kind: kind,
      remindOffsetMin: nextRemind,
      clearRemindOffsetMin: nextRemind == null,
      clearConflict: kind == TaskKind.flexible,
      clearGeneralError: true,
    );
    _applyLeisureDefault();
    unawaited(_refreshScheduleFeedback());
  }

  void setStartMinute(int? startMinute) {
    if (startMinute == null) {
      state = state.copyWith(
        clearStartMinute: true,
        clearRemindOffsetMin: true,
        clearConflict: true,
        clearGeneralError: true,
        startTimeSetByUser: false,
      );
      unawaited(_refreshScheduleFeedback());
      return;
    }

    final normalized = startMinute.clamp(0, minutesPerDay - 1);
    final wasUntimed = !state.hasTime;
    final profile = ref.read(currentProfileProvider).asData?.value;
    final nextRemind = (wasUntimed && !state.remindManuallyEdited)
        ? defaultRemindOffsetMin(
            kind: state.kind,
            hasTime: true,
            profileDefaultMin: profile == null
                ? kDefaultFixedReminderMin
                : profile.notifyTaskDefaultMin,
          )
        : state.remindOffsetMin;

    state = state.copyWith(
      startMinute: normalized,
      remindOffsetMin: nextRemind,
      clearRemindOffsetMin: nextRemind == null,
      clearGeneralError: true,
      startTimeSetByUser: true,
    );
    unawaited(_refreshScheduleFeedback());
  }

  void setDurationMin(int durationMin) {
    state = state.copyWith(
      durationMin: durationMin,
      clearDurationError: true,
      clearGeneralError: true,
    );
    _recomputeHint();
    unawaited(_refreshScheduleFeedback());
  }

  void setLabelId(String? labelId, {LabelModel? label}) {
    state = state.copyWith(
      labelId: labelId,
      clearLabelId: labelId == null,
      clearGeneralError: true,
      isLeisure: label != null
          ? isLeisureLabel(label)
          : _isLeisureLabelId(labelId),
    );
    _applyLeisureDefault();
    unawaited(_refreshScheduleFeedback());
  }

  bool _isLeisureLabelId(String? labelId) {
    if (labelId == null) return false;
    final labels =
        ref.read(labelsStreamProvider).asData?.value ?? const <LabelModel>[];
    for (final label in labels) {
      if (label.id == labelId) return isLeisureLabel(label);
    }
    return false;
  }

  /// Leisure = Anytime: a Flexible task with a leisure label drops a start
  /// time the user didn't pick in this form. The user can still add one.
  // PRODUCT-QUESTION: a start time pre-filled from a tapped Calendar hour or
  // free slot is treated as a default and cleared for leisure tasks.
  void _applyLeisureDefault() {
    if (state.isEdit ||
        !state.isLeisureFlexible ||
        !state.hasTime ||
        state.startTimeSetByUser) {
      return;
    }
    state = state.copyWith(
      clearStartMinute: true,
      clearRemindOffsetMin: true,
      clearConflict: true,
    );
  }

  Future<void> _loadHintSamples() async {
    try {
      final checkins = await ref
          .read(checkinRepositoryProvider)
          .getAllActiveCheckins();
      DateTime? from;
      DateTime? to;
      for (final c in checkins) {
        final d = c.occurrenceDate;
        if (d == null) continue;
        if (from == null || d.isBefore(from)) from = d;
        if (to == null || d.isAfter(to)) to = d;
      }
      if (from == null || to == null) {
        _hintSamples = const <DurationHintSample>[];
      } else {
        final tasks = await ref
            .read(taskRepositoryProvider)
            .getRange(addDays(from, -1), addDays(to, 1));
        _hintSamples = DurationHintCalculator.buildSamples(
          tasks: tasks,
          checkins: checkins,
        );
      }
    } on Object {
      _hintSamples = const <DurationHintSample>[];
    }
    if (ref.mounted) _recomputeHint();
  }

  void _recomputeHint() {
    final samples = _hintSamples;
    if (samples == null) return;
    final hint = DurationHintCalculator.compute(
      title: state.title,
      seriesId: state.editTarget?.series?.id,
      plannedDurationMin: state.durationMin,
      samples: samples,
    );
    if (hint == state.durationHint) return;
    state = state.copyWith(durationHint: hint, clearDurationHint: hint == null);
  }

  void setRepeat(TaskRepeatConfig repeat) {
    state = state.copyWith(
      repeat: repeat,
      clearRepeatError: true,
      clearGeneralError: true,
    );
    unawaited(_refreshScheduleFeedback());
  }

  void setRemindOffsetMin(int? offsetMin) {
    state = state.copyWith(
      remindOffsetMin: offsetMin,
      clearRemindOffsetMin: offsetMin == null,
      remindManuallyEdited: true,
      clearGeneralError: true,
    );
  }

  void applyConflictSuggestionStartAt() {
    final suggested = state.conflict?.suggestedStartMinute;
    if (suggested == null) return;
    setStartMinute(suggested);
  }

  void applyConflictSuggestionMakeFlexible() {
    setKind(TaskKind.flexible);
  }

  /// Creates a new label inline from the Label picker and selects it.
  Future<({LabelModel? label, String? error})> createLabelInline({
    required String name,
    required LabelColour colour,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return (label: null, error: 'Give this label a name.');
    }

    final existingLabels =
        ref.read(labelsStreamProvider).asData?.value ?? const <LabelModel>[];
    final duplicate = existingLabels.any(
      (l) =>
          !l.isDeleted && l.name.trim().toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      return (label: null, error: 'You already have a label with that name.');
    }

    final userId = _resolveUserId();
    if (userId == null) {
      return (label: null, error: 'Sign in to create labels.');
    }

    try {
      final nextOrder = existingLabels.isEmpty
          ? 0
          : existingLabels
                    .map((l) => l.sortOrder)
                    .reduce((a, b) => a > b ? a : b) +
                1;
      final created = await ref
          .read(labelRepositoryProvider)
          .createLabel(
            userId: userId,
            name: trimmed,
            colourKey: colour.key,
            sortOrder: nextOrder,
          );
      if (!ref.mounted) return (label: created, error: null);
      setLabelId(created.id, label: created);
      return (label: created, error: null);
    } on Object {
      return (label: null, error: 'Could not save label. Please try again.');
    }
  }

  /// Validates, checks Fixed overlaps, prompts for edit scope if editing a
  /// repeating task, persists atomically, and emits privacy-safe analytics.
  Future<TaskSaveOutcome> submit({SeriesEditScope? chosenScope}) async {
    if (state.isSaving || state.isLoading) {
      return const TaskSaveOutcome(TaskSaveStatus.error);
    }

    final validation = state.validate();
    if (!validation.isValid) {
      state = state.copyWith(
        titleError: validation.titleError,
        clearTitleError: validation.titleError == null,
        durationError: validation.durationError,
        clearDurationError: validation.durationError == null,
        repeatError: validation.repeatError,
        clearRepeatError: validation.repeatError == null,
        clearGeneralError: true,
      );
      return const TaskSaveOutcome(TaskSaveStatus.validationError);
    }

    final effectiveScope = chosenScope ?? state.fixedScope;
    if (state.isEditingRepeating && effectiveScope == null) {
      return const TaskSaveOutcome(TaskSaveStatus.needsEditScope);
    }

    final userId = _resolveUserId();
    if (userId == null) {
      state = state.copyWith(generalError: 'Sign in to save tasks.');
      return const TaskSaveOutcome(
        TaskSaveStatus.error,
        message: 'Sign in to save tasks.',
      );
    }

    state = state.copyWith(isSaving: true, clearGeneralError: true);

    try {
      final taskRepo = ref.read(taskRepositoryProvider);
      final engine = ref.read(recurrenceEngineProvider);
      final schedule = state.storageSchedule;

      // Fresh conflict verification against local DB before writing.
      if (state.kind == TaskKind.fixed && state.hasTime) {
        final checkFrom = addDays(schedule.date, -1);
        final checkTo =
            (state.repeat.isRepeating &&
                effectiveScope != SeriesEditScope.thisTask)
            ? addDays(schedule.date, 91)
            : addDays(schedule.date, 1);
        final existing = await taskRepo.getRange(checkFrom, checkTo);
        if (!ref.mounted) {
          return const TaskSaveOutcome(TaskSaveStatus.error);
        }
        final conflict = detectFormConflict(
          state: state,
          existingTasks: existing,
          recurrenceEngine: engine,
          editScope: effectiveScope,
        );
        if (conflict != null) {
          state = state.copyWith(isSaving: false, conflict: conflict);
          return const TaskSaveOutcome(TaskSaveStatus.conflict);
        }
      }

      if (!state.isEdit) {
        await _saveNewTask(userId: userId, schedule: schedule);
      } else {
        await _saveEditedTask(
          userId: userId,
          schedule: schedule,
          scope: effectiveScope,
        );
      }

      final analytics = ref.read(planBAnalyticsProvider);
      if (state.isEdit) {
        analytics.trackTaskEdited(
          kind: state.kind,
          durationMin: state.durationMin,
          hasTime: state.hasTime,
          repeatType: state.repeat.analyticsType,
          hasLabel: state.labelId != null,
          fromDump: state.fromDumpId != null,
          editScope: effectiveScope,
        );
      } else {
        analytics.trackTaskCreated(
          kind: state.kind,
          durationMin: state.durationMin,
          hasTime: state.hasTime,
          repeatType: state.repeat.analyticsType,
          hasLabel: state.labelId != null,
          fromDump: state.fromDumpId != null,
        );
        if (state.fromDumpId != null && state.fromDumpId!.isNotEmpty) {
          analytics.trackDumpConverted(
            isRepeating: state.repeat.isRepeating,
            kind: state.kind,
          );
        }
      }

      if (ref.mounted) {
        state = state.copyWith(isSaving: false, clearConflict: true);
      }
      return const TaskSaveOutcome(TaskSaveStatus.saved);
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(
          isSaving: false,
          generalError: 'Could not save this task. Please try again.',
        );
      }
      return const TaskSaveOutcome(
        TaskSaveStatus.error,
        message: 'Could not save this task. Please try again.',
      );
    }
  }

  Future<void> _saveNewTask({
    required String userId,
    required ({DateTime date, int? startMinute}) schedule,
  }) async {
    final taskRepo = ref.read(taskRepositoryProvider);
    final engine = ref.read(recurrenceEngineProvider);

    if (state.repeat.isRepeating) {
      final spec = state.repeat.toRecurrenceSpec(schedule.date)!;
      final rrule = engine.buildRrule(spec);
      await taskRepo.createSeriesAndClearDump(
        userId: userId,
        title: state.title.trim(),
        labelId: state.labelId,
        kind: state.kind,
        startMinute: schedule.startMinute,
        durationMin: state.durationMin,
        rrule: rrule,
        startsOn: schedule.date,
        endsOn: state.repeat.effectiveEndsOn(),
        remindOffsetMin: state.effectiveRemindOffsetMin,
        fromDumpId: state.fromDumpId,
      );
    } else {
      await taskRepo.createTaskAndClearDump(
        userId: userId,
        title: state.title.trim(),
        labelId: state.labelId,
        kind: state.kind,
        date: schedule.date,
        startMinute: schedule.startMinute,
        durationMin: state.durationMin,
        remindOffsetMin: state.effectiveRemindOffsetMin,
        fromDumpId: state.fromDumpId,
      );
    }
  }

  Future<void> _saveEditedTask({
    required String userId,
    required ({DateTime date, int? startMinute}) schedule,
    required SeriesEditScope? scope,
  }) async {
    final taskRepo = ref.read(taskRepositoryProvider);
    final engine = ref.read(recurrenceEngineProvider);
    final clock = ref.read(clockProvider);
    final idGenerator = ref.read(idGeneratorProvider);
    final target = state.editTarget!;

    if (!target.isRepeating) {
      final existingTask = target.task!;
      if (state.repeat.isRepeating) {
        final spec = state.repeat.toRecurrenceSpec(schedule.date)!;
        final rrule = engine.buildRrule(spec);
        await taskRepo.convertOneOffTaskToSeries(
          existingTaskId: existingTask.id,
          userId: existingTask.userId,
          title: state.title.trim(),
          labelId: state.labelId,
          kind: state.kind,
          startMinute: schedule.startMinute,
          durationMin: state.durationMin,
          rrule: rrule,
          startsOn: schedule.date,
          endsOn: state.repeat.effectiveEndsOn(),
          remindOffsetMin: state.effectiveRemindOffsetMin,
        );
      } else {
        await taskRepo.updateTask(
          existingTask.copyWith(
            title: state.title.trim(),
            labelId: state.labelId,
            kind: state.kind,
            date: schedule.date,
            startMinute: schedule.startMinute,
            durationMin: state.durationMin,
            remindOffsetMin: state.effectiveRemindOffsetMin,
          ),
        );
      }
      return;
    }

    final series = target.series!;
    final occurrenceDate = target.occurrenceDate!;
    final effectiveScope = scope ?? SeriesEditScope.thisTask;
    final existingExceptions = await taskRepo.getExceptionsForSeries(series.id);

    if (!state.repeat.isRepeating &&
        effectiveScope != SeriesEditScope.thisTask) {
      await taskRepo.convertSeriesToOneOffTask(
        series: series,
        occurrenceDate: occurrenceDate,
        scope: effectiveScope,
        existingExceptions: existingExceptions,
        title: state.title.trim(),
        labelId: state.labelId,
        kind: state.kind,
        date: schedule.date,
        startMinute: schedule.startMinute,
        durationMin: state.durationMin,
        remindOffsetMin: state.effectiveRemindOffsetMin,
      );
      return;
    }

    String? nextRrule;
    DateTime? nextEndsOn;
    var clearEndsOn = false;
    if (effectiveScope != SeriesEditScope.thisTask &&
        state.repeat.isRepeating) {
      final anchor = effectiveScope == SeriesEditScope.allTasks
          ? series.startsOn
          : schedule.date;
      final spec = state.repeat.toRecurrenceSpec(anchor);
      if (spec != null) {
        nextRrule = engine.buildRrule(spec);
      }
      nextEndsOn = state.repeat.effectiveEndsOn();
      clearEndsOn = nextEndsOn == null;
    }

    final changes = SeriesTaskChanges(
      title: state.title.trim(),
      labelId: state.labelId,
      kind: state.kind,
      startMinute: schedule.startMinute,
      durationMin: state.durationMin,
      remindOffsetMin: state.effectiveRemindOffsetMin,
      date: effectiveScope == SeriesEditScope.thisTask ? schedule.date : null,
      rrule: nextRrule,
      endsOn: nextEndsOn,
      clearEndsOn: clearEndsOn,
    );

    final plan = SeriesEditor.planEdit(
      series: series,
      occurrenceDate: occurrenceDate,
      scope: effectiveScope,
      changes: changes,
      clock: clock,
      idGenerator: idGenerator,
      existingExceptions: existingExceptions,
    );
    await taskRepo.applySeriesMutationPlan(plan);
  }

  Future<void> _refreshScheduleFeedback() async {
    final generation = ++_feedbackGeneration;
    final snapshot = state;
    final schedule = snapshot.storageSchedule;
    final taskRepo = ref.read(taskRepositoryProvider);
    final engine = ref.read(recurrenceEngineProvider);

    try {
      final checkFrom = addDays(schedule.date, -1);
      final checkTo =
          (snapshot.kind == TaskKind.fixed &&
              snapshot.hasTime &&
              snapshot.repeat.isRepeating &&
              snapshot.fixedScope != SeriesEditScope.thisTask)
          ? addDays(schedule.date, 91)
          : addDays(schedule.date, 1);

      final existing = await taskRepo.getRange(checkFrom, checkTo);
      if (!ref.mounted || generation != _feedbackGeneration) return;

      final conflict = detectFormConflict(
        state: state,
        existingTasks: existing,
        recurrenceEngine: engine,
      );

      final labels =
          ref.read(labelsStreamProvider).asData?.value ?? const <LabelModel>[];
      LabelModel? selectedLabel;
      if (state.labelId != null) {
        for (final label in labels) {
          if (label.id == state.labelId) {
            selectedLabel = label;
            break;
          }
        }
      }

      final impact = computeFormBudgetImpact(
        state: state,
        existingTasks: existing,
        selectedLabel: selectedLabel,
      );

      state = state.copyWith(
        conflict: conflict,
        clearConflict: conflict == null,
        budgetImpact: impact,
      );
    } on Object {
      // Offline / uninitialized DB in preview tests: keep calm empty feedback.
    }
  }

  String? _resolveUserId() {
    final authUser = ref.read(authUserStreamProvider).asData?.value;
    if (authUser != null && authUser.id.isNotEmpty) return authUser.id;
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile != null && profile.userId.isNotEmpty) return profile.userId;
    final target = state.editTarget;
    if (target?.task != null) return target!.task!.userId;
    if (target?.series != null) return target!.series!.userId;
    return null;
  }

  static DateTime? _tryParseIsoDate(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime.utc(y, m, d);
  }
}
