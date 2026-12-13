import 'package:json_annotation/json_annotation.dart';

/// Whether a task is locked to its time or movable.
///
/// Pure Dart domain enum (no Flutter imports).
@JsonEnum(valueField: 'key')
enum TaskKind {
  fixed('fixed', 'Fixed'),
  flexible('flexible', 'Flexible');

  TaskKind(this.key, this.label);

  /// Stable storage / serialization key.
  final String key;

  /// Human-readable UI label.
  final String label;

  static TaskKind fromKey(String? key) {
    return TaskKind.values.firstWhere(
      (kind) => kind.key == key,
      orElse: () => TaskKind.flexible,
    );
  }
}
