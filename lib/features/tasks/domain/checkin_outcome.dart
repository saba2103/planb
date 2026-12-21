import 'package:json_annotation/json_annotation.dart';

/// Optional outcome recorded on `public.task_checkins` for a past task
/// occurrence.
///
/// Tasks are still never marked done:
/// - No check-in, [asPlanned], and [ranOver] all count as completed once a
///   task's end time passes (or end of day for untimed tasks).
/// - [skipped] is the only exception: a skipped task does not count as
///   completed in Charts.
@JsonEnum(valueField: 'key')
enum CheckinOutcome {
  asPlanned('as_planned', 'As planned'),
  skipped('skipped', 'Skipped'),
  ranOver('ran_over', 'Ran over');

  CheckinOutcome(this.key, this.label);

  /// Stable database / serialization key.
  final String key;

  /// Calm human-readable label.
  final String label;

  /// Whether this outcome still counts as completed once the task has ended.
  bool get countsAsCompleted => this != CheckinOutcome.skipped;

  static CheckinOutcome? tryFromKey(String? key) {
    if (key == null) return null;
    for (final value in CheckinOutcome.values) {
      if (value.key == key) return value;
    }
    return null;
  }

  static CheckinOutcome fromKey(String key) {
    final parsed = tryFromKey(key);
    if (parsed == null) {
      throw ArgumentError.value(key, 'key', 'Unknown CheckinOutcome key.');
    }
    return parsed;
  }
}
