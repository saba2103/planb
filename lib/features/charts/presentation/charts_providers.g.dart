// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'charts_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Pure-Dart [ChartsService] provider.

@ProviderFor(chartsService)
final chartsServiceProvider = ChartsServiceProvider._();

/// Pure-Dart [ChartsService] provider.

final class ChartsServiceProvider
    extends $FunctionalProvider<ChartsService, ChartsService, ChartsService>
    with $Provider<ChartsService> {
  /// Pure-Dart [ChartsService] provider.
  ChartsServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsServiceHash();

  @$internal
  @override
  $ProviderElement<ChartsService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ChartsService create(Ref ref) {
    return chartsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChartsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChartsService>(value),
    );
  }
}

String _$chartsServiceHash() => r'72429e6022264fe5e0fbb3dc16bef7fd176a898d';

/// Manages active Charts range (`Day` / `Week` / `Month`), sub-view
/// (`Overview` / `By label` / `Patterns`), and anchor date navigation.

@ProviderFor(ChartsFilterController)
final chartsFilterControllerProvider = ChartsFilterControllerProvider._();

/// Manages active Charts range (`Day` / `Week` / `Month`), sub-view
/// (`Overview` / `By label` / `Patterns`), and anchor date navigation.
final class ChartsFilterControllerProvider
    extends $NotifierProvider<ChartsFilterController, ChartsFilterState> {
  /// Manages active Charts range (`Day` / `Week` / `Month`), sub-view
  /// (`Overview` / `By label` / `Patterns`), and anchor date navigation.
  ChartsFilterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsFilterControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsFilterControllerHash();

  @$internal
  @override
  ChartsFilterController create() => ChartsFilterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChartsFilterState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChartsFilterState>(value),
    );
  }
}

String _$chartsFilterControllerHash() =>
    r'0c2f6551a6a731376a4c7e4f27d0705a77686e36';

/// Manages active Charts range (`Day` / `Week` / `Month`), sub-view
/// (`Overview` / `By label` / `Patterns`), and anchor date navigation.

