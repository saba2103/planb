import 'package:json_annotation/json_annotation.dart';

/// User-selected appearance preference stored on `profiles.theme`.
///
/// Pure Dart domain enum (no Flutter imports).
@JsonEnum(valueField: 'key')
enum ThemePreference {
  light('light', 'Light'),
  dark('dark', 'Dark'),
  system('system', 'System');

  ThemePreference(this.key, this.label);

  /// Stable database / serialization key.
  final String key;

  /// Human-readable label.
  final String label;

  static ThemePreference fromKey(String? key) {
    return ThemePreference.values.firstWhere(
      (value) => value.key == key,
      orElse: () => ThemePreference.system,
    );
  }
}
