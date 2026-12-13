import 'package:meta/meta.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Privacy-safe analytics interface for PlanB.
///
/// Rules (see `AGENTS.md` and `docs/planb-tech-stack.md`):
/// - Events MUST NEVER include task, todo, or dump titles or any free-text user
///   content.
/// - P10b swaps [NoOpPlanBAnalytics] for the PostHog implementation behind this
///   interface.
abstract class PlanBAnalytics {
  const PlanBAnalytics();

  /// Records an analytics event with strictly non-PII properties.
  void track(String event, Map<String, Object?> properties);
}

/// Default no-op analytics sink used until PostHog is initialized (P10b) or
/// when usage sharing is disabled.
class NoOpPlanBAnalytics extends PlanBAnalytics {
  const NoOpPlanBAnalytics();

  @override
  void track(String event, Map<String, Object?> properties) {}
}

/// Immutable captured analytics event for tests.
@immutable
class RecordedAnalyticsEvent {
  RecordedAnalyticsEvent({
    required this.event,
    required Map<String, Object?> properties,
  }) : properties = Map<String, Object?>.unmodifiable(properties);

  final String event;
  final Map<String, Object?> properties;

  @override
  String toString() => 'RecordedAnalyticsEvent($event, $properties)';
}

/// In-memory analytics recorder used in unit and widget tests.
class RecordingPlanBAnalytics extends PlanBAnalytics {
  RecordingPlanBAnalytics();

  final List<RecordedAnalyticsEvent> _events = <RecordedAnalyticsEvent>[];

  List<RecordedAnalyticsEvent> get events =>
      List<RecordedAnalyticsEvent>.unmodifiable(_events);

  void clear() => _events.clear();

  @override
  void track(String event, Map<String, Object?> properties) {
    _events.add(RecordedAnalyticsEvent(event: event, properties: properties));
  }
}

/// Buckets a task duration in minutes into a privacy-safe analytics label.
String durationBucket(int durationMin) {
  if (durationMin <= 15) return '<=15m';
  if (durationMin <= 30) return '16-30m';
  if (durationMin <= 60) return '31-60m';
  if (durationMin <= 120) return '1-2h';
  if (durationMin <= 240) return '2-4h';
  return '>4h';
}

/// Typed, privacy-safe task analytics helpers.
///
/// Intentionally omits any `title` parameter so titles can never be logged.
extension PlanBTaskAnalytics on PlanBAnalytics {
  void trackTaskCreated({
    required TaskKind kind,
    required int durationMin,
    required bool hasTime,
    required String repeatType,
    required bool hasLabel,
    required bool fromDump,
  }) {
    track('task_created', <String, Object?>{
      'kind': kind.name,
      'duration_bucket': durationBucket(durationMin),
      'has_time': hasTime,
      'repeat_type': repeatType,
      'has_label': hasLabel,
      'from_dump': fromDump,
    });
  }

  void trackTaskEdited({
    required TaskKind kind,
    required int durationMin,
    required bool hasTime,
    required String repeatType,
    required bool hasLabel,
    required bool fromDump,
    SeriesEditScope? editScope,
  }) {
    track('task_edited', <String, Object?>{
      'kind': kind.name,
      'duration_bucket': durationBucket(durationMin),
      'has_time': hasTime,
      'repeat_type': repeatType,
      'has_label': hasLabel,
      'from_dump': fromDump,
      if (editScope != null) 'edit_scope': editScope.name,
    });
  }

  void trackTaskDeleted({
    required TaskKind kind,
    required int durationMin,
    required bool hasTime,
    required bool isRepeating,
    required bool hasLabel,
    SeriesEditScope? deleteScope,
  }) {
    track('task_deleted', <String, Object?>{
      'kind': kind.name,
      'duration_bucket': durationBucket(durationMin),
      'has_time': hasTime,
      'is_repeating': isRepeating,
      'has_label': hasLabel,
      if (deleteScope != null) 'delete_scope': deleteScope.name,
    });
  }
}

/// Typed, privacy-safe Todo analytics helpers.
///
/// Intentionally omits any `title` parameter so todo titles can never be
/// logged.
extension PlanBTodoAnalytics on PlanBAnalytics {
  void trackTodoCreated({required String dateBucket}) {
    track('todo_created', <String, Object?>{'date_bucket': dateBucket});
  }

  void trackTodoToggled({required bool isDone, required bool wasOverdue}) {
    track('todo_toggled', <String, Object?>{
      'is_done': isDone,
      'was_overdue': wasOverdue,
    });
  }

  void trackTodoEdited() {
    track('todo_edited', const <String, Object?>{});
  }

  void trackTodoDeleted({required bool wasDone, required bool wasOverdue}) {
    track('todo_deleted', <String, Object?>{
      'was_done': wasDone,
      'was_overdue': wasOverdue,
    });
  }

  void trackTodoMoved({required String targetDateBucket}) {
    track('todo_moved', <String, Object?>{
      'target_date_bucket': targetDateBucket,
    });
  }
}

/// Typed, privacy-safe Task Dump analytics helpers.
///
/// Intentionally omits any `title` or transcript parameter so dump titles can
/// never be logged.
extension PlanBDumpAnalytics on PlanBAnalytics {
  void trackDumpCreated({required DumpTaskSource source}) {
    track('dump_created', <String, Object?>{'source': source.name});
  }

  void trackDumpConverted({required bool isRepeating, required TaskKind kind}) {
    track('dump_converted', <String, Object?>{
      'is_repeating': isRepeating,
      'kind': kind.name,
    });
  }

  void trackDumpDeleted({
    required DumpTaskSource source,
    required bool wasCleared,
  }) {
    track('dump_deleted', <String, Object?>{
      'source': source.name,
      'was_cleared': wasCleared,
    });
  }
}

/// Typed, privacy-safe Onboarding analytics helpers.
///
/// Intentionally omits user display name, label names, and custom routine
/// titles so personal text is never logged.
extension PlanBOnboardingAnalytics on PlanBAnalytics {
  void trackOnboardingCompleted({
    required int labelCount,
    required int routineCount,
    required int sleepDurationMin,
    required bool skippedIntro,
  }) {
    track('onboarding_completed', <String, Object?>{
      'label_count': labelCount,
      'routine_count': routineCount,
      'sleep_duration_min': sleepDurationMin,
      'skipped_intro': skippedIntro,
    });
  }
}
