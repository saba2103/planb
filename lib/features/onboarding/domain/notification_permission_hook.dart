/// Hook invoked from the Notifications step (after Routine) in onboarding to ask the OS /
/// browser for notification permission.
///
/// Bound to P08b's `PlanBNotificationPermissionRequester` by default and
/// overrideable in tests.
abstract interface class NotificationPermissionRequester {
  /// Requests notification permission right after the Routine step.
  ///
  /// Returns `true` if granted (or already granted), `false` otherwise. Must
  /// never throw on unsupported platforms or when the user declines.
  Future<bool> requestPermissionAfterRoutine();
}

/// No-op implementation useful for isolated tests.
class NoOpNotificationPermissionRequester
    implements NotificationPermissionRequester {
  const NoOpNotificationPermissionRequester();

  @override
  Future<bool> requestPermissionAfterRoutine() async => false;
}
