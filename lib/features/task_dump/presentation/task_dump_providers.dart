import 'dart:async';

import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/data/speech_to_text_voice_service.dart';
import 'package:planb/features/task_dump/data/system_settings_opener.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/task_dump/domain/voice_dump_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'task_dump_providers.g.dart';

/// Streams active and cleared dump tasks together with the linked calendar
/// tasks and repeating series they became.
@riverpod
Stream<DumpListSnapshot> dumpListSnapshot(Ref ref) {
  return ref.watch(dumpTaskRepositoryProvider).watchDumpListSnapshot();
}

/// Provides the speech-to-text adapter for Voice Dump (overridable in tests).
@Riverpod(keepAlive: true)
VoiceDumpService voiceDumpService(Ref ref) {
  return SpeechToTextVoiceService();
}

/// Whether Voice Dump is supported on the current platform/browser.
///
/// When `false` (e.g. Firefox or Brave), the mic button is hidden cleanly.
@riverpod
bool voiceAvailable(Ref ref) {
  return ref.watch(voiceDumpServiceProvider).isPlatformSupported;
}

/// Provides the native OS app settings opener (overridable in tests).
@Riverpod(keepAlive: true)
SystemSettingsOpener systemSettingsOpener(Ref ref) {
  return const MethodChannelSystemSettingsOpener();
}

/// Handles offline-first local SQLite mutations and privacy-safe analytics for
/// Task Dump.
@Riverpod(keepAlive: true)
class TaskDumpActionsController extends _$TaskDumpActionsController {
  @override
  void build() {}

  Future<DumpTaskModel?> addDumpTask({
    required String title,
    DumpTaskSource source = DumpTaskSource.typed,
    DumpWhenSlot? whenSlot,
    DateTime? dueDate,
    int? durationMin,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return null;

    final userId = _resolveUserId();
    if (userId == null) {
      throw StateError('Sign in to save dump tasks.');
    }

    final created = await ref
        .read(dumpTaskRepositoryProvider)
        .createDumpTaskAtTop(
          userId: userId,
          title: trimmed,
          source: source,
          whenSlot: whenSlot,
          dueDate: dueDate,
          durationMin: durationMin,
        );
    ref.read(planBAnalyticsProvider).trackDumpCreated(source: source);
    return created;
  }

  Future<void> editDumpTaskTitle(DumpTaskModel item, String nextTitle) async {
    final trimmed = nextTitle.trim();
    if (trimmed.isEmpty || trimmed == item.title) return;
    await ref
        .read(dumpTaskRepositoryProvider)
        .updateDumpTaskTitle(item.id, trimmed);
  }

  /// Sets, changes or clears (`null`) a dump task's optional duration.
  Future<void> setDumpTaskDuration(DumpTaskModel item, int? durationMin) async {
    if (durationMin == item.durationMin) return;
    await ref
        .read(dumpTaskRepositoryProvider)
        .updateDumpTaskDuration(item.id, durationMin);
  }

  Future<void> deleteDumpTask(DumpTaskModel item) async {
    await ref.read(dumpTaskRepositoryProvider).softDeleteDumpTask(item.id);
    ref
        .read(planBAnalyticsProvider)
        .trackDumpDeleted(source: item.source, wasCleared: item.isCleared);
  }

  Future<void> restoreDumpTask(String id) async {
    await ref.read(dumpTaskRepositoryProvider).restoreDumpTask(id);
  }

  Future<void> reorderActiveDumpTasks(List<String> orderedIds) async {
    await ref
        .read(dumpTaskRepositoryProvider)
        .reorderActiveDumpTasks(orderedIds);
  }

  String? _resolveUserId() {
    final authUser = ref.read(authUserStreamProvider).asData?.value;
    if (authUser != null && authUser.id.isNotEmpty) return authUser.id;
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile != null && profile.userId.isNotEmpty) return profile.userId;
    return null;
  }
}

/// State machine for the Voice Dump bottom sheet (`permission -> listening ->
/// review -> saved / error`).
@riverpod
class VoiceDumpController extends _$VoiceDumpController {
  Timer? _elapsedTimer;

  @override
  VoiceDumpState build() {
    final service = ref.read(voiceDumpServiceProvider);
    ref.onDispose(() {
      _stopTimer();
      unawaited(service.cancelListening());
    });
    return const VoiceDumpState();
  }

