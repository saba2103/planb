import 'package:json_annotation/json_annotation.dart';

/// Display format for the Home countdown stored on
/// `public.profiles.countdown_format`.
///
/// Pure Dart domain enum (no Flutter imports).
@JsonEnum(valueField: 'key')
enum CountdownFormat {
  decimal('decimal', 'Decimal'),
  hm('hm', 'Hours & min'),
  off('off', 'Off');

  CountdownFormat(this.key, this.label);

  /// Stable database / serialization key.
  final String key;

  /// Human-readable label.
  final String label;

  static CountdownFormat fromKey(String? key) {
    return CountdownFormat.values.firstWhere(
      (value) => value.key == key,
      orElse: () => CountdownFormat.decimal,
    );
  }
}
