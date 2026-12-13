import 'package:meta/meta.dart';

/// State phases for the Voice Dump bottom sheet (`docs/figma-map.md`
/// `2182:73409..2182:73971`).
enum VoiceDumpPhase { idle, permission, listening, review, error }

/// Categorised Voice Dump failure modes for calm, actionable recovery UI.
enum VoiceDumpErrorKind {
  /// No words were captured before timeout or stop.
  noSpeech,

  /// User denied microphone or speech recognition permission.
  permissionDenied,

  /// On-device recogniser requires network access while offline.
  networkRequired,

  /// Speech recognition engine is unavailable on this device/browser.
  unavailable,

  /// Catch-all fallback error.
  unknown,
}

/// Result of initializing speech recognition & requesting permission.
enum VoiceInitStatus {
  granted,
  permissionDenied,
  unavailable,
  networkRequired,
  error,
}

@immutable
class VoiceInitResult {
  const VoiceInitResult(this.status, {this.detail});

  final VoiceInitStatus status;
  final String? detail;

  bool get isGranted => status == VoiceInitStatus.granted;
}

/// Immutable state for the Voice Dump capture flow.
@immutable
class VoiceDumpState {
  const VoiceDumpState({
    this.phase = VoiceDumpPhase.idle,
    this.transcript = '',
    this.elapsed = Duration.zero,
    this.soundLevel = 0.0,
    this.errorKind,
    this.isBusy = false,
  });

  final VoiceDumpPhase phase;
  final String transcript;
  final Duration elapsed;

  /// Normalized mic input level in `[0.0, 1.0]` used to animate waveform bars.
  final double soundLevel;

  final VoiceDumpErrorKind? errorKind;
  final bool isBusy;

  bool get hasTranscript => transcript.trim().isNotEmpty;

  /// Formats [elapsed] as `"0:04"`, `"1:12"`, etc.
  String get formattedElapsed {
    final totalSec = elapsed.inSeconds < 0 ? 0 : elapsed.inSeconds;
    final mins = totalSec ~/ 60;
    final secs = totalSec % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  VoiceDumpState copyWith({
    VoiceDumpPhase? phase,
    String? transcript,
    Duration? elapsed,
    double? soundLevel,
    VoiceDumpErrorKind? errorKind,
    bool clearErrorKind = false,
    bool? isBusy,
  }) {
    return VoiceDumpState(
      phase: phase ?? this.phase,
      transcript: transcript ?? this.transcript,
      elapsed: elapsed ?? this.elapsed,
      soundLevel: soundLevel ?? this.soundLevel,
      errorKind: clearErrorKind ? null : (errorKind ?? this.errorKind),
      isBusy: isBusy ?? this.isBusy,
    );
  }
}

/// Abstract speech-to-text adapter encapsulating `package:speech_to_text`.
///
/// PlanB keeps only the resulting text — no audio is ever recorded, stored, or
/// uploaded by PlanB.
abstract class VoiceDumpService {
  /// Whether this platform/browser supports speech recognition.
  ///
  /// Returns `false` on unsupported browsers (e.g. Firefox, Brave) so the mic
  /// button is hidden cleanly without triggering any OS prompt.
  bool get isPlatformSupported;

  /// Whether permission has already been granted in this session so subsequent
  /// taps can skip the permission explainer.
  bool get hasKnownPermission;

  /// Initializes the speech recogniser and triggers the OS/browser permission
  /// prompt when needed.
  Future<VoiceInitResult> initializeAndRequestPermission({
    void Function(VoiceDumpErrorKind kind)? onError,
    void Function(String status)? onStatus,
  });

  /// Begins listening and streams live partial/final transcript updates.
  Future<bool> startListening({
    required void Function(String words, {required bool isFinal}) onResult,
    void Function(double normalizedLevel)? onSoundLevelChange,
  });

  /// Gracefully stops listening so the recogniser can emit final words.
  Future<void> stopListening();

  /// Immediately cancels the active listening session.
  Future<void> cancelListening();
}

/// Opens the OS app settings page so the user can re-enable a denied
/// microphone or speech recognition permission.
abstract class SystemSettingsOpener {
  /// Returns `true` if the OS settings screen was opened, or `false` on
  /// platforms without a native settings URI (e.g. web browsers).
  Future<bool> openAppSettings();
}
