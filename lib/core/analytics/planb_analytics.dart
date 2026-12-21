import 'package:meta/meta.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Default state for the Settings "Share usage data" toggle.
///
/// Deferred decision D10: PostHog usage sharing defaults to OFF until decided.
// PRODUCT-QUESTION: Confirm final default for the Settings "Share usage data"
// toggle (P10b prompt suggests default on; deferred D10 sets default off until
// decided).
const bool kDefaultShareUsageData = false;

/// Property keys that MUST NEVER be forwarded to analytics because they may
/// carry user-authored titles, personal names, emails, or free text.
const Set<String> kForbiddenAnalyticsPropertyKeys = <String>{
  'title',
  'task_title',
  'todo_title',
  'dump_title',
  'name',
  'display_name',
  'user_name',
  'username',
  'label_name',
  'email',
  'phone',
  'address',
  'text',
  'transcript',
  'body',
  'notes',
  'description',
  'message',
  'content',
  'input',
  'query',
  'raw_text',
};

/// Maximum length for any string analytics property value. Values longer than
/// this are stripped to prevent accidental free-text leaks.
const int kMaxAnalyticsStringLength = 64;

/// Returns `true` when [key] is safe to include as an analytics property name.
bool isAllowedAnalyticsPropertyKey(String key) {
  final normalized = key.trim().toLowerCase();
  if (normalized.isEmpty) return false;
  if (kForbiddenAnalyticsPropertyKeys.contains(normalized)) return false;
  for (final token in const <String>[
    'title',
    'email',
    'transcript',
    'display_name',
    'label_name',
    'free_text',
  ]) {
    if (normalized.contains(token)) return false;
  }
  return true;
}

/// Filters [properties] to enforce PlanB's strict privacy rule:
/// - Drops any forbidden key that could hold titles, names, emails, or free
///   text.
/// - Drops `null` values and non-primitive objects.
/// - Drops strings longer than [kMaxAnalyticsStringLength] or containing
///   newlines or email addresses.
Map<String, Object> sanitizeAnalyticsProperties(
  Map<String, Object?> properties,
) {
  final sanitized = <String, Object>{};
  for (final entry in properties.entries) {
    final key = entry.key.trim();
    if (!isAllowedAnalyticsPropertyKey(key)) continue;
    final value = entry.value;
    if (value == null) continue;
    if (value is bool || value is int || value is double) {
      sanitized[key] = value;
      continue;
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.length > kMaxAnalyticsStringLength) continue;
      if (trimmed.contains('\n') || trimmed.contains('\r')) continue;
      if (trimmed.contains('@') && trimmed.contains('.')) continue;
      sanitized[key] = trimmed;
    }
  }
  return sanitized;
}

/// Privacy-safe analytics interface for PlanB.
///
/// Rules (see `AGENTS.md` and `docs/planb-tech-stack.md`):
/// - Events MUST NEVER include task, todo, or dump titles or any free-text user
///   content.
/// - Users are identified strictly by their Supabase user ID (never email or
///   display name).
/// - All tracking respects the Settings "Share usage data" toggle.
abstract class PlanBAnalytics {
  const PlanBAnalytics();

  /// Records an analytics event with strictly non-PII properties.
  void track(String event, Map<String, Object?> properties);

  /// Identifies the active user strictly by Supabase [userId] (no PII).
  void identify(String userId) {}

  /// Clears user identity (called on sign-out and account deletion).
  void reset() {}

  /// Enables or disables analytics collection (driven by Settings toggle).
  void setEnabled({required bool enabled}) {}
}

/// Default no-op analytics sink used when PostHog is unconfigured or in tests.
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

/// In-memory analytics recorder used in unit, widget, and integration tests.
class RecordingPlanBAnalytics extends PlanBAnalytics {
  RecordingPlanBAnalytics({
    bool initiallyEnabled = true,
    this.respectConsentToggle = false,
  }) : _enabled = initiallyEnabled;

  /// When `false` (default), [setEnabled] updates [isEnabled] only when
  /// [respectConsentToggle] is `true`, keeping existing feature tests that
  /// override `planBAnalyticsProvider` independent of the default-OFF D10
  /// consent toggle.
  final bool respectConsentToggle;

