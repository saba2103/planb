// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_series_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(taskSeriesRepository)
final taskSeriesRepositoryProvider = TaskSeriesRepositoryProvider._();

final class TaskSeriesRepositoryProvider
    extends
        $FunctionalProvider<
          TaskSeriesRepository,
          TaskSeriesRepository,
          TaskSeriesRepository
        >
    with $Provider<TaskSeriesRepository> {
  TaskSeriesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taskSeriesRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taskSeriesRepositoryHash();

  @$internal
  @override
  $ProviderElement<TaskSeriesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaskSeriesRepository create(Ref ref) {
    return taskSeriesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskSeriesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaskSeriesRepository>(value),
    );
  }
}

String _$taskSeriesRepositoryHash() =>
    r'eedcc3192f8c460cf8da4f03ed0c14dd836333fc';
