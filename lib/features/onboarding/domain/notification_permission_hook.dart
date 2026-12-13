/// Hook invoked right after Step 7 (Routine) in onboarding to ask the OS /
/// browser for notification permission.
///
/// P08b replaces [NoOpNotificationPermissionRequester] with the real
/// `flutter_local_notifications` permission helper.
abstract interface class NotificationPermissionRequester {
  /// Requests notification permission right after the Routine step.
  ///
  /// Returns `true` if granted (or already granted), `false` otherwise. Must
  /// never throw on unsupported platforms or when the user declines.
  Future<bool> requestPermissionAfterRoutine();
}

/// Default no-op implementation until P08b wires local notifications.
// TODO(P08b): Replace NoOpNotificationPermissionRequester with P08b's
// flutter_local_notifications permission helper.
class NoOpNotificationPermissionRequester
    implements NotificationPermissionRequester {
  const NoOpNotificationPermissionRequester();

  @override
  Future<bool> requestPermissionAfterRoutine() async => false;
}
