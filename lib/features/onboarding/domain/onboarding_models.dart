import 'dart:convert';

import 'package:meta/meta.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Ordered steps in PlanB's 9-step onboarding flow (R5 revamp, D07).
enum OnboardingStep {
  name,
  planBackwards,
  fixedFlexible,
  todoDump,
  labels,
  sleep,
  routine,
  notifications,
  summary;

  /// 1-based step number shown in `"Step X of 9"`.
  int get stepNumber => index + 1;

  /// Total number of steps in the flow.
  static int get totalSteps => OnboardingStep.values.length;

  /// Whether the Figma frame displays the `"Skip"` action in the header row.
  ///
  /// Steps 1–5 show `"Skip"`; later steps do not (Notifications has its own
  /// `"Not now"`).
  bool get showsSkip => index <= OnboardingStep.labels.index;

  /// Whether a Back button is shown (Steps 2–9).
  bool get canGoBack => index > 0;

  /// Next step, or `null` when already at [summary].
  OnboardingStep? get next => index + 1 < OnboardingStep.values.length
      ? OnboardingStep.values[index + 1]
      : null;

  /// Previous step, or `null` when already at [name].
  OnboardingStep? get previous =>
      index > 0 ? OnboardingStep.values[index - 1] : null;

  /// Clamps a raw persisted index safely into a valid [OnboardingStep].
  static OnboardingStep fromIndex(int raw) {
    final clamped = raw.clamp(0, OnboardingStep.values.length - 1);
    return OnboardingStep.values[clamped];
  }
}

/// Formats a minute-of-day offset (`0..1439`) with explicit minutes matching
/// Figma's Sleep time cards (e.g. `"11:00 PM"`, `"7:00 AM"`, `"6:30 AM"`).
String formatClockWithMinutes(int minute) {
  final normalized = minute % minutesPerDay;
  final hour24 = normalized ~/ minutesPerHour;
  final mins = normalized % minutesPerHour;
  final period = hour24 < 12 ? 'AM' : 'PM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final paddedMins = mins.toString().padLeft(2, '0');
  return '$hour12:$paddedMins $period';
}

/// Editable starter label draft held during onboarding before atomic save.
@immutable
class OnboardingLabelDraft {
  const OnboardingLabelDraft({
    required this.key,
    required this.name,
    required this.colourKey,
  });

