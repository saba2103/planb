import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Wasm-safe Web lookup for `Intl.DateTimeFormat().resolvedOptions().timeZone`.
Future<String?> readRawPlatformTimeZone() async {
  try {
    final intl = globalContext['Intl'];
    if (intl == null || !intl.isA<JSObject>()) return null;
    final dateTimeFormat = (intl as JSObject).callMethod<JSAny?>(
      'DateTimeFormat'.toJS,
    );
    if (dateTimeFormat == null || !dateTimeFormat.isA<JSObject>()) return null;
    final options = (dateTimeFormat as JSObject).callMethod<JSAny?>(
      'resolvedOptions'.toJS,
    );
    if (options == null || !options.isA<JSObject>()) return null;
    final tz = (options as JSObject)['timeZone'];
    if (tz != null && tz.isA<JSString>()) {
      final value = (tz as JSString).toDart.trim();
      if (value.isNotEmpty) return value;
    }
  } on Object {
    // Fall back safely to UTC when browser Intl is restricted.
  }
  return null;
}
