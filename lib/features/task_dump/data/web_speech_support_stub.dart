import 'package:flutter/foundation.dart';

/// Returns whether the current native platform supports on-device speech
/// recognition for Voice Dump.
///
/// iOS, Android, macOS, and Windows are supported by `speech_to_text`; Linux
/// desktop has no built-in recogniser.
bool isPlatformVoiceRecognitionSupported() {
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS ||
    TargetPlatform.android ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => true,
    TargetPlatform.fuchsia || TargetPlatform.linux => false,
  };
}