  factory OnboardingLabelDraft.fromJson(Map<String, Object?> json) {
    return OnboardingLabelDraft(
      key: (json['key'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      colourKey: (json['colour_key'] as String?) ?? 'blue',
    );
  }

  final String key;
  final String name;
  final String colourKey;

  OnboardingLabelDraft copyWith({
    String? key,
    String? name,
    String? colourKey,
  }) {
    return OnboardingLabelDraft(
      key: key ?? this.key,
      name: name ?? this.name,
      colourKey: colourKey ?? this.colourKey,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'key': key,
    'name': name,
    'colour_key': colourKey,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OnboardingLabelDraft &&
          key == other.key &&
          name == other.name &&
          colourKey == other.colourKey;

  @override
  int get hashCode => Object.hash(key, name, colourKey);
}

/// Sleep bedtime & wake-up schedule configured in Step 6.
@immutable
class OnboardingSleepDraft {
  const OnboardingSleepDraft({
    this.bedtimeMinute = defaultBedtimeMinute,
    this.wakeMinute = defaultWakeMinute,
  });

  factory OnboardingSleepDraft.fromJson(Map<String, Object?> json) {
    final bedtime = (json['bedtime_minute'] as num?)?.toInt();
    final wake = (json['wake_minute'] as num?)?.toInt();
    return OnboardingSleepDraft(
      bedtimeMinute: (bedtime ?? defaultBedtimeMinute).clamp(
        0,
        minutesPerDay - 1,
      ),
      wakeMinute: (wake ?? defaultWakeMinute).clamp(0, minutesPerDay - 1),
    );
  }

  /// Default bedtime: 11:00 PM (`23 * 60 = 1380`).
  static const int defaultBedtimeMinute = 23 * 60;

  /// Default wake time: 7:00 AM (`7 * 60 = 420`).
  static const int defaultWakeMinute = 7 * 60;

  /// Local wall-clock bedtime minute (`0..1439`).
  final int bedtimeMinute;

  /// Local wall-clock wake-up minute (`0..1439`).
  final int wakeMinute;

  /// Sleep is valid whenever bedtime and wake-up are distinct minutes.
  bool get isValid => bedtimeMinute != wakeMinute;

  /// Whether sleep starts in the evening before and ends on the wake day.
  bool get crossesMidnight => bedtimeMinute > wakeMinute;

  /// Duration in minutes (`480` for 11:00 PM -> 7:00 AM; `0` if invalid).
  int get durationMin {
    if (!isValid) return 0;
    return (wakeMinute - bedtimeMinute + minutesPerDay) % minutesPerDay;
  }

  /// Persisted `task_series.start_minute` according to PlanB's midnight rule:
  /// negative minutes relative to the wake day's local midnight when crossing
  /// midnight (e.g. `-60` for 11:00 PM), or non-negative when starting at/after
  /// midnight (e.g. `60` for 1:00 AM).
  int get storageStartMinute =>
      crossesMidnight ? bedtimeMinute - minutesPerDay : bedtimeMinute;

  String get formattedBedtime => formatClockWithMinutes(bedtimeMinute);

  String get formattedWakeTime => formatClockWithMinutes(wakeMinute);

  OnboardingSleepDraft copyWith({int? bedtimeMinute, int? wakeMinute}) {
    return OnboardingSleepDraft(
      bedtimeMinute: bedtimeMinute ?? this.bedtimeMinute,
      wakeMinute: wakeMinute ?? this.wakeMinute,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'bedtime_minute': bedtimeMinute,
    'wake_minute': wakeMinute,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OnboardingSleepDraft &&
          bedtimeMinute == other.bedtimeMinute &&
          wakeMinute == other.wakeMinute;

  @override
  int get hashCode => Object.hash(bedtimeMinute, wakeMinute);
}

/// Repeating routine task configured in Step 7. Fixed unless [kind] says
/// otherwise (the starter Lunch is Flexible, Q17).
@immutable
class OnboardingRoutineItemDraft {
  OnboardingRoutineItemDraft({
    required this.id,
    required this.title,
    required this.startMinute,
    required this.durationMin,
    required Set<RecurrenceWeekday> weekdays,
    required this.enabled,
    this.kind = TaskKind.fixed,
    this.labelKey,
    this.isCustom = false,
  }) : assert(
         startMinute >= 0 && startMinute < minutesPerDay,
         'startMinute must be in 0..1439',
       ),
       assert(
         durationMin > 0 && durationMin <= minutesPerDay,
         'durationMin must be in 1..1440',
       ),
       weekdays = Set<RecurrenceWeekday>.unmodifiable(
         weekdays.isEmpty ? allWeekdays : weekdays,
       );

  factory OnboardingRoutineItemDraft.fromJson(Map<String, Object?> json) {
    final rawDays = json['weekdays'];
    final parsedDays = <RecurrenceWeekday>{};
    if (rawDays is List<Object?>) {
      for (final raw in rawDays) {
        if (raw is int && raw >= 1 && raw <= 7) {
          parsedDays.add(RecurrenceWeekday.fromDateTimeWeekday(raw));
        }
      }
    }
    final startMin = ((json['start_minute'] as num?)?.toInt() ?? 9 * 60).clamp(
      0,
      minutesPerDay - 1,
    );
    final duration = ((json['duration_min'] as num?)?.toInt() ?? 60).clamp(
      1,
      minutesPerDay,
    );
    return OnboardingRoutineItemDraft(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      kind: json['kind'] == TaskKind.flexible.name
          ? TaskKind.flexible
          : TaskKind.fixed,
      labelKey: json['label_key'] as String?,
      startMinute: startMin,
      durationMin: duration,
      weekdays: parsedDays.isEmpty ? allWeekdays : parsedDays,
      enabled: (json['enabled'] as bool?) ?? true,
      isCustom: (json['is_custom'] as bool?) ?? false,
    );
  }

  static const Set<RecurrenceWeekday> allWeekdays = <RecurrenceWeekday>{
    RecurrenceWeekday.monday,
    RecurrenceWeekday.tuesday,
    RecurrenceWeekday.wednesday,
    RecurrenceWeekday.thursday,
    RecurrenceWeekday.friday,
    RecurrenceWeekday.saturday,
    RecurrenceWeekday.sunday,
  };

  static const Set<RecurrenceWeekday> mondayToFriday = <RecurrenceWeekday>{
    RecurrenceWeekday.monday,
    RecurrenceWeekday.tuesday,
    RecurrenceWeekday.wednesday,
    RecurrenceWeekday.thursday,
    RecurrenceWeekday.friday,
  };

  static const Set<RecurrenceWeekday> monWedFri = <RecurrenceWeekday>{
    RecurrenceWeekday.monday,
    RecurrenceWeekday.wednesday,
    RecurrenceWeekday.friday,
  };

  static const Set<RecurrenceWeekday> weekendDays = <RecurrenceWeekday>{
    RecurrenceWeekday.saturday,
    RecurrenceWeekday.sunday,
  };

  final String id;
  final String title;
  final TaskKind kind;
  final String? labelKey;
  final int startMinute;
  final int durationMin;
  final Set<RecurrenceWeekday> weekdays;
  final bool enabled;
  final bool isCustom;

  bool get isDaily => weekdays.length == RecurrenceWeekday.values.length;

  bool get crossesMidnight => startMinute + durationMin > minutesPerDay;

  /// Persisted `task_series.start_minute`, normalized to negative if the task
  /// crosses midnight.
  int get storageStartMinute =>
      crossesMidnight ? startMinute - minutesPerDay : startMinute;

  /// Repeat rule for the stored series.
  ///
  /// A task that crosses midnight is stored on the date it ends (PlanB's
  /// midnight rule), so its weekdays shift forward by one day: a Mon–Fri
  /// 10 PM shift counts on Tue–Sat.
  RecurrenceSpec toRecurrenceSpec() {
    if (isDaily) return RecurrenceSpec.daily();
    if (!crossesMidnight) return RecurrenceSpec.weekdays(weekdays);
    return RecurrenceSpec.weekdays({
      for (final day in weekdays)
        RecurrenceWeekday.fromDateTimeWeekday(day.dateTimeWeekday % 7 + 1),
    });
  }

  String get repeatLabel {
    if (isDaily) return 'Daily';
    if (weekdays.length == mondayToFriday.length &&
        weekdays.containsAll(mondayToFriday)) {
      return 'Mon\u2013Fri';
    }
    if (weekdays.length == weekendDays.length &&
        weekdays.containsAll(weekendDays)) {
      return 'Sat\u2013Sun';
    }
    final sorted = weekdays.toList()
      ..sort((a, b) => a.dateTimeWeekday.compareTo(b.dateTimeWeekday));
    return sorted.map(_shortWeekdayName).join(', ');
  }

  /// Subtitle matching Figma `2178:71402`:
  /// - Blocks >= 3h show range + duration + repeat
  ///   (e.g. `"9 AM – 6 PM · 9h · Mon–Fri"`).
  /// - Shorter items show start + duration + repeat
  ///   (e.g. `"7:30 AM · 1h · Daily"`).
  String get subtitle {
    final dur = formatDurationLower(durationMin);
    final timePart = durationMin >= 180
        ? formatTimeRange(startMinute, startMinute + durationMin)
        : formatMinuteOfDay(startMinute);
    return '$timePart \u00B7 $dur \u00B7 $repeatLabel';
  }

  OnboardingRoutineItemDraft copyWith({
    String? id,
    String? title,
    TaskKind? kind,
    String? labelKey,
    bool clearLabelKey = false,
    int? startMinute,
    int? durationMin,
    Set<RecurrenceWeekday>? weekdays,
    bool? enabled,
    bool? isCustom,
  }) {
    return OnboardingRoutineItemDraft(
      id: id ?? this.id,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      labelKey: clearLabelKey ? null : (labelKey ?? this.labelKey),
      startMinute: startMinute ?? this.startMinute,
      durationMin: durationMin ?? this.durationMin,
      weekdays: weekdays ?? this.weekdays,
      enabled: enabled ?? this.enabled,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, Object?> toJson() {
    final sorted = weekdays.toList()
      ..sort((a, b) => a.dateTimeWeekday.compareTo(b.dateTimeWeekday));
    return <String, Object?>{
      'id': id,
      'title': title,
      'kind': kind.name,
      'label_key': labelKey,
      'start_minute': startMinute,
      'duration_min': durationMin,
      'weekdays': sorted.map((d) => d.dateTimeWeekday).toList(growable: false),
      'enabled': enabled,
      'is_custom': isCustom,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! OnboardingRoutineItemDraft) return false;
    return id == other.id &&
        title == other.title &&
        kind == other.kind &&
        labelKey == other.labelKey &&
        startMinute == other.startMinute &&
        durationMin == other.durationMin &&
        weekdays.length == other.weekdays.length &&
        weekdays.containsAll(other.weekdays) &&
        enabled == other.enabled &&
        isCustom == other.isCustom;
  }

  @override
  int get hashCode {
    final sorted = weekdays.toList()
      ..sort((a, b) => a.dateTimeWeekday.compareTo(b.dateTimeWeekday));
    return Object.hash(
      id,
      title,
      kind,
      labelKey,
      startMinute,
      durationMin,
      Object.hashAll(sorted),
      enabled,
      isCustom,
    );
  }
}

/// Complete resumable onboarding draft persisted locally until finished.
@immutable
class OnboardingDraft {
  OnboardingDraft({
    required this.step,
    required this.displayName,
    required List<OnboardingLabelDraft> labels,
    required this.sleep,
    required List<OnboardingRoutineItemDraft> routineItems,
    this.skippedIntro = false,
    this.hasRequestedNotifications = false,
  }) : labels = List<OnboardingLabelDraft>.unmodifiable(labels),
       routineItems = List<OnboardingRoutineItemDraft>.unmodifiable(
         routineItems,
       );

  /// Default starter onboarding state matching Figma `2178:70771`..`71543`.
  factory OnboardingDraft.initial({String? displayName}) {
    return OnboardingDraft(
      step: OnboardingStep.name,
      displayName: displayName?.trim() ?? '',
      labels: defaultStarterLabels,
      sleep: const OnboardingSleepDraft(),
      routineItems: defaultRoutineItems(),
    );
  }

  factory OnboardingDraft.fromJson(Map<String, Object?> json) {
    final stepIndex = (json['step_index'] as num?)?.toInt() ?? 0;
    final rawLabels = json['labels'];
    final labels = rawLabels is List<Object?>
        ? rawLabels
              .whereType<Map<Object?, Object?>>()
              .map(
                (m) =>
                    OnboardingLabelDraft.fromJson(Map<String, Object?>.from(m)),
              )
              .where((l) => l.key.isNotEmpty && l.name.trim().isNotEmpty)
              .toList(growable: false)
        : defaultStarterLabels;

    final rawSleep = json['sleep'];
    final sleep = rawSleep is Map<Object?, Object?>
        ? OnboardingSleepDraft.fromJson(Map<String, Object?>.from(rawSleep))
        : const OnboardingSleepDraft();

    final rawRoutine = json['routine_items'];
    final routineItems = rawRoutine is List<Object?>
        ? rawRoutine
              .whereType<Map<Object?, Object?>>()
              .map(
                (m) => OnboardingRoutineItemDraft.fromJson(
                  Map<String, Object?>.from(m),
                ),
              )
              .where((r) => r.id.isNotEmpty && r.title.trim().isNotEmpty)
              .toList(growable: false)
        : defaultRoutineItems();

    return OnboardingDraft(
      step: OnboardingStep.fromIndex(stepIndex),
      displayName: (json['display_name'] as String?) ?? '',
      labels: labels,
      sleep: sleep,
      routineItems: routineItems,
      skippedIntro: (json['skipped_intro'] as bool?) ?? false,
      hasRequestedNotifications:
          (json['has_requested_notifications'] as bool?) ?? false,
    );
  }

  /// Decodes a persisted JSON string, returning `null` if corrupt.
  static OnboardingDraft? tryDecodeJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<Object?, Object?>) {
        return OnboardingDraft.fromJson(Map<String, Object?>.from(decoded));
      }
      return null;
    } on Object {
      return null;
    }
  }

  static const String sleepLabelKey = 'sleep';

  static const List<OnboardingLabelDraft> defaultStarterLabels =
      <OnboardingLabelDraft>[
        OnboardingLabelDraft(key: 'work', name: 'Work', colourKey: 'blue'),
        OnboardingLabelDraft(key: 'sleep', name: 'Sleep', colourKey: 'green'),
        OnboardingLabelDraft(key: 'health', name: 'Health', colourKey: 'pink'),
        OnboardingLabelDraft(
          key: 'essentials',
          name: 'Essentials',
          colourKey: 'yellow',
        ),
        OnboardingLabelDraft(key: 'meals', name: 'Meals', colourKey: 'orange'),
        OnboardingLabelDraft(key: 'travel', name: 'Travel', colourKey: 'red'),
        OnboardingLabelDraft(
          key: 'personal',
          name: 'Personal',
          colourKey: 'grey',
        ),
      ];

  static List<OnboardingRoutineItemDraft> defaultRoutineItems() =>
      <OnboardingRoutineItemDraft>[
        OnboardingRoutineItemDraft(
          id: 'getting_ready',
          title: 'Getting Ready',
          labelKey: 'essentials',
          startMinute: 7 * 60 + 30,
          durationMin: 60,
          weekdays: OnboardingRoutineItemDraft.allWeekdays,
          enabled: true,
        ),
        OnboardingRoutineItemDraft(
          id: 'commute',
          title: 'Commute',
          labelKey: 'travel',
          startMinute: 8 * 60 + 30,
          durationMin: 30,
          weekdays: OnboardingRoutineItemDraft.mondayToFriday,
          enabled: true,
        ),
        OnboardingRoutineItemDraft(
          id: 'work',
          title: 'Work',
          labelKey: 'work',
          startMinute: 9 * 60,
          durationMin: 9 * 60,
          weekdays: OnboardingRoutineItemDraft.mondayToFriday,
          enabled: true,
        ),
        OnboardingRoutineItemDraft(
          id: 'lunch',
          title: 'Lunch',
          kind: TaskKind.flexible,
          labelKey: 'meals',
          startMinute: 13 * 60,
          durationMin: 60,
          weekdays: OnboardingRoutineItemDraft.allWeekdays,
          enabled: true,
        ),
        OnboardingRoutineItemDraft(
          id: 'dinner',
          title: 'Dinner',
          labelKey: 'meals',
          startMinute: 20 * 60,
          durationMin: 60,
          weekdays: OnboardingRoutineItemDraft.allWeekdays,
          enabled: true,
        ),
        OnboardingRoutineItemDraft(
          id: 'workout',
          title: 'Workout',
          labelKey: 'health',
          startMinute: 6 * 60 + 30,
          durationMin: 60,
          weekdays: OnboardingRoutineItemDraft.monWedFri,
          enabled: false,
        ),
      ];

  final OnboardingStep step;
  final String displayName;
  final List<OnboardingLabelDraft> labels;
  final OnboardingSleepDraft sleep;
  final List<OnboardingRoutineItemDraft> routineItems;
  final bool skippedIntro;
  final bool hasRequestedNotifications;

  /// Trimmed display name, or `null` if blank.
  String? get normalizedDisplayName {
    final trimmed = displayName.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Finds a label by [key], or returns `null` if unset or removed.
  OnboardingLabelDraft? labelByKey(String? key) {
    if (key == null || key.isEmpty) return null;
    for (final label in labels) {
      if (label.key == key) return label;
    }
    return null;
  }

  /// Active routine items toggled on in Step 7.
  List<OnboardingRoutineItemDraft> get enabledRoutineItems =>
      routineItems.where((item) => item.enabled).toList(growable: false);

  OnboardingDraft copyWith({
    OnboardingStep? step,
    String? displayName,
    List<OnboardingLabelDraft>? labels,
    OnboardingSleepDraft? sleep,
    List<OnboardingRoutineItemDraft>? routineItems,
    bool? skippedIntro,
    bool? hasRequestedNotifications,
  }) {
    return OnboardingDraft(
      step: step ?? this.step,
      displayName: displayName ?? this.displayName,
      labels: labels ?? this.labels,
      sleep: sleep ?? this.sleep,
      routineItems: routineItems ?? this.routineItems,
      skippedIntro: skippedIntro ?? this.skippedIntro,
      hasRequestedNotifications:
          hasRequestedNotifications ?? this.hasRequestedNotifications,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'step_index': step.index,
    'display_name': displayName,
    'labels': labels.map((l) => l.toJson()).toList(growable: false),
    'sleep': sleep.toJson(),
    'routine_items': routineItems
        .map((r) => r.toJson())
        .toList(growable: false),
    'skipped_intro': skippedIntro,
    'has_requested_notifications': hasRequestedNotifications,
  };

  String encodeJson() => jsonEncode(toJson());

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! OnboardingDraft) return false;
    if (step != other.step ||
        displayName != other.displayName ||
        sleep != other.sleep ||
        skippedIntro != other.skippedIntro ||
        hasRequestedNotifications != other.hasRequestedNotifications ||
        labels.length != other.labels.length ||
        routineItems.length != other.routineItems.length) {
      return false;
    }
    for (var i = 0; i < labels.length; i++) {
      if (labels[i] != other.labels[i]) return false;
    }
    for (var i = 0; i < routineItems.length; i++) {
      if (routineItems[i] != other.routineItems[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    step,
    displayName,
    Object.hashAll(labels),
    sleep,
    Object.hashAll(routineItems),
    skippedIntro,
    hasRequestedNotifications,
  );
}

/// One coloured arc segment in the head start step's donut preview.
@immutable
class OnboardingDonutSegment {
  const OnboardingDonutSegment({
    required this.title,
    required this.durationMin,
    required this.colourKey,
  });

  final String title;
  final int durationMin;
  final String? colourKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OnboardingDonutSegment &&
          title == other.title &&
          durationMin == other.durationMin &&
          colourKey == other.colourKey;

  @override
  int get hashCode => Object.hash(title, durationMin, colourKey);
}

/// Computed typical weekday & weekend budgets for the head start step,
/// derived directly from P04's [DayBudget] and [RecurrenceEngine].
@immutable
class OnboardingSummary {
  OnboardingSummary({
    required this.weekdayBudget,
    required this.weekendBudget,
    required List<OnboardingDonutSegment> weekdaySegments,
  }) : weekdaySegments = List<OnboardingDonutSegment>.unmodifiable(
         weekdaySegments,
       );

  final DayBudget weekdayBudget;
  final DayBudget weekendBudget;
  final List<OnboardingDonutSegment> weekdaySegments;
}

/// Computes the head start [OnboardingSummary] for [draft] using [DayBudget]
/// and [RecurrenceEngine] on a representative weekday (Monday) and weekend
/// (Saturday).
OnboardingSummary computeOnboardingSummary(
  OnboardingDraft draft,
  RecurrenceEngine recurrenceEngine,
) {
  // Representative reference dates: Wednesday 2026-12-16 and Saturday
  // 2026-12-19.
  final anchorStart = DateTime.utc(2026, 12, 7);
  final sampleWeekday = DateTime.utc(2026, 12, 16);
  final sampleWeekend = DateTime.utc(2026, 12, 19);
  final dummyTs = DateTime.utc(2026, 12, 7);

  final labelsById = <String, LabelModel>{
    for (var i = 0; i < draft.labels.length; i++)
      draft.labels[i].key: LabelModel(
        id: draft.labels[i].key,
        userId: 'preview',
        name: draft.labels[i].name,
        colourKey: draft.labels[i].colourKey,
        sortOrder: i,
        createdAt: dummyTs,
        updatedAt: dummyTs,
      ),
  };

  final seriesList = <TaskSeriesModel>[];
  if (draft.sleep.isValid) {
    final sleepLabel = draft.labelByKey(OnboardingDraft.sleepLabelKey);
    seriesList.add(
      TaskSeriesModel(
        id: 'preview_sleep',
        userId: 'preview',
        title: 'Sleep',
        labelId: sleepLabel?.key,
        kind: TaskKind.fixed,
        startMinute: draft.sleep.storageStartMinute,
        durationMin: draft.sleep.durationMin,
        rrule: recurrenceEngine.buildRrule(RecurrenceSpec.daily()),
        startsOn: anchorStart,
        isSleep: true,
        createdAt: dummyTs,
        updatedAt: dummyTs,
      ),
    );
  }

  for (final item in draft.enabledRoutineItems) {
    final label = draft.labelByKey(item.labelKey);
    seriesList.add(
      TaskSeriesModel(
        id: 'preview_${item.id}',
        userId: 'preview',
        title: item.title.trim(),
        labelId: label?.key,
        kind: item.kind,
        startMinute: item.storageStartMinute,
        durationMin: item.durationMin,
        rrule: recurrenceEngine.buildRrule(item.toRecurrenceSpec()),
        startsOn: anchorStart,
        createdAt: dummyTs,
        updatedAt: dummyTs,
      ),
    );
  }

  final weekdayTasks = recurrenceEngine.resolveRange(
    from: sampleWeekday,
    to: sampleWeekday,
    seriesList: seriesList,
    tasks: const [],
    labelsById: labelsById,
  );
  final weekendTasks = recurrenceEngine.resolveRange(
    from: sampleWeekend,
    to: sampleWeekend,
    seriesList: seriesList,
    tasks: const [],
    labelsById: labelsById,
  );

  final weekdayBudget = DayBudget.compute(
    date: sampleWeekday,
    tasks: weekdayTasks,
  );
  final weekendBudget = DayBudget.compute(
    date: sampleWeekend,
    tasks: weekendTasks,
  );

  final segments = weekdayTasks
      .map(
        (task) => OnboardingDonutSegment(
          title: task.title,
          durationMin: task.durationMin,
          colourKey: task.label?.colourKey,
        ),
      )
      .toList(growable: false);

  return OnboardingSummary(
    weekdayBudget: weekdayBudget,
    weekendBudget: weekendBudget,
    weekdaySegments: segments,
  );
}

String _shortWeekdayName(RecurrenceWeekday weekday) {
  return switch (weekday) {
    RecurrenceWeekday.monday => 'Mon',
    RecurrenceWeekday.tuesday => 'Tue',
    RecurrenceWeekday.wednesday => 'Wed',
    RecurrenceWeekday.thursday => 'Thu',
    RecurrenceWeekday.friday => 'Fri',
    RecurrenceWeekday.saturday => 'Sat',
    RecurrenceWeekday.sunday => 'Sun',
  };
}

/// Text for the head start step (Figma `2195:78876`), computed from the
/// routine just entered.
@immutable
class OnboardingHeadStartCopy {
  const OnboardingHeadStartCopy({
    required this.title,
    required this.subtitle,
    required this.weekendLine,
  });

  final String title;
  final String subtitle;
  final String weekendLine;
}

/// Builds [OnboardingHeadStartCopy] from a computed [OnboardingSummary].
OnboardingHeadStartCopy headStartCopy(OnboardingSummary summary) {
  final weekday = summary.weekdayBudget;
  final weekend = summary.weekendBudget;
  final planned = formatDurationLower(weekday.plannedMin);
  final available = formatDurationLower(weekday.availableMin);
  final weekendAvailable = formatDurationLower(weekend.availableMin);

  // PRODUCT-QUESTION: Figma only shows the normal case; the copy for a
  // routine that fills or exceeds 24 hours is ours.
  final subtitle = weekday.isOverBudget
      ? 'That’s more than 24 hours. Go back to trim your routine.'
      : weekday.availableMin == 0
      ? 'That’s your whole day. Go back to trim your routine if you '
            'need room.'
      : 'That’s your head start. Let’s place the $available '
            'that’s left.';

  final weekendLine = weekend.availableMin > weekday.availableMin
      ? 'Weekends have more free time: about $weekendAvailable available.'
      : weekend.availableMin == weekday.availableMin
      ? 'Weekends have the same schedule: $weekendAvailable available.'
      : 'Weekends have about $weekendAvailable available.';

  return OnboardingHeadStartCopy(
    title: 'Your weekday is already $planned planned',
    subtitle: subtitle,
    weekendLine: weekendLine,
  );
}
