import 'dart:convert';

import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';

/// PlanB's local reminder types.
enum NotificationKind { morning, task, evening, eveningDump }

/// Privacy-safe notification tap payload used for deep-linking.
///
/// Stores only notification type, ISO date, and (for task reminders) task ID —
/// never task or todo titles.
@immutable
class NotificationPayload {
  NotificationPayload({required this.kind, required DateTime date, this.taskId})
    : date = dateOnly(date);

  factory NotificationPayload.task({
    required String taskId,
    required DateTime date,
  }) {
    return NotificationPayload(
      kind: NotificationKind.task,
      date: date,
      taskId: taskId,
    );
  }

  factory NotificationPayload.morning({required DateTime date}) {
    return NotificationPayload(kind: NotificationKind.morning, date: date);
  }

  factory NotificationPayload.evening({required DateTime date}) {
    return NotificationPayload(kind: NotificationKind.evening, date: date);
  }

  /// Evening voice dump prompt, 30 min before the Sleep task (P13b).
  factory NotificationPayload.eveningDump({required DateTime date}) {
    return NotificationPayload(kind: NotificationKind.eveningDump, date: date);
  }

  final NotificationKind kind;
  final DateTime date;
  final String? taskId;

  /// Encodes this payload to a compact JSON string.
  String encode() {
    return jsonEncode(<String, Object?>{
      'type': kind.name,
      'date': formatIsoDate(date),
      if (taskId != null && taskId!.isNotEmpty) 'taskId': taskId,
    });
  }

  /// Decodes a JSON payload string, returning `null` if missing or malformed.
  static NotificationPayload? tryDecode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) return null;
      final typeStr = decoded['type'];
      final dateStr = decoded['date'];
      if (typeStr is! String || dateStr is! String) return null;
      final kind = switch (typeStr) {
        'task' => NotificationKind.task,
        'morning' => NotificationKind.morning,
        'evening' => NotificationKind.evening,
        'eveningDump' => NotificationKind.eveningDump,
        _ => null,
      };
      if (kind == null) return null;
      final parsedDate = _parseIsoDate(dateStr);
      if (parsedDate == null) return null;
      final rawTaskId = decoded['taskId'];
      final taskId = rawTaskId is String && rawTaskId.trim().isNotEmpty
          ? rawTaskId.trim()
          : null;
      if (kind == NotificationKind.task && taskId == null) return null;
      return NotificationPayload(kind: kind, date: parsedDate, taskId: taskId);
    } on Object {
      return null;
    }
  }

  /// Resolves the GoRouter deep-link route for this notification tap:
  /// - task reminder -> Task Detail (`/task/:id?date=YYYY-MM-DD`)
  /// - morning plan -> Home (`/home`)
  /// - evening todo nudge -> Todo (`/todo`)
  /// - evening dump prompt -> Task Dump with the evening card (`/dump?evening=1`)
  String toRouteLocation() {
    switch (kind) {
      case NotificationKind.morning:
        return '/home';
      case NotificationKind.evening:
        return '/todo';
      case NotificationKind.eveningDump:
        return '/dump?evening=1';
      case NotificationKind.task:
        final id = taskId;
        if (id == null || id.isEmpty) return '/home';
        return '/task/${Uri.encodeComponent(id)}?date=${formatIsoDate(date)}';
    }
  }

  static DateTime? _parseIsoDate(String raw) {
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime.utc(y, m, d);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationPayload &&
          kind == other.kind &&
          date == other.date &&
          taskId == other.taskId;

  @override
  int get hashCode => Object.hash(kind, date, taskId);

  @override
  String toString() =>
      'NotificationPayload(kind: ${kind.name}, date: ${formatIsoDate(date)}, '
      'taskId: $taskId)';
}
