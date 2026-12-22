// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
/// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
/// evening-before `countsTomorrow` blocks stay live from local SQLite.

@ProviderFor(calendarDayTasks)
final calendarDayTasksProvider = CalendarDayTasksFamily._();

/// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
/// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
/// evening-before `countsTomorrow` blocks stay live from local SQLite.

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
  /// evening-before `countsTomorrow` blocks stay live from local SQLite.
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

String _$calendarDayTasksHash() => r'489f880567e28028fa0c47d43c57d42850af5103';

/// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
/// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
/// evening-before `countsTomorrow` blocks stay live from local SQLite.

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
  /// evening-before `countsTomorrow` blocks stay live from local SQLite.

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
    r'aacdcb974802f6efe00bf2a7023281bad994fdf9';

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

/// Watches resolved [DayTask] occurrences for the 7-day week starting at
/// [firstDayIso] (plus one more day for the last day's `countsTomorrow`).

@ProviderFor(calendarWeekTasks)
final calendarWeekTasksProvider = CalendarWeekTasksFamily._();

/// Watches resolved [DayTask] occurrences for the 7-day week starting at
/// [firstDayIso] (plus one more day for the last day's `countsTomorrow`).

final class CalendarWeekTasksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DayTask>>,
          List<DayTask>,
          Stream<List<DayTask>>
        >
    with $FutureModifier<List<DayTask>>, $StreamProvider<List<DayTask>> {
  /// Watches resolved [DayTask] occurrences for the 7-day week starting at
  /// [firstDayIso] (plus one more day for the last day's `countsTomorrow`).
  CalendarWeekTasksProvider._({
    required CalendarWeekTasksFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'calendarWeekTasksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$calendarWeekTasksHash();

  @override
  String toString() {
    return r'calendarWeekTasksProvider'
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
    return calendarWeekTasks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CalendarWeekTasksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$calendarWeekTasksHash() => r'4d577690282535addeaf57bdab9fbd8361c788da';

/// Watches resolved [DayTask] occurrences for the 7-day week starting at
/// [firstDayIso] (plus one more day for the last day's `countsTomorrow`).

final class CalendarWeekTasksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<DayTask>>, String> {
  CalendarWeekTasksFamily._()
    : super(
        retry: null,
        name: r'calendarWeekTasksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Watches resolved [DayTask] occurrences for the 7-day week starting at
  /// [firstDayIso] (plus one more day for the last day's `countsTomorrow`).

  CalendarWeekTasksProvider call(String firstDayIso) =>
      CalendarWeekTasksProvider._(argument: firstDayIso, from: this);

  @override
  String toString() => r'calendarWeekTasksProvider';
}

/// Reactive 7-day [CalendarWeekSnapshot] keyed by the week's first-day ISO
/// date (`YYYY-MM-DD`), starting on the user's "Week starts on" day.

@ProviderFor(calendarWeekSnapshot)
final calendarWeekSnapshotProvider = CalendarWeekSnapshotFamily._();

/// Reactive 7-day [CalendarWeekSnapshot] keyed by the week's first-day ISO
/// date (`YYYY-MM-DD`), starting on the user's "Week starts on" day.

final class CalendarWeekSnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<CalendarWeekSnapshot>,
          AsyncValue<CalendarWeekSnapshot>,
          AsyncValue<CalendarWeekSnapshot>
        >
    with $Provider<AsyncValue<CalendarWeekSnapshot>> {
  /// Reactive 7-day [CalendarWeekSnapshot] keyed by the week's first-day ISO
  /// date (`YYYY-MM-DD`), starting on the user's "Week starts on" day.
  CalendarWeekSnapshotProvider._({
    required CalendarWeekSnapshotFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'calendarWeekSnapshotProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$calendarWeekSnapshotHash();

  @override
  String toString() {
    return r'calendarWeekSnapshotProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<CalendarWeekSnapshot>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<CalendarWeekSnapshot> create(Ref ref) {
    final argument = this.argument as String;
    return calendarWeekSnapshot(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<CalendarWeekSnapshot> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<CalendarWeekSnapshot>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CalendarWeekSnapshotProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$calendarWeekSnapshotHash() =>
    r'08119564056f34c8400da453850ac935508b7903';

/// Reactive 7-day [CalendarWeekSnapshot] keyed by the week's first-day ISO
/// date (`YYYY-MM-DD`), starting on the user's "Week starts on" day.

final class CalendarWeekSnapshotFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<CalendarWeekSnapshot>, String> {
  CalendarWeekSnapshotFamily._()
    : super(
        retry: null,
        name: r'calendarWeekSnapshotProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Reactive 7-day [CalendarWeekSnapshot] keyed by the week's first-day ISO
  /// date (`YYYY-MM-DD`), starting on the user's "Week starts on" day.

  CalendarWeekSnapshotProvider call(String firstDayIso) =>
      CalendarWeekSnapshotProvider._(argument: firstDayIso, from: this);

  @override
  String toString() => r'calendarWeekSnapshotProvider';
}
