import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:planb/features/notifications/data/web_notification_bridge.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';

/// Wasm-safe browser `window.Notification` implementation using
/// `dart:js_interop` + `dart:js_interop_unsafe`.
///
/// Never throws when the Notification API is unavailable or permission is
/// denied.
class _BrowserWebNotificationBridge implements WebNotificationBridge {
  const _BrowserWebNotificationBridge();

  JSObject? _notificationCtor() {
    try {
      final raw = globalContext['Notification'];
      if (raw != null && raw.isA<JSObject>()) {
        return raw as JSObject;
      }
    } on Object {
      // Restricted browser context (e.g. insecure origin / private iframe).
    }
    return null;
  }

  NotificationPermissionStatus _parsePermission(JSAny? raw) {
    if (raw == null || !raw.isA<JSString>()) {
      return NotificationPermissionStatus.unsupported;
    }
    return switch ((raw as JSString).toDart.trim().toLowerCase()) {
      'granted' => NotificationPermissionStatus.granted,
      'denied' => NotificationPermissionStatus.denied,
      'default' => NotificationPermissionStatus.notDetermined,
      _ => NotificationPermissionStatus.unsupported,
    };
  }

  @override
  bool get isSupported => _notificationCtor() != null;

  @override
  NotificationPermissionStatus currentPermission() {
    final ctor = _notificationCtor();
    if (ctor == null) return NotificationPermissionStatus.unsupported;
    try {
      return _parsePermission(ctor['permission']);
    } on Object {
      return NotificationPermissionStatus.unsupported;
    }
  }

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    final ctor = _notificationCtor();
    if (ctor == null) return NotificationPermissionStatus.unsupported;
    final current = currentPermission();
    if (current == NotificationPermissionStatus.granted ||
        current == NotificationPermissionStatus.denied) {
      return current;
    }
    try {
      final result = ctor.callMethod<JSAny?>('requestPermission'.toJS);
      if (result == null) return currentPermission();
      if (result.isA<JSPromise>()) {
        final resolved = await (result as JSPromise).toDart;
        return _parsePermission(resolved);
      }
      return _parsePermission(result);
    } on Object {
      // Never error when permission is denied or blocked by browser policy.
      return NotificationPermissionStatus.denied;
    }
  }

  @override
  bool showNotification({
    required String title,
    required String body,
    required String tag,
    required void Function() onClick,
  }) {
    final ctor = _notificationCtor();
    if (ctor == null) return false;
    if (currentPermission() != NotificationPermissionStatus.granted) {
      return false;
    }
    try {
      final options = JSObject()
        ..['body'] = body.toJS
        ..['tag'] = tag.toJS;
      final instance = (ctor as JSFunction).callAsConstructor<JSObject>(
        title.toJS,
        options,
      );
      instance['onclick'] = (() {
        try {
          globalContext.callMethod<JSAny?>('focus'.toJS);
        } on Object {
          // Focus may be ignored by some browsers; still navigate.
        }
        try {
          instance.callMethod<JSAny?>('close'.toJS);
        } on Object {
          // Best-effort dismiss.
        }
        onClick();
      }).toJS;
      return true;
    } on Object {
      // Never throw if browser rejects Notification construction.
      return false;
    }
  }
}

WebNotificationBridge createPlatformWebNotificationBridge() =>
    const _BrowserWebNotificationBridge();
