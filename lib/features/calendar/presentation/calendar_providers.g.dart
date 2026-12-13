// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
/// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
/// evening-before `countsTomorrow` blocks stay live from local PowerSync SQLite.

@ProviderFor(calendarDayTasks)
final calendarDayTasksProvider = CalendarDayTasksFamily._();

/// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
/// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
/// evening-before `countsTomorrow` blocks stay live from local PowerSync SQLite.

final class CalendarDayTasksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DayTask>>,
          List<DayTask>,
          Stream<List<DayTask>>
        >
    with $FutureModifier<List<DayTask>>, $StreamProvider<List<DayTask>> {
  /// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
  /// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
  /// evening-before `countsTomorrow` blocks stay live from local PowerSync SQLite.
  CalendarDayTasksProvider._({
    required CalendarDayTasksFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'calendarDayTasksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$calendarDayTasksHash();

  @override
  String toString() {
    return r'calendarDayTasksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<DayTask>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DayTask>> create(Ref ref) {
    final argument = this.argument as String;
    return calendarDayTasks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CalendarDayTasksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$calendarDayTasksHash() => r'aa010c28ad447459f4e30d5af1b116f53e1d6b20';

/// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
/// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
/// evening-before `countsTomorrow` blocks stay live from local PowerSync SQLite.

final class CalendarDayTasksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<DayTask>>, String> {
  CalendarDayTasksFamily._()
    : super(
        retry: null,
        name: r'calendarDayTasksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
  /// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
  /// evening-before `countsTomorrow` blocks stay live from local PowerSync SQLite.

  CalendarDayTasksProvider call(String isoDate) =>
      CalendarDayTasksProvider._(argument: isoDate, from: this);

  @override
  String toString() => r'calendarDayTasksProvider';
}

/// Complete reactive [CalendarDaySnapshot] for [isoDate] (`YYYY-MM-DD`).

@ProviderFor(calendarDaySnapshot)
final calendarDaySnapshotProvider = CalendarDaySnapshotFamily._();

/// Complete reactive [CalendarDaySnapshot] for [isoDate] (`YYYY-MM-DD`).

final class CalendarDaySnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<CalendarDaySnapshot>,
          AsyncValue<CalendarDaySnapshot>,
          AsyncValue<CalendarDaySnapshot>
        >
    with $Provider<AsyncValue<CalendarDaySnapshot>> {
  /// Complete reactive [CalendarDaySnapshot] for [isoDate] (`YYYY-MM-DD`).
  CalendarDaySnapshotProvider._({
    required CalendarDaySnapshotFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'calendarDaySnapshotProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$calendarDaySnapshotHash();

  @override
  String toString() {
    return r'calendarDaySnapshotProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<CalendarDaySnapshot>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<CalendarDaySnapshot> create(Ref ref) {
    final argument = this.argument as String;
    return calendarDaySnapshot(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<CalendarDaySnapshot> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<CalendarDaySnapshot>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CalendarDaySnapshotProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$calendarDaySnapshotHash() =>
    r'ae8762d61a2941afc5e65a7b3f9d5888750e99a1';

/// Complete reactive [CalendarDaySnapshot] for [isoDate] (`YYYY-MM-DD`).

final class CalendarDaySnapshotFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<CalendarDaySnapshot>, String> {
  CalendarDaySnapshotFamily._()
    : super(
        retry: null,
        name: r'calendarDaySnapshotProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Complete reactive [CalendarDaySnapshot] for [isoDate] (`YYYY-MM-DD`).

  CalendarDaySnapshotProvider call(String isoDate) =>
      CalendarDaySnapshotProvider._(argument: isoDate, from: this);

  @override
  String toString() => r'calendarDaySnapshotProvider';
}
