// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurrence_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides PlanB's [RecurrenceEngine] implementation.

@ProviderFor(recurrenceEngine)
final recurrenceEngineProvider = RecurrenceEngineProvider._();

/// Provides PlanB's [RecurrenceEngine] implementation.

final class RecurrenceEngineProvider
    extends
        $FunctionalProvider<
          RecurrenceEngine,
          RecurrenceEngine,
          RecurrenceEngine
        >
    with $Provider<RecurrenceEngine> {
  /// Provides PlanB's [RecurrenceEngine] implementation.
  RecurrenceEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recurrenceEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recurrenceEngineHash();

  @$internal
  @override
  $ProviderElement<RecurrenceEngine> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RecurrenceEngine create(Ref ref) {
    return recurrenceEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecurrenceEngine value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecurrenceEngine>(value),
    );
  }
}

String _$recurrenceEngineHash() => r'50454bd6353f2b7f6ce2ed47fb86e2ebc4545150';
