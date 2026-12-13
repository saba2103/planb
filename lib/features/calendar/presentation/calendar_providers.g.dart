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

/// Watches resolved [DayTask] occurrences for the 7-day Mon–Sun week starting
/// at [mondayIso] (plus the following Monday for Sunday's `countsTomorrow`).

@ProviderFor(calendarWeekTasks)
final calendarWeekTasksProvider = CalendarWeekTasksFamily._();

/// Watches resolved [DayTask] occurrences for the 7-day Mon–Sun week starting
/// at [mondayIso] (plus the following Monday for Sunday's `countsTomorrow`).

final class CalendarWeekTasksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DayTask>>,
          List<DayTask>,
          Stream<List<DayTask>>
        >
    with $FutureModifier<List<DayTask>>, $StreamProvider<List<DayTask>> {
  /// Watches resolved [DayTask] occurrences for the 7-day Mon–Sun week starting
  /// at [mondayIso] (plus the following Monday for Sunday's `countsTomorrow`).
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

String _$calendarWeekTasksHash() => r'9fe90be13a8fdf6ea2623b45c6095f6011689757';

/// Watches resolved [DayTask] occurrences for the 7-day Mon–Sun week starting
/// at [mondayIso] (plus the following Monday for Sunday's `countsTomorrow`).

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

  /// Watches resolved [DayTask] occurrences for the 7-day Mon–Sun week starting
  /// at [mondayIso] (plus the following Monday for Sunday's `countsTomorrow`).

  CalendarWeekTasksProvider call(String mondayIso) =>
      CalendarWeekTasksProvider._(argument: mondayIso, from: this);

  @override
  String toString() => r'calendarWeekTasksProvider';
}

/// Reactive 7-day [CalendarWeekSnapshot] keyed by the Monday ISO date
/// (`YYYY-MM-DD`).

@ProviderFor(calendarWeekSnapshot)
final calendarWeekSnapshotProvider = CalendarWeekSnapshotFamily._();

/// Reactive 7-day [CalendarWeekSnapshot] keyed by the Monday ISO date
/// (`YYYY-MM-DD`).

final class CalendarWeekSnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<CalendarWeekSnapshot>,
          AsyncValue<CalendarWeekSnapshot>,
          AsyncValue<CalendarWeekSnapshot>
        >
    with $Provider<AsyncValue<CalendarWeekSnapshot>> {
  /// Reactive 7-day [CalendarWeekSnapshot] keyed by the Monday ISO date
  /// (`YYYY-MM-DD`).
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
    r'12bfd371cd01dda7fa87f5af5606bc8906997ff0';

/// Reactive 7-day [CalendarWeekSnapshot] keyed by the Monday ISO date
/// (`YYYY-MM-DD`).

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

  /// Reactive 7-day [CalendarWeekSnapshot] keyed by the Monday ISO date
  /// (`YYYY-MM-DD`).

  CalendarWeekSnapshotProvider call(String mondayIso) =>
      CalendarWeekSnapshotProvider._(argument: mondayIso, from: this);

  @override
  String toString() => r'calendarWeekSnapshotProvider';
}