abstract class _$ChartsFilterController extends $Notifier<ChartsFilterState> {
  ChartsFilterState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ChartsFilterState, ChartsFilterState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ChartsFilterState, ChartsFilterState>,
              ChartsFilterState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Active inclusive [ChartsDateRange] derived from
/// [chartsFilterControllerProvider].

@ProviderFor(chartsDateRange)
final chartsDateRangeProvider = ChartsDateRangeProvider._();

/// Active inclusive [ChartsDateRange] derived from
/// [chartsFilterControllerProvider].

final class ChartsDateRangeProvider
    extends
        $FunctionalProvider<ChartsDateRange, ChartsDateRange, ChartsDateRange>
    with $Provider<ChartsDateRange> {
  /// Active inclusive [ChartsDateRange] derived from
  /// [chartsFilterControllerProvider].
  ChartsDateRangeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsDateRangeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsDateRangeHash();

  @$internal
  @override
  $ProviderElement<ChartsDateRange> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ChartsDateRange create(Ref ref) {
    return chartsDateRange(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChartsDateRange value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChartsDateRange>(value),
    );
  }
}

String _$chartsDateRangeHash() => r'fe7998a16b8befc94662ebc93d55e52b2e8e65d8';

/// Streams resolved [DayTask] occurrences for the active Charts range plus one
/// trailing day so midnight-crossing `countsTomorrow` tasks are preserved.

@ProviderFor(chartsRangeTasks)
final chartsRangeTasksProvider = ChartsRangeTasksProvider._();

/// Streams resolved [DayTask] occurrences for the active Charts range plus one
/// trailing day so midnight-crossing `countsTomorrow` tasks are preserved.

final class ChartsRangeTasksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DayTask>>,
          List<DayTask>,
          Stream<List<DayTask>>
        >
    with $FutureModifier<List<DayTask>>, $StreamProvider<List<DayTask>> {
  /// Streams resolved [DayTask] occurrences for the active Charts range plus one
  /// trailing day so midnight-crossing `countsTomorrow` tasks are preserved.
  ChartsRangeTasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsRangeTasksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsRangeTasksHash();

  @$internal
  @override
  $StreamProviderElement<List<DayTask>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DayTask>> create(Ref ref) {
    return chartsRangeTasks(ref);
  }
}

String _$chartsRangeTasksHash() => r'f4e17d26f2cb2cfb563c6a9881d456e113ba5250';

/// Streams active check-ins for the active Charts range so skipped tasks are
/// excluded from completed totals and check-in breakdowns stay reactive.

@ProviderFor(chartsRangeCheckins)
final chartsRangeCheckinsProvider = ChartsRangeCheckinsProvider._();

/// Streams active check-ins for the active Charts range so skipped tasks are
/// excluded from completed totals and check-in breakdowns stay reactive.

final class ChartsRangeCheckinsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TaskCheckinModel>>,
          List<TaskCheckinModel>,
          Stream<List<TaskCheckinModel>>
        >
    with
        $FutureModifier<List<TaskCheckinModel>>,
        $StreamProvider<List<TaskCheckinModel>> {
  /// Streams active check-ins for the active Charts range so skipped tasks are
  /// excluded from completed totals and check-in breakdowns stay reactive.
  ChartsRangeCheckinsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsRangeCheckinsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsRangeCheckinsHash();

  @$internal
  @override
  $StreamProviderElement<List<TaskCheckinModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TaskCheckinModel>> create(Ref ref) {
    return chartsRangeCheckins(ref);
  }
}

String _$chartsRangeCheckinsHash() =>
    r'5fb532ff436920fc15a3f49c891cd53a5e2c29ac';

/// Streams UTC `cleared_at` timestamps of cleared dump tasks for Charts
/// `"Dump tasks cleared"` metrics.

@ProviderFor(chartsClearedDumpTimestamps)
final chartsClearedDumpTimestampsProvider =
    ChartsClearedDumpTimestampsProvider._();

/// Streams UTC `cleared_at` timestamps of cleared dump tasks for Charts
/// `"Dump tasks cleared"` metrics.

final class ChartsClearedDumpTimestampsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DateTime>>,
          List<DateTime>,
          Stream<List<DateTime>>
        >
    with $FutureModifier<List<DateTime>>, $StreamProvider<List<DateTime>> {
  /// Streams UTC `cleared_at` timestamps of cleared dump tasks for Charts
  /// `"Dump tasks cleared"` metrics.
  ChartsClearedDumpTimestampsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsClearedDumpTimestampsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsClearedDumpTimestampsHash();

  @$internal
  @override
  $StreamProviderElement<List<DateTime>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DateTime>> create(Ref ref) {
    return chartsClearedDumpTimestamps(ref);
  }
}

String _$chartsClearedDumpTimestampsHash() =>
    r'88e25963123a4b9e66ab5785a166cc2f975a6502';

/// Computed [ChartsViewSnapshot] for the active Charts range, re-evaluated
/// reactively whenever local tasks, check-ins, cleared dump tasks, clock
/// minute, or filter range changes.

@ProviderFor(chartsViewSnapshot)
final chartsViewSnapshotProvider = ChartsViewSnapshotProvider._();

/// Computed [ChartsViewSnapshot] for the active Charts range, re-evaluated
/// reactively whenever local tasks, check-ins, cleared dump tasks, clock
/// minute, or filter range changes.

final class ChartsViewSnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<ChartsViewSnapshot>,
          AsyncValue<ChartsViewSnapshot>,
          AsyncValue<ChartsViewSnapshot>
        >
    with $Provider<AsyncValue<ChartsViewSnapshot>> {
  /// Computed [ChartsViewSnapshot] for the active Charts range, re-evaluated
  /// reactively whenever local tasks, check-ins, cleared dump tasks, clock
  /// minute, or filter range changes.
  ChartsViewSnapshotProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsViewSnapshotProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsViewSnapshotHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<ChartsViewSnapshot>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<ChartsViewSnapshot> create(Ref ref) {
    return chartsViewSnapshot(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<ChartsViewSnapshot> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<ChartsViewSnapshot>>(
        value,
      ),
    );
  }
}

String _$chartsViewSnapshotHash() =>
    r'88a44e3618bc78998c7f7b0d8d6f5d47f18218fc';

/// Number of active (not cleared) dump tasks, for the weekly review's
/// "N dump tasks waiting" chip.

@ProviderFor(chartsWaitingDumpCount)
final chartsWaitingDumpCountProvider = ChartsWaitingDumpCountProvider._();

/// Number of active (not cleared) dump tasks, for the weekly review's
/// "N dump tasks waiting" chip.

final class ChartsWaitingDumpCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// Number of active (not cleared) dump tasks, for the weekly review's
  /// "N dump tasks waiting" chip.
  ChartsWaitingDumpCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsWaitingDumpCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsWaitingDumpCountHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return chartsWaitingDumpCount(ref);
  }
}

String _$chartsWaitingDumpCountHash() =>
    r'be24603987b7bafe51caffa14ea158212a32d9f7';

/// Local-first writes triggered from Charts.

@ProviderFor(ChartsActionsController)
final chartsActionsControllerProvider = ChartsActionsControllerProvider._();

/// Local-first writes triggered from Charts.
final class ChartsActionsControllerProvider
    extends $NotifierProvider<ChartsActionsController, void> {
  /// Local-first writes triggered from Charts.
  ChartsActionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chartsActionsControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chartsActionsControllerHash();

  @$internal
  @override
  ChartsActionsController create() => ChartsActionsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$chartsActionsControllerHash() =>
    r'f7f47ab201923d69e57f28acbd34eea004c1c7d3';

/// Local-first writes triggered from Charts.

abstract class _$ChartsActionsController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
