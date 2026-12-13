// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'todo_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Reactive stream of all active (non-deleted) todos from local PowerSync
/// SQLite.

@ProviderFor(todoStream)
final todoStreamProvider = TodoStreamProvider._();

/// Reactive stream of all active (non-deleted) todos from local PowerSync
/// SQLite.

final class TodoStreamProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TodoModel>>,
          List<TodoModel>,
          Stream<List<TodoModel>>
        >
    with $FutureModifier<List<TodoModel>>, $StreamProvider<List<TodoModel>> {
  /// Reactive stream of all active (non-deleted) todos from local PowerSync
  /// SQLite.
  TodoStreamProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todoStreamProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todoStreamHash();

  @$internal
  @override
  $StreamProviderElement<List<TodoModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TodoModel>> create(Ref ref) {
    return todoStream(ref);
  }
}

String _$todoStreamHash() => r'1a8876d84866ffc05862cd6a21964d8db8a83b4b';

/// Complete reactive [TodoListSnapshot] derived from local todos and the
/// current calendar day from [homeClockProvider] (so overdue counts and
/// indicators automatically roll over at midnight).

@ProviderFor(todoListSnapshot)
final todoListSnapshotProvider = TodoListSnapshotProvider._();

/// Complete reactive [TodoListSnapshot] derived from local todos and the
/// current calendar day from [homeClockProvider] (so overdue counts and
/// indicators automatically roll over at midnight).

final class TodoListSnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<TodoListSnapshot>,
          AsyncValue<TodoListSnapshot>,
          AsyncValue<TodoListSnapshot>
        >
    with $Provider<AsyncValue<TodoListSnapshot>> {
  /// Complete reactive [TodoListSnapshot] derived from local todos and the
  /// current calendar day from [homeClockProvider] (so overdue counts and
  /// indicators automatically roll over at midnight).
  TodoListSnapshotProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todoListSnapshotProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todoListSnapshotHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<TodoListSnapshot>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<TodoListSnapshot> create(Ref ref) {
    return todoListSnapshot(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<TodoListSnapshot> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<TodoListSnapshot>>(value),
    );
  }
}

String _$todoListSnapshotHash() => r'02007cf60528a71909eb5437a0874107f8807de7';

/// Coordinates local-first Todo mutations, privacy-safe analytics, and mobile
/// haptic feedback.

@ProviderFor(TodoActionsController)
final todoActionsControllerProvider = TodoActionsControllerProvider._();

/// Coordinates local-first Todo mutations, privacy-safe analytics, and mobile
/// haptic feedback.
final class TodoActionsControllerProvider
    extends $NotifierProvider<TodoActionsController, void> {
  /// Coordinates local-first Todo mutations, privacy-safe analytics, and mobile
  /// haptic feedback.
  TodoActionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todoActionsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todoActionsControllerHash();

  @$internal
  @override
  TodoActionsController create() => TodoActionsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$todoActionsControllerHash() =>
    r'323a8e45be08c4f2ce12e9eeb8d1c2770f838065';

/// Coordinates local-first Todo mutations, privacy-safe analytics, and mobile
/// haptic feedback.

abstract class _$TodoActionsController extends $Notifier<void> {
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