  void _stopTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
  }

  void _startTimer() {
    _stopTimer();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!ref.mounted || state.phase != VoiceDumpPhase.listening) {
        _stopTimer();
        return;
      }
      state = state.copyWith(
        elapsed: state.elapsed + const Duration(seconds: 1),
      );
    });
  }

  /// Enters the Voice Dump flow when the user taps the mic button.
  Future<void> openFlow() async {
    final service = ref.read(voiceDumpServiceProvider);
    if (!service.isPlatformSupported) {
      _transitionToError(VoiceDumpErrorKind.unavailable);
      return;
    }
    if (service.hasKnownPermission) {
      await requestPermissionAndListen();
    } else {
      state = const VoiceDumpState(phase: VoiceDumpPhase.permission);
    }
  }

  /// Requests microphone/speech permission via the OS/browser and starts live
  /// speech recognition if granted.
  Future<void> requestPermissionAndListen() async {
    if (!ref.mounted) return;
    final service = ref.read(voiceDumpServiceProvider);
    if (!service.isPlatformSupported) {
      _transitionToError(VoiceDumpErrorKind.unavailable);
      return;
    }

    state = state.copyWith(isBusy: true, clearErrorKind: true);

    final initResult = await service.initializeAndRequestPermission(
      onError: _handlePluginError,
      onStatus: _handlePluginStatus,
    );
    if (!ref.mounted) return;

    switch (initResult.status) {
      case VoiceInitStatus.granted:
        state = const VoiceDumpState(phase: VoiceDumpPhase.listening);
        _startTimer();
        final started = await service.startListening(
          onResult: _handleWords,
          onSoundLevelChange: _handleSoundLevel,
        );
        if (!ref.mounted) return;
        if (!started && state.phase == VoiceDumpPhase.listening) {
          _transitionToError(VoiceDumpErrorKind.unknown);
        }
      case VoiceInitStatus.permissionDenied:
        _transitionToError(VoiceDumpErrorKind.permissionDenied);
      case VoiceInitStatus.networkRequired:
        _transitionToError(VoiceDumpErrorKind.networkRequired);
      case VoiceInitStatus.unavailable:
        _transitionToError(VoiceDumpErrorKind.unavailable);
      case VoiceInitStatus.error:
        _transitionToError(VoiceDumpErrorKind.unknown);
    }
  }

  void _handleWords(String words, {required bool isFinal}) {
    if (!ref.mounted || state.phase != VoiceDumpPhase.listening) return;
    state = state.copyWith(transcript: words);
    if (isFinal) {
      _stopTimer();
      if (words.trim().isNotEmpty) {
        state = state.copyWith(
          phase: VoiceDumpPhase.review,
          soundLevel: 0,
          isBusy: false,
        );
      } else {
        _transitionToError(VoiceDumpErrorKind.noSpeech);
      }
    }
  }

  void _handleSoundLevel(double normalizedLevel) {
    if (!ref.mounted || state.phase != VoiceDumpPhase.listening) return;
    state = state.copyWith(soundLevel: normalizedLevel.clamp(0.0, 1.0));
  }

  void _handlePluginStatus(String status) {
    if (!ref.mounted || state.phase != VoiceDumpPhase.listening) return;
    final lower = status.toLowerCase();
    if (lower == 'done' || lower == 'notlistening') {
      _stopTimer();
      if (state.transcript.trim().isNotEmpty) {
        state = state.copyWith(
          phase: VoiceDumpPhase.review,
          soundLevel: 0,
          isBusy: false,
        );
      } else {
        _transitionToError(VoiceDumpErrorKind.noSpeech);
      }
    }
  }

  void _handlePluginError(VoiceDumpErrorKind kind) {
    if (!ref.mounted) return;
    if (state.phase == VoiceDumpPhase.review ||
        state.phase == VoiceDumpPhase.idle) {
      return;
    }
    if (state.phase == VoiceDumpPhase.listening &&
        kind == VoiceDumpErrorKind.noSpeech &&
        state.transcript.trim().isNotEmpty) {
      _stopTimer();
      state = state.copyWith(
        phase: VoiceDumpPhase.review,
        soundLevel: 0,
        isBusy: false,
      );
      return;
    }
    _transitionToError(kind);
  }

  /// Stops active listening and transitions to Review (if any words were
  /// captured) or the `"We didn't catch that"` error state.
  Future<void> stopAndReview() async {
    _stopTimer();
    await ref.read(voiceDumpServiceProvider).stopListening();
    if (!ref.mounted) return;
    if (state.transcript.trim().isNotEmpty) {
      state = state.copyWith(
        phase: VoiceDumpPhase.review,
        soundLevel: 0,
        isBusy: false,
      );
    } else {
      _transitionToError(VoiceDumpErrorKind.noSpeech);
    }
  }

  /// Updates the editable transcript in the Review step.
  void updateTranscript(String text) {
    if (!ref.mounted) return;
    state = state.copyWith(transcript: text);
  }

  /// Restarts listening from the Review or Error state.
  Future<void> recordAgain() async {
    await requestPermissionAndListen();
  }

  /// Cancels listening and resets to idle.
  Future<void> cancel() async {
    _stopTimer();
    await ref.read(voiceDumpServiceProvider).cancelListening();
    if (!ref.mounted) return;
    state = const VoiceDumpState();
  }

  /// Opens OS app settings when microphone permission was denied.
  Future<bool> openSystemSettings() {
    return ref.read(systemSettingsOpenerProvider).openAppSettings();
  }

  void _transitionToError(VoiceDumpErrorKind kind) {
    _stopTimer();
    if (!ref.mounted) return;
    state = state.copyWith(
      phase: VoiceDumpPhase.error,
      errorKind: kind,
      soundLevel: 0,
      isBusy: false,
    );
  }
}
