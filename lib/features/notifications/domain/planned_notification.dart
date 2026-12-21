import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';

/// Reserved 32-bit notification ID range owned exclusively by PlanB's local
/// reminder scheduler (`410000..419999`).
///
/// Rescheduling cancels ONLY IDs in this range so PlanB is idempotent and
/// never touches notifications owned by other subsystems.
abstract final class PlanBNotificationIds {
  static const int minOwnedId = 410000;
  static const int maxOwnedId = 419999;

  static const int _morningBase = 410000;
  static const int _morningSpan = 1000;

  static const int _eveningBase = 411000;
  static const int _eveningSpan = 1000;

  static const int _taskBase = 412000;
  static const int _taskSpan = 7000;

  static const int _eveningDumpBase = 419000;
  static const int _eveningDumpSpan = 1000;

  static final DateTime _epoch = DateTime.utc(2020);

  /// Returns `true` iff [id] belongs to PlanB's managed notification namespace.
  static bool isOwnedId(int id) => id >= minOwnedId && id <= maxOwnedId;

  /// Deterministic owned ID for a morning plan notification on [date].
  static int morningIdForDate(DateTime date) {
    final offset = daysBetween(_epoch, dateOnly(date)) % _morningSpan;
    return _morningBase + (offset < 0 ? offset + _morningSpan : offset);
  }

  /// Deterministic owned ID for an evening todo nudge on [date].
  static int eveningIdForDate(DateTime date) {
    final offset = daysBetween(_epoch, dateOnly(date)) % _eveningSpan;
    return _eveningBase + (offset < 0 ? offset + _eveningSpan : offset);
  }

  /// Deterministic owned ID for an evening dump prompt on the evening [date].
  static int eveningDumpIdForDate(DateTime date) {
    final offset = daysBetween(_epoch, dateOnly(date)) % _eveningDumpSpan;
    return _eveningDumpBase + (offset < 0 ? offset + _eveningDumpSpan : offset);
  }

  /// Deterministic owned ID for a task reminder identified by [stableKey],
  /// linearly probing within `[_taskBase, _taskBase + _taskSpan)` if an ID
  /// already exists in [usedIds].
  static int allocateTaskId(String stableKey, Set<int> usedIds) {
    final slot = _fnv1a32(stableKey) % _taskSpan;
    for (var probe = 0; probe < _taskSpan; probe++) {
      final candidate = _taskBase + ((slot + probe) % _taskSpan);
      if (!usedIds.contains(candidate)) {
        usedIds.add(candidate);
        return candidate;
      }
    }
    // Unreachable for <= 60 notifications; fallback safely within owned range.
    final fallback = _taskBase + slot;
    usedIds.add(fallback);
    return fallback;
  }

  static int _fnv1a32(String input) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}

/// A single resolved local notification ready to schedule on mobile or web.
@immutable
class PlannedNotification {
  PlannedNotification({
    required this.id,
    required this.kind,
    required DateTime fireAtUtc,
    required this.timeZone,
    required this.title,
    required this.body,
    required this.payload,
  }) : assert(
         PlanBNotificationIds.isOwnedId(id),
         'PlannedNotification id must be inside PlanBNotificationIds range',
       ),
       fireAtUtc = fireAtUtc.toUtc();

  final int id;
  final NotificationKind kind;
  final DateTime fireAtUtc;
  final String timeZone;
  final String title;
  final String body;
  final NotificationPayload payload;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlannedNotification &&
          id == other.id &&
          kind == other.kind &&
          fireAtUtc == other.fireAtUtc &&
          timeZone == other.timeZone &&
          title == other.title &&
          body == other.body &&
          payload == other.payload;

  @override
  int get hashCode =>
      Object.hash(id, kind, fireAtUtc, timeZone, title, body, payload);

  @override
  String toString() =>
      'PlannedNotification(id: $id, kind: ${kind.name}, '
      'fireAtUtc: ${fireAtUtc.toIso8601String()}, title: $title, body: $body)';
}
