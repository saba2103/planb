import 'package:json_annotation/json_annotation.dart';

/// Optional time-of-day intention stored on `public.todos.when_slot`.
///
/// Pure Dart domain enum (no Flutter imports).
@JsonEnum(valueField: 'key')
enum TodoWhenSlot {
  morning('morning', 'Morning'),
  afternoon('afternoon', 'Afternoon'),
  evening('evening', 'Evening'),
  any('any', 'Any time');

  TodoWhenSlot(this.key, this.label);

  /// Stable database / serialization key.
  final String key;

  /// Human-readable chip label.
  final String label;

  /// Sort rank within a date group: morning, afternoon, evening, any, then
  /// todos without a when ([noneSortRank]).
  int get sortRank => index;

  /// Rank for todos with no when slot (sorted last).
  static const int noneSortRank = 4;

  static int rankOf(TodoWhenSlot? slot) => slot?.sortRank ?? noneSortRank;

  static TodoWhenSlot? tryFromKey(String? key) {
    if (key == null) return null;
    for (final value in TodoWhenSlot.values) {
      if (value.key == key) return value;
    }
    return null;
  }
}
