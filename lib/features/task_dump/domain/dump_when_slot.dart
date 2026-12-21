import 'package:json_annotation/json_annotation.dart';

/// Optional time-of-day intention stored on `public.dump_tasks.when_slot`.
///
/// Pure Dart domain enum (no Flutter imports).
@JsonEnum(valueField: 'key')
enum DumpWhenSlot {
  morning('morning', 'Morning'),
  afternoon('afternoon', 'Afternoon'),
  evening('evening', 'Evening'),
  later('later', 'Later');

  DumpWhenSlot(this.key, this.label);

  /// Stable database / serialization key.
  final String key;

  /// Human-readable chip label.
  final String label;

  static DumpWhenSlot? tryFromKey(String? key) {
    if (key == null) return null;
    for (final value in DumpWhenSlot.values) {
      if (value.key == key) return value;
    }
    return null;
  }
}
