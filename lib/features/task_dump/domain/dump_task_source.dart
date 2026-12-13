import 'package:json_annotation/json_annotation.dart';

/// How a Task Dump item was captured (`dump_tasks.source`).
///
/// Pure Dart domain enum (no Flutter imports).
@JsonEnum(valueField: 'key')
enum DumpTaskSource {
  typed('typed', 'Typed'),
  voice('voice', 'Voice');

  DumpTaskSource(this.key, this.label);

  /// Stable database / serialization key.
  final String key;

  /// Human-readable label.
  final String label;

  static DumpTaskSource fromKey(String? key) {
    return DumpTaskSource.values.firstWhere(
      (value) => value.key == key,
      orElse: () => DumpTaskSource.typed,
    );
  }
}