  final List<RecordedAnalyticsEvent> _events = <RecordedAnalyticsEvent>[];
  final List<String> _identifiedUserIds = <String>[];
  int _resetCount = 0;
  bool _enabled;

  List<RecordedAnalyticsEvent> get events =>
      List<RecordedAnalyticsEvent>.unmodifiable(_events);

  List<String> get identifiedUserIds =>
      List<String>.unmodifiable(_identifiedUserIds);

  int get resetCount => _resetCount;

  bool get isEnabled => _enabled;

  void clear() {
    _events.clear();
    _identifiedUserIds.clear();
    _resetCount = 0;
  }

  @override
  void track(String event, Map<String, Object?> properties) {
    if (!_enabled) return;
    _events.add(
      RecordedAnalyticsEvent(
        event: event,
        properties: sanitizeAnalyticsProperties(properties),
      ),
    );
  }

  @override
  void identify(String userId) {
    if (!_enabled || userId.trim().isEmpty) return;
    _identifiedUserIds.add(userId.trim());
  }

  @override
  void reset() {
    _resetCount += 1;
  }

  @override
  void setEnabled({required bool enabled}) {
    if (!respectConsentToggle) return;
    _enabled = enabled;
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

/// Typed, privacy-safe app lifecycle analytics helpers.
extension PlanBAppAnalytics on PlanBAnalytics {
  void trackAppOpened({
    required String platform,
    required String environment,
    required bool isSignedIn,
    bool isResume = false,
  }) {
    track('app_opened', <String, Object?>{
      'platform': platform,
      'environment': environment,
      'is_signed_in': isSignedIn,
      'is_resume': isResume,
    });
  }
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
  void trackOnboardingStep({
    required String stepName,
    required int stepIndex,
    required String action,
  }) {
    track('onboarding_step', <String, Object?>{
      'step_name': stepName,
      'step_index': stepIndex,
      'action': action,
    });
  }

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

/// Typed, privacy-safe Charts analytics helpers.
extension PlanBChartsAnalytics on PlanBAnalytics {
  void trackChartViewed({
    required String rangeKind,
    required String subView,
    required bool isEmpty,
  }) {
    track('chart_viewed', <String, Object?>{
      'range_kind': rangeKind,
      'sub_view': subView,
      'is_empty': isEmpty,
    });
  }
}

/// Typed, privacy-safe Settings analytics helpers.
///
/// Never include user display names, email addresses, or label names in
/// property values.
extension PlanBSettingsAnalytics on PlanBAnalytics {
  void trackSettingsChanged({required String settingKey, String? value}) {
    track('settings_changed', <String, Object?>{
      'setting_key': settingKey,
      'value': ?value,
    });
  }
}

/// Typed, privacy-safe Home R1 card analytics helpers.
///
/// Intentionally omits task titles, dump titles, and label names so personal
/// text can never be logged.
extension PlanBHomeRevampAnalytics on PlanBAnalytics {
  void trackHomeCardShown({
    required String cardType,
    int? availableMin,
    int? overByMin,
    int? suggestionCount,
    int? waitingDumpCount,
    int? fittingDumpCount,
    String? trigger,
    String? countdownFormat,
    String? taskDurationBucket,
    bool? hasTopLabel,
    bool? hasNextFixed,
  }) {
    track('home_card_shown', <String, Object?>{
      'card_type': cardType,
      'available_min': ?availableMin,
      'over_by_min': ?overByMin,
      'suggestion_count': ?suggestionCount,
      'waiting_dump_count': ?waitingDumpCount,
      'fitting_dump_count': ?fittingDumpCount,
      'trigger': ?trigger,
      'countdown_format': ?countdownFormat,
      'duration_bucket': ?taskDurationBucket,
      'has_top_label': ?hasTopLabel,
      'has_next_fixed': ?hasNextFixed,
    });
  }

  void trackHomeCardTapped({
    required String cardType,
    required String action,
    String? taskDurationBucket,
    String? outcome,
    int? actualDurationMin,
  }) {
    track('home_card_tapped', <String, Object?>{
      'card_type': cardType,
      'action': action,
      'duration_bucket': ?taskDurationBucket,
      'outcome': ?outcome,
      if (actualDurationMin != null)
        'actual_duration_bucket': durationBucket(actualDurationMin),
    });
  }
}
