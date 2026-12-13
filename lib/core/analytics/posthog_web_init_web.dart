import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('window')
external JSObject get _window;

@JS('document')
external JSObject get _document;

@JS('eval')
external JSAny? _jsEval(JSString code);

bool _webPostHogInitialized = false;

/// Dynamically loads and initializes `posthog-js` on Flutter Web (Wasm-safe)
/// using runtime env values from `AppConfig`, avoiding hardcoded keys in
/// `web/index.html` and avoiding any network requests while opted out.
Future<void> ensurePostHogWebInitialized({
  required String apiKey,
  required String host,
}) async {
  if (_webPostHogInitialized) return;
  final trimmedKey = apiKey.trim();
  if (trimmedKey.isEmpty) return;
  final trimmedHost = host.trim().isEmpty
      ? 'https://us.i.posthog.com'
      : host.trim();

  try {
    final existing = _window.getProperty<JSAny?>('posthog'.toJS);
    if (existing != null && !existing.isUndefinedOrNull) {
      final posthogObj = existing as JSObject;
      if (posthogObj.has('__loaded')) {
        _webPostHogInitialized = true;
        return;
      }
    }

    // Minimal official posthog-js stub + async script loader using DOM APIs.
    final head = _document.getProperty<JSObject?>('head'.toJS);
    if (head == null) return;

    // Escape values safely for JS string literal.
    final safeKey = _escapeJsString(trimmedKey);
    final safeHost = _escapeJsString(trimmedHost);

    _jsEval(
      '''
(function(){
  if (window.posthog && window.posthog.__loaded) return;
  var t = document;
  var e = window.posthog = window.posthog || [];
  if (!e.__SV) {
    e._i = [];
    e.init = function(i, s, a) {
      function g(t, e) {
        var o = e.split(".");
        2 == o.length && (t = t[o[0]], e = o[1]);
        t[e] = function() {
          t.push([e].concat(Array.prototype.slice.call(arguments, 0)));
        };
      }
      var p = t.createElement("script");
      p.type = "text/javascript";
      p.crossOrigin = "anonymous";
      p.async = true;
      p.src = s.api_host.replace(".i.posthog.com", "-assets.i.posthog.com") + "/static/array.js";
      var r = t.getElementsByTagName("script")[0];
      r.parentNode.insertBefore(p, r);
      var u = e;
      void 0 !== a ? u = e[a] = [] : a = "posthog";
      u.people = u.people || [];
      var o = "init capture identify reset opt_in_capturing opt_out_capturing has_opted_out_capturing register unregister onFeatureFlags".split(" ");
      for (var n = 0; n < o.length; n++) g(u, o[n]);
      e._i.push([i, s, a]);
    };
    e.__SV = 1;
  }
  window.posthog.init("$safeKey", {
    api_host: "$safeHost",
    autocapture: false,
    capture_pageview: false,
    capture_pageleave: false,
    disable_session_recording: true,
    person_profiles: "identified_only",
    advanced_disable_feature_flags_on_first_load: true
  });
})();
'''
          .toJS,
    );
    _webPostHogInitialized = true;
  } on Object {
    // Never crash web startup if posthog-js cannot load (e.g. ad blocker or
    // offline).
  }
}

String _escapeJsString(String raw) {
  return raw
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll('\n', '')
      .replaceAll('\r', '');
}
