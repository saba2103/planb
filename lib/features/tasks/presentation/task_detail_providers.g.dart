// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_detail_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Resolves the calendar date for a `/task/:id` route when the `date` query
/// parameter wasn't supplied (e.g. a deep link).

@ProviderFor(taskDetailResolvedDate)
final taskDetailResolvedDateProvider = TaskDetailResolvedDateFamily._();

/// Resolves the calendar date for a `/task/:id` route when the `date` query
/// parameter wasn't supplied (e.g. a deep link).

final class TaskDetailResolvedDateProvider
    extends
        $FunctionalProvider<
          AsyncValue<DateTime?>,
          DateTime?,
          FutureOr<DateTime?>
        >
    with $FutureModifier<DateTime?>, $FutureProvider<DateTime?> {
  /// Resolves the calendar date for a `/task/:id` route when the `date` query
  /// parameter wasn't supplied (e.g. a deep link).
  TaskDetailResolvedDateProvider._({
    required TaskDetailResolvedDateFamily super.from,
    required (String, String?) super.argument,
  }) : super(
         retry: null,
         name: r'taskDetailResolvedDateProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$taskDetailResolvedDateHash();

  @override
  String toString() {
    return r'taskDetailResolvedDateProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<DateTime?> create(Ref ref) {
    final argument = this.argument as (String, String?);
    return taskDetailResolvedDate(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is TaskDetailResolvedDateProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$taskDetailResolvedDateHash() =>
    r'76003c59d26163e0074580f6c86533d14daf2385';

/// Resolves the calendar date for a `/task/:id` route when the `date` query
/// parameter wasn't supplied (e.g. a deep link).

final class TaskDetailResolvedDateFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<DateTime?>, (String, String?)> {
  TaskDetailResolvedDateFamily._()
    : super(
        retry: null,
        name: r'taskDetailResolvedDateProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Resolves the calendar date for a `/task/:id` route when the `date` query
  /// parameter wasn't supplied (e.g. a deep link).

  TaskDetailResolvedDateProvider call(
    String taskId,
    String? occurrenceDateParam,
  ) => TaskDetailResolvedDateProvider._(
    argument: (taskId, occurrenceDateParam),
    from: this,
  );

  @override
  String toString() => r'taskDetailResolvedDateProvider';
}

/// Watches a repeating series by [seriesId] for Task Detail's live repeat
/// summary pill and delete scope sheet.

@ProviderFor(taskDetailSeries)
final taskDetailSeriesProvider = TaskDetailSeriesFamily._();

/// Watches a repeating series by [seriesId] for Task Detail's live repeat
/// summary pill and delete scope sheet.

final class TaskDetailSeriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<TaskSeriesModel?>,
          TaskSeriesModel?,
          Stream<TaskSeriesModel?>
        >
    with $FutureModifier<TaskSeriesModel?>, $StreamProvider<TaskSeriesModel?> {
  /// Watches a repeating series by [seriesId] for Task Detail's live repeat
  /// summary pill and delete scope sheet.
  TaskDetailSeriesProvider._({
    required TaskDetailSeriesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'taskDetailSeriesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$taskDetailSeriesHash();

  @override
  String toString() {
    return r'taskDetailSeriesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<TaskSeriesModel?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<TaskSeriesModel?> create(Ref ref) {
    final argument = this.argument as String;
    return taskDetailSeries(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TaskDetailSeriesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$taskDetailSeriesHash() => r'06dce8322ca45ebad8f1a3a74d33218263c31695';

/// Watches a repeating series by [seriesId] for Task Detail's live repeat
/// summary pill and delete scope sheet.

final class TaskDetailSeriesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<TaskSeriesModel?>, String> {
  TaskDetailSeriesFamily._()
    : super(
        retry: null,
        name: r'taskDetailSeriesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Watches a repeating series by [seriesId] for Task Detail's live repeat
  /// summary pill and delete scope sheet.

  TaskDetailSeriesProvider call(String seriesId) =>
      TaskDetailSeriesProvider._(argument: seriesId, from: this);

  @override
  String toString() => r'taskDetailSeriesProvider';
}

/// Watches the live check-in for a Task Detail occurrence (one-off task or
/// repeating occurrence).

@ProviderFor(taskDetailCheckin)
final taskDetailCheckinProvider = TaskDetailCheckinFamily._();

/// Watches the live check-in for a Task Detail occurrence (one-off task or
/// repeating occurrence).

final class TaskDetailCheckinProvider
    extends
        $FunctionalProvider<
          AsyncValue<TaskCheckinModel?>,
          TaskCheckinModel?,
          Stream<TaskCheckinModel?>
        >
    with
        $FutureModifier<TaskCheckinModel?>,
        $StreamProvider<TaskCheckinModel?> {
  /// Watches the live check-in for a Task Detail occurrence (one-off task or
  /// repeating occurrence).
  TaskDetailCheckinProvider._({
    required TaskDetailCheckinFamily super.from,
    required DayTask super.argument,
  }) : super(
         retry: null,
         name: r'taskDetailCheckinProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$taskDetailCheckinHash();

  @override
  String toString() {
    return r'taskDetailCheckinProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<TaskCheckinModel?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<TaskCheckinModel?> create(Ref ref) {
    final argument = this.argument as DayTask;
    return taskDetailCheckin(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TaskDetailCheckinProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$taskDetailCheckinHash() => r'22ddfc29e77024a8b2c15ab02fe40f29457c63f4';

/// Watches the live check-in for a Task Detail occurrence (one-off task or
/// repeating occurrence).

final class TaskDetailCheckinFamily extends $Family
    with $FunctionalFamilyOverride<Stream<TaskCheckinModel?>, DayTask> {
  TaskDetailCheckinFamily._()
    : super(
        retry: null,
        name: r'taskDetailCheckinProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Watches the live check-in for a Task Detail occurrence (one-off task or
  /// repeating occurrence).

  TaskDetailCheckinProvider call(DayTask task) =>
      TaskDetailCheckinProvider._(argument: task, from: this);

  @override
  String toString() => r'taskDetailCheckinProvider';
}

@ProviderFor(taskDetailActions)
final taskDetailActionsProvider = TaskDetailActionsProvider._();

final class TaskDetailActionsProvider
    extends
        $FunctionalProvider<
          TaskDetailActions,
          TaskDetailActions,
          TaskDetailActions
        >
    with $Provider<TaskDetailActions> {
  TaskDetailActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taskDetailActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taskDetailActionsHash();

  @$internal
  @override
  $ProviderElement<TaskDetailActions> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaskDetailActions create(Ref ref) {
    return taskDetailActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskDetailActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaskDetailActions>(value),
    );
  }
}

String _$taskDetailActionsHash() => r'7df6fad051eb4d9a8df8bed9d344ce0bae7efb7c';
