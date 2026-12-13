// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dump_task_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(dumpTaskRepository)
final dumpTaskRepositoryProvider = DumpTaskRepositoryProvider._();

final class DumpTaskRepositoryProvider
    extends
        $FunctionalProvider<
          DumpTaskRepository,
          DumpTaskRepository,
          DumpTaskRepository
        >
    with $Provider<DumpTaskRepository> {
  DumpTaskRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dumpTaskRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dumpTaskRepositoryHash();

  @$internal
  @override
  $ProviderElement<DumpTaskRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DumpTaskRepository create(Ref ref) {
    return dumpTaskRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DumpTaskRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DumpTaskRepository>(value),
    );
  }
}

String _$dumpTaskRepositoryHash() =>
    r'4fa570519fe315553e950c6bbde306f772e69cdf';
