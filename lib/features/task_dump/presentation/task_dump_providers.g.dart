// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_dump_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Streams active and cleared dump tasks together with the linked calendar
/// tasks and repeating series they became.

@ProviderFor(dumpListSnapshot)
final dumpListSnapshotProvider = DumpListSnapshotProvider._();

/// Streams active and cleared dump tasks together with the linked calendar
/// tasks and repeating series they became.

final class DumpListSnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<DumpListSnapshot>,
          DumpListSnapshot,
          Stream<DumpListSnapshot>
        >
    with $FutureModifier<DumpListSnapshot>, $StreamProvider<DumpListSnapshot> {
  /// Streams active and cleared dump tasks together with the linked calendar
  /// tasks and repeating series they became.
  DumpListSnapshotProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dumpListSnapshotProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dumpListSnapshotHash();

  @$internal
  @override
  $StreamProviderElement<DumpListSnapshot> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<DumpListSnapshot> create(Ref ref) {
    return dumpListSnapshot(ref);
  }
}

String _$dumpListSnapshotHash() => r'ae0552a5ba70e81501808bb27f9921828f8daad6';

/// Provides the speech-to-text adapter for Voice Dump (overridable in tests).

@ProviderFor(voiceDumpService)
final voiceDumpServiceProvider = VoiceDumpServiceProvider._();

/// Provides the speech-to-text adapter for Voice Dump (overridable in tests).

final class VoiceDumpServiceProvider
    extends
        $FunctionalProvider<
          VoiceDumpService,
          VoiceDumpService,
          VoiceDumpService
        >
    with $Provider<VoiceDumpService> {
  /// Provides the speech-to-text adapter for Voice Dump (overridable in tests).
  VoiceDumpServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceDumpServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceDumpServiceHash();

  @$internal
  @override
  $ProviderElement<VoiceDumpService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  VoiceDumpService create(Ref ref) {
    return voiceDumpService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceDumpService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceDumpService>(value),
    );
  }
}

String _$voiceDumpServiceHash() => r'fb08f770dcc914b5b14b560bb48559395156b1dc';

/// Whether Voice Dump is supported on the current platform/browser.
///
/// When `false` (e.g. Firefox or Brave), the mic button is hidden cleanly.

@ProviderFor(voiceAvailable)
final voiceAvailableProvider = VoiceAvailableProvider._();

/// Whether Voice Dump is supported on the current platform/browser.
///
/// When `false` (e.g. Firefox or Brave), the mic button is hidden cleanly.

final class VoiceAvailableProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Voice Dump is supported on the current platform/browser.
  ///
  /// When `false` (e.g. Firefox or Brave), the mic button is hidden cleanly.
  VoiceAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceAvailableProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return voiceAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$voiceAvailableHash() => r'56acb503b1e55c63c85fc6be47c3e6b00f2c204c';

/// Provides the native OS app settings opener (overridable in tests).

@ProviderFor(systemSettingsOpener)
final systemSettingsOpenerProvider = SystemSettingsOpenerProvider._();

/// Provides the native OS app settings opener (overridable in tests).

final class SystemSettingsOpenerProvider
    extends
        $FunctionalProvider<
          SystemSettingsOpener,
          SystemSettingsOpener,
          SystemSettingsOpener
        >
    with $Provider<SystemSettingsOpener> {
  /// Provides the native OS app settings opener (overridable in tests).
  SystemSettingsOpenerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemSettingsOpenerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemSettingsOpenerHash();

  @$internal
  @override
  $ProviderElement<SystemSettingsOpener> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SystemSettingsOpener create(Ref ref) {
    return systemSettingsOpener(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemSettingsOpener value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemSettingsOpener>(value),
    );
  }
}

String _$systemSettingsOpenerHash() =>
    r'd36fbaffd29b6d4bd7befebd39e7da557ae33d28';

/// Handles offline-first local SQLite mutations and privacy-safe analytics for
/// Task Dump.

@ProviderFor(TaskDumpActionsController)
final taskDumpActionsControllerProvider = TaskDumpActionsControllerProvider._();

/// Handles offline-first local SQLite mutations and privacy-safe analytics for
/// Task Dump.
final class TaskDumpActionsControllerProvider
    extends $NotifierProvider<TaskDumpActionsController, void> {
  /// Handles offline-first local SQLite mutations and privacy-safe analytics for
  /// Task Dump.
  TaskDumpActionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taskDumpActionsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taskDumpActionsControllerHash();

  @$internal
  @override
  TaskDumpActionsController create() => TaskDumpActionsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$taskDumpActionsControllerHash() =>
    r'7fffe2ecffeeb06680e46d915fb8514ef4351cd3';

/// Handles offline-first local SQLite mutations and privacy-safe analytics for
/// Task Dump.

abstract class _$TaskDumpActionsController extends $Notifier<void> {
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

/// State machine for the Voice Dump bottom sheet (`permission -> listening ->
/// review -> saved / error`).

@ProviderFor(VoiceDumpController)
final voiceDumpControllerProvider = VoiceDumpControllerProvider._();

/// State machine for the Voice Dump bottom sheet (`permission -> listening ->
/// review -> saved / error`).
final class VoiceDumpControllerProvider
    extends $NotifierProvider<VoiceDumpController, VoiceDumpState> {
  /// State machine for the Voice Dump bottom sheet (`permission -> listening ->
  /// review -> saved / error`).
  VoiceDumpControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceDumpControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceDumpControllerHash();

  @$internal
  @override
  VoiceDumpController create() => VoiceDumpController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceDumpState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceDumpState>(value),
    );
  }
}

String _$voiceDumpControllerHash() =>
    r'eadf2984392d7dedc3374c8e1e297ba2324d60e4';

/// State machine for the Voice Dump bottom sheet (`permission -> listening ->
/// review -> saved / error`).

abstract class _$VoiceDumpController extends $Notifier<VoiceDumpState> {
  VoiceDumpState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VoiceDumpState, VoiceDumpState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VoiceDumpState, VoiceDumpState>,
              VoiceDumpState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
