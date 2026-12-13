// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'label_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(labelRepository)
final labelRepositoryProvider = LabelRepositoryProvider._();

final class LabelRepositoryProvider
    extends
        $FunctionalProvider<LabelRepository, LabelRepository, LabelRepository>
    with $Provider<LabelRepository> {
  LabelRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'labelRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$labelRepositoryHash();

  @$internal
  @override
  $ProviderElement<LabelRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LabelRepository create(Ref ref) {
    return labelRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LabelRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LabelRepository>(value),
    );
  }
}

String _$labelRepositoryHash() => r'f7edd9a59cc6198042fc3080b83df2e5dbb2ab39';

@ProviderFor(labelsStream)
final labelsStreamProvider = LabelsStreamProvider._();

final class LabelsStreamProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LabelModel>>,
          List<LabelModel>,
          Stream<List<LabelModel>>
        >
    with $FutureModifier<List<LabelModel>>, $StreamProvider<List<LabelModel>> {
  LabelsStreamProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'labelsStreamProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$labelsStreamHash();

  @$internal
  @override
  $StreamProviderElement<List<LabelModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<LabelModel>> create(Ref ref) {
    return labelsStream(ref);
  }
}

String _$labelsStreamHash() => r'd39b552aa5d7c3c27b6bf933828679263d387695';
