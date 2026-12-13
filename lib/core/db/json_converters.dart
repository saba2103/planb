import 'package:json_annotation/json_annotation.dart';

/// Serializes a wall-clock calendar date (`YYYY-MM-DD`) to/from a UTC
/// date-only [DateTime] (`DateTime.utc(year, month, day)`).
///
/// PlanB stores dates as wall-clock values without timezone offsets. Using a
/// UTC midnight [DateTime] avoids local DST shifts during calendar arithmetic
/// while [toJson] always emits the Postgres `date` string (`YYYY-MM-DD`).
class DateOnlyConverter implements JsonConverter<DateTime, String> {
  const DateOnlyConverter();

  static DateTime parseDateOnly(String raw) {
    final datePart = raw.length >= 10 ? raw.substring(0, 10) : raw;
    final parts = datePart.split('-');
    if (parts.length != 3) {
      throw FormatException('Expected YYYY-MM-DD date string, got "$raw".');
    }
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    return DateTime.utc(year, month, day);
  }

  static String formatDateOnly(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  DateTime fromJson(String json) => parseDateOnly(json);

  @override
  String toJson(DateTime object) => formatDateOnly(object);
}

/// Nullable variant of [DateOnlyConverter].
class NullableDateOnlyConverter implements JsonConverter<DateTime?, String?> {
  const NullableDateOnlyConverter();

  @override
  DateTime? fromJson(String? json) =>
      json == null ? null : DateOnlyConverter.parseDateOnly(json);

  @override
  String? toJson(DateTime? object) =>
      object == null ? null : DateOnlyConverter.formatDateOnly(object);
}

/// Reads booleans encoded either as JSON `bool` (Postgres/Supabase) or SQLite
/// integers `0` / `1` (PowerSync local SQLite), and writes JSON `bool`.
class SqlBoolConverter implements JsonConverter<bool, Object?> {
  const SqlBoolConverter();

  @override
  bool fromJson(Object? json) {
    if (json is bool) return json;
    if (json is int) return json != 0;
    if (json is String) {
      final lower = json.toLowerCase();
      if (lower == 'true' || lower == '1' || lower == 't') return true;
      if (lower == 'false' || lower == '0' || lower == 'f') return false;
    }
    throw FormatException('Expected bool or 0/1 integer, got "$json".');
  }

  @override
  Object toJson(bool object) => object;
}

/// Serializes Postgres `timestamptz` / ISO-8601 timestamps as UTC [DateTime].
class UtcDateTimeConverter implements JsonConverter<DateTime, String> {
  const UtcDateTimeConverter();

  @override
  DateTime fromJson(String json) => DateTime.parse(json).toUtc();

  @override
  String toJson(DateTime object) => object.toUtc().toIso8601String();
}

/// Nullable variant of [UtcDateTimeConverter].
class NullableUtcDateTimeConverter
    implements JsonConverter<DateTime?, String?> {
  const NullableUtcDateTimeConverter();

  @override
  DateTime? fromJson(String? json) =>
      json == null ? null : DateTime.parse(json).toUtc();

  @override
  String? toJson(DateTime? object) => object?.toUtc().toIso8601String();
}
