import 'package:flutter/foundation.dart';
import 'package:planb/features/task_dump/data/web_speech_support.dart';
import 'package:planb/features/task_dump/domain/voice_dump_models.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Maps a raw `speech_to_text` error string into a [VoiceDumpErrorKind].
VoiceDumpErrorKind classifySpeechErrorMessage(String rawMessage) {
  final msg = rawMessage.toLowerCase().trim();
  if (msg.contains('permission') ||
      msg.contains('not-allowed') ||
      msg.contains('not_allowed') ||
      msg.contains('service-not-allowed') ||
      msg.contains('denied') ||
      msg.contains('audio-capture')) {
    return VoiceDumpErrorKind.permissionDenied;
  }
  if (msg.contains('network') ||
      msg.contains('offline') ||
      msg.contains('internet') ||
      msg.contains('server')) {
    return VoiceDumpErrorKind.networkRequired;
  }
  if (msg.contains('no_match') ||
      msg.contains('no-speech') ||
      msg.contains('no_speech') ||
      msg.contains('speech_timeout') ||
      msg.contains('timeout') ||
      msg.contains('aborted')) {
    return VoiceDumpErrorKind.noSpeech;
  }
  if (msg.contains('not_available') ||
      msg.contains('unavailable') ||
      msg.contains('not_supported') ||
      msg.contains('language-not-supported')) {
    return VoiceDumpErrorKind.unavailable;
  }
  return VoiceDumpErrorKind.unknown;
}

/// Normalizes a `speech_to_text` dB sound level (typically `-2..10`) to
/// `[0.0, 1.0]`.
double normalizeSoundLevel(double rawLevel) {
  if (!rawLevel.isFinite) return 0;
  return ((rawLevel + 2.0) / 12.0).clamp(0.0, 1.0);
}

/// Production [VoiceDumpService] backed by `package:speech_to_text`.
///
/// Only the resulting text transcript is passed to PlanB; no audio is ever
/// recorded, stored, or uploaded by PlanB.
class SpeechToTextVoiceService implements VoiceDumpService {
  SpeechToTextVoiceService({SpeechToText? speechToText})
    : _speech = speechToText ?? SpeechToText();

  final SpeechToText _speech;

  bool _hasKnownPermission = false;
  bool _runtimeUnavailable = false;
  void Function(VoiceDumpErrorKind kind)? _errorCallback;
  void Function(String status)? _statusCallback;
  VoiceDumpErrorKind? _lastInitError;

  @override
  bool get isPlatformSupported =>
      !_runtimeUnavailable && isPlatformVoiceRecognitionSupported();

  @override
  bool get hasKnownPermission => _hasKnownPermission;

  @override
  Future<VoiceInitResult> initializeAndRequestPermission({
    void Function(VoiceDumpErrorKind kind)? onError,
    void Function(String status)? onStatus,
  }) async {
    _errorCallback = onError;
    _statusCallback = onStatus;
    _lastInitError = null;

    if (!isPlatformVoiceRecognitionSupported()) {
      _runtimeUnavailable = true;
      return const VoiceInitResult(VoiceInitStatus.unavailable);
    }

    try {
      final available = await _speech.initialize(
        onError: (error) {
          final kind = classifySpeechErrorMessage(error.errorMsg);
          _lastInitError = kind;
          if (kind == VoiceDumpErrorKind.permissionDenied) {
            _hasKnownPermission = false;
          }
          _errorCallback?.call(kind);
        },
        onStatus: (status) {
          _statusCallback?.call(status);
        },
        finalTimeout: const Duration(seconds: 4),
      );

      if (available) {
        final granted = await _speech.hasPermission;
        _hasKnownPermission = granted;
        if (!granted) {
          return const VoiceInitResult(VoiceInitStatus.permissionDenied);
        }
        return const VoiceInitResult(VoiceInitStatus.granted);
      }

      if (_lastInitError == VoiceDumpErrorKind.permissionDenied) {
        _hasKnownPermission = false;
        return const VoiceInitResult(VoiceInitStatus.permissionDenied);
      }
      if (_lastInitError == VoiceDumpErrorKind.networkRequired) {
        return const VoiceInitResult(VoiceInitStatus.networkRequired);
      }
      final hasPerm = await _speech.hasPermission;
      if (!hasPerm) {
        _hasKnownPermission = false;
        return const VoiceInitResult(VoiceInitStatus.permissionDenied);
      }
      _runtimeUnavailable = !kIsWeb;
      return const VoiceInitResult(VoiceInitStatus.unavailable);
    } on Object catch (error) {
      final kind = classifySpeechErrorMessage(error.toString());
      return switch (kind) {
        VoiceDumpErrorKind.permissionDenied => const VoiceInitResult(
          VoiceInitStatus.permissionDenied,
        ),
        VoiceDumpErrorKind.networkRequired => const VoiceInitResult(
          VoiceInitStatus.networkRequired,
        ),
        VoiceDumpErrorKind.unavailable => const VoiceInitResult(
          VoiceInitStatus.unavailable,
        ),
        _ => const VoiceInitResult(VoiceInitStatus.error),
      };
    }
  }

  @override
  Future<bool> startListening({
    required void Function(String words, {required bool isFinal}) onResult,
    void Function(double normalizedLevel)? onSoundLevelChange,
  }) async {
    try {
      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords, isFinal: result.finalResult);
        },
        onSoundLevelChange: onSoundLevelChange == null
            ? null
            : (level) => onSoundLevelChange(normalizeSoundLevel(level)),
        listenOptions: SpeechListenOptions(
          cancelOnError: true,
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 4),
        ),
      );
      return true;
    } on Object catch (error) {
      final kind = classifySpeechErrorMessage(error.toString());
      _errorCallback?.call(kind);
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } on Object {
      // Ignore stop errors when recogniser already closed.
    }
  }

  @override
  Future<void> cancelListening() async {
    try {
      await _speech.cancel();
    } on Object {
      // Ignore cancel errors when recogniser already closed.
    }
  }
}
