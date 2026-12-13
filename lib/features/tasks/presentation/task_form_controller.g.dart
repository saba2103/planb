// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_form_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Manages Create / Edit Task form state, live conflict & budget previews,
/// inline label creation, atomic persistence, and privacy-safe analytics.

@ProviderFor(TaskFormController)
final taskFormControllerProvider = TaskFormControllerFamily._();

/// Manages Create / Edit Task form state, live conflict & budget previews,
/// inline label creation, atomic persistence, and privacy-safe analytics.
final class TaskFormControllerProvider
    extends $NotifierProvider<TaskFormController, TaskFormState> {
  /// Manages Create / Edit Task form state, live conflict & budget previews,
  /// inline label creation, atomic persistence, and privacy-safe analytics.
  TaskFormControllerProvider._({
    required TaskFormControllerFamily super.from,
    required TaskFormLaunchArgs super.argument,
  }) : super(
         retry: null,
         name: r'taskFormControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$taskFormControllerHash();

  @override
  String toString() {
    return r'taskFormControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TaskFormController create() => TaskFormController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskFormState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaskFormState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TaskFormControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$taskFormControllerHash() =>
    r'cc875f2933d5185727536707ce8928d4a9f0decd';

/// Manages Create / Edit Task form state, live conflict & budget previews,
/// inline label creation, atomic persistence, and privacy-safe analytics.

final class TaskFormControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          TaskFormController,
          TaskFormState,
          TaskFormState,
          TaskFormState,
          TaskFormLaunchArgs
        > {
  TaskFormControllerFamily._()
    : super(
        retry: null,
        name: r'taskFormControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Manages Create / Edit Task form state, live conflict & budget previews,
  /// inline label creation, atomic persistence, and privacy-safe analytics.

  TaskFormControllerProvider call(TaskFormLaunchArgs args) =>
      TaskFormControllerProvider._(argument: args, from: this);

  @override
  String toString() => r'taskFormControllerProvider';
}

/// Manages Create / Edit Task form state, live conflict & budget previews,
/// inline label creation, atomic persistence, and privacy-safe analytics.

abstract class _$TaskFormController extends $Notifier<TaskFormState> {
  late final _$args = ref.$arg as TaskFormLaunchArgs;
  TaskFormLaunchArgs get args => _$args;

  TaskFormState build(TaskFormLaunchArgs args);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TaskFormState, TaskFormState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TaskFormState, TaskFormState>,
              TaskFormState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
