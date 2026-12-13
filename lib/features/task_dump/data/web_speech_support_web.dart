import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Wasm-safe Web Speech API availability check.
///
/// Returns `true` on browsers exposing `SpeechRecognition` or
/// `webkitSpeechRecognition` (Chrome, Edge, Safari) and `false` on Firefox and
/// Brave (where Web Speech recognition is unavailable or disabled).
bool isPlatformVoiceRecognitionSupported() {
  final global = globalContext;
  final hasSpeechApi =
      global.has('SpeechRecognition') || global.has('webkitSpeechRecognition');
  if (!hasSpeechApi) return false;

  final nav = global['navigator'];
  if (nav != null && nav.isA<JSObject>()) {
    final navObj = nav as JSObject;
    // Brave exposes `navigator.brave` and blocks the Web Speech backend.
    if (navObj.has('brave')) return false;
    final uaRaw = navObj['userAgent'];
    if (uaRaw != null && uaRaw.isA<JSString>()) {
      final ua = (uaRaw as JSString).toDart.toLowerCase();
      if (ua.contains('firefox')) return false;
    }
  }
  return true;
}
