// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Platform notification adapter (mobile `flutter_local_notifications` or
/// web Notification API + timers). Overrideable in tests.

@ProviderFor(notificationPlatformAdapter)
final notificationPlatformAdapterProvider =
    NotificationPlatformAdapterProvider._();

/// Platform notification adapter (mobile `flutter_local_notifications` or
/// web Notification API + timers). Overrideable in tests.

final class NotificationPlatformAdapterProvider
    extends
        $FunctionalProvider<
          NotificationPlatformAdapter,
          NotificationPlatformAdapter,
          NotificationPlatformAdapter
        >
    with $Provider<NotificationPlatformAdapter> {
  /// Platform notification adapter (mobile `flutter_local_notifications` or
  /// web Notification API + timers). Overrideable in tests.
  NotificationPlatformAdapterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPlatformAdapterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPlatformAdapterHash();

  @$internal
  @override
  $ProviderElement<NotificationPlatformAdapter> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationPlatformAdapter create(Ref ref) {
    return notificationPlatformAdapter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationPlatformAdapter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationPlatformAdapter>(value),
    );
  }
}

String _$notificationPlatformAdapterHash() =>
    r'b6255f46998a491206622fa4db7ad55d1355eb78';

/// Pure-Dart 7-day notification schedule planner (capped at 60 pending).

@ProviderFor(notificationSchedulePlanner)
final notificationSchedulePlannerProvider =
    NotificationSchedulePlannerProvider._();

/// Pure-Dart 7-day notification schedule planner (capped at 60 pending).

final class NotificationSchedulePlannerProvider
    extends
        $FunctionalProvider<
          NotificationSchedulePlanner,
          NotificationSchedulePlanner,
          NotificationSchedulePlanner
        >
    with $Provider<NotificationSchedulePlanner> {
  /// Pure-Dart 7-day notification schedule planner (capped at 60 pending).
  NotificationSchedulePlannerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSchedulePlannerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSchedulePlannerHash();

  @$internal
  @override
  $ProviderElement<NotificationSchedulePlanner> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationSchedulePlanner create(Ref ref) {
    return notificationSchedulePlanner(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationSchedulePlanner value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationSchedulePlanner>(value),
    );
  }
}

String _$notificationSchedulePlannerHash() =>
    r'a73f14ba301800ecfff3a2369e141185c56aaa07';

/// Local-first offline scheduler service coordinating SQLite reads and
/// idempotent PlanB-owned notification rescheduling.

@ProviderFor(notificationSchedulerService)
final notificationSchedulerServiceProvider =
    NotificationSchedulerServiceProvider._();

/// Local-first offline scheduler service coordinating SQLite reads and
/// idempotent PlanB-owned notification rescheduling.

final class NotificationSchedulerServiceProvider
    extends
        $FunctionalProvider<
          NotificationSchedulerService,
          NotificationSchedulerService,
          NotificationSchedulerService
        >
    with $Provider<NotificationSchedulerService> {
  /// Local-first offline scheduler service coordinating SQLite reads and
  /// idempotent PlanB-owned notification rescheduling.
  NotificationSchedulerServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSchedulerServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSchedulerServiceHash();

  @$internal
  @override
  $ProviderElement<NotificationSchedulerService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationSchedulerService create(Ref ref) {
    return notificationSchedulerService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationSchedulerService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationSchedulerService>(value),
    );
  }
}

String _$notificationSchedulerServiceHash() =>
    r'93e27a8e0f9ec7085c5c548b7a7692c7cb40a324';

/// Reactive effective notification settings from the active user's profile.
///
/// Consumed by P09b's Settings -> Notifications section.

@ProviderFor(notificationSettings)
final notificationSettingsProvider = NotificationSettingsProvider._();

/// Reactive effective notification settings from the active user's profile.
///
/// Consumed by P09b's Settings -> Notifications section.

final class NotificationSettingsProvider
    extends
        $FunctionalProvider<
          NotificationSettings,
          NotificationSettings,
          NotificationSettings
        >
    with $Provider<NotificationSettings> {
  /// Reactive effective notification settings from the active user's profile.
  ///
  /// Consumed by P09b's Settings -> Notifications section.
  NotificationSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSettingsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSettingsHash();

  @$internal
  @override
  $ProviderElement<NotificationSettings> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationSettings create(Ref ref) {
    return notificationSettings(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationSettings>(value),
    );
  }
}

String _$notificationSettingsHash() =>
    r'1cdbccb056e9cb8f0f2e97cabe2f6c9e6a76e76e';

/// Returns the web limitation note when running on web, or `null` on mobile.
///
/// Consumed by P09b's Settings -> Notifications section.

@ProviderFor(notificationWebNote)
final notificationWebNoteProvider = NotificationWebNoteProvider._();

/// Returns the web limitation note when running on web, or `null` on mobile.
///
/// Consumed by P09b's Settings -> Notifications section.

final class NotificationWebNoteProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Returns the web limitation note when running on web, or `null` on mobile.
  ///
  /// Consumed by P09b's Settings -> Notifications section.
  NotificationWebNoteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationWebNoteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationWebNoteHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return notificationWebNote(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$notificationWebNoteHash() =>
    r'3e6a15cb277f3e429fb39ec8df65a7861074aae0';

/// Settings mutations for P09b's Notifications section (toggles, Fixed default
/// minutes, morning plan time, and evening todo nudge time).
///
/// Writes to local SQLite via [ProfileRepository] so changes sync via
/// PowerSync and immediately trigger a local notification reschedule.

@ProviderFor(NotificationSettingsController)
final notificationSettingsControllerProvider =
    NotificationSettingsControllerProvider._();

/// Settings mutations for P09b's Notifications section (toggles, Fixed default
/// minutes, morning plan time, and evening todo nudge time).
///
/// Writes to local SQLite via [ProfileRepository] so changes sync via
/// PowerSync and immediately trigger a local notification reschedule.
final class NotificationSettingsControllerProvider
    extends
        $NotifierProvider<
          NotificationSettingsController,
          NotificationSettings
        > {
  /// Settings mutations for P09b's Notifications section (toggles, Fixed default
  /// minutes, morning plan time, and evening todo nudge time).
  ///
  /// Writes to local SQLite via [ProfileRepository] so changes sync via
  /// PowerSync and immediately trigger a local notification reschedule.
  NotificationSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSettingsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSettingsControllerHash();

  @$internal
  @override
  NotificationSettingsController create() => NotificationSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationSettings>(value),
    );
  }
}

String _$notificationSettingsControllerHash() =>
    r'c34b60caad2aecbe3b4690cbcd1f8499017267da';

/// Settings mutations for P09b's Notifications section (toggles, Fixed default
/// minutes, morning plan time, and evening todo nudge time).
///
/// Writes to local SQLite via [ProfileRepository] so changes sync via
/// PowerSync and immediately trigger a local notification reschedule.

abstract class _$NotificationSettingsController
    extends $Notifier<NotificationSettings> {
  NotificationSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<NotificationSettings, NotificationSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<NotificationSettings, NotificationSettings>,
              NotificationSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Manages cross-platform notification permission status, prompts, and opening
/// system notification settings (shared by Onboarding P08a and Settings P09b).

@ProviderFor(NotificationPermissionController)
final notificationPermissionControllerProvider =
    NotificationPermissionControllerProvider._();

/// Manages cross-platform notification permission status, prompts, and opening
/// system notification settings (shared by Onboarding P08a and Settings P09b).
final class NotificationPermissionControllerProvider
    extends
        $NotifierProvider<
          NotificationPermissionController,
          NotificationPermissionSnapshot
        > {
  /// Manages cross-platform notification permission status, prompts, and opening
  /// system notification settings (shared by Onboarding P08a and Settings P09b).
  NotificationPermissionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPermissionControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPermissionControllerHash();

  @$internal
  @override
  NotificationPermissionController create() =>
      NotificationPermissionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationPermissionSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationPermissionSnapshot>(
        value,
      ),
    );
  }
}

String _$notificationPermissionControllerHash() =>
    r'1f9c42f132cf82ad2e53e019b47f7c23b50d31c9';

/// Manages cross-platform notification permission status, prompts, and opening
/// system notification settings (shared by Onboarding P08a and Settings P09b).

abstract class _$NotificationPermissionController
    extends $Notifier<NotificationPermissionSnapshot> {
  NotificationPermissionSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              NotificationPermissionSnapshot,
              NotificationPermissionSnapshot
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                NotificationPermissionSnapshot,
                NotificationPermissionSnapshot
              >,
              NotificationPermissionSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Reactive coordinator that:
/// 1. Reschedules on app start, app resume, and whenever `tasks`,
///    `task_series`, `todos`, or `profiles` change in local SQLite (including
///    changes arriving through PowerSync sync).
/// 2. Cancels PlanB-owned notifications on sign-out.
/// 3. Deep-links notification taps (foreground, background, and cold launch)
///    to Task Detail (`/task/:id?date=...`), Home (`/home`), or Todo (`/todo`).

@ProviderFor(NotificationCoordinator)
final notificationCoordinatorProvider = NotificationCoordinatorProvider._();

/// Reactive coordinator that:
/// 1. Reschedules on app start, app resume, and whenever `tasks`,
///    `task_series`, `todos`, or `profiles` change in local SQLite (including
///    changes arriving through PowerSync sync).
/// 2. Cancels PlanB-owned notifications on sign-out.
/// 3. Deep-links notification taps (foreground, background, and cold launch)
///    to Task Detail (`/task/:id?date=...`), Home (`/home`), or Todo (`/todo`).
final class NotificationCoordinatorProvider
    extends $NotifierProvider<NotificationCoordinator, void> {
  /// Reactive coordinator that:
  /// 1. Reschedules on app start, app resume, and whenever `tasks`,
  ///    `task_series`, `todos`, or `profiles` change in local SQLite (including
  ///    changes arriving through PowerSync sync).
  /// 2. Cancels PlanB-owned notifications on sign-out.
  /// 3. Deep-links notification taps (foreground, background, and cold launch)
  ///    to Task Detail (`/task/:id?date=...`), Home (`/home`), or Todo (`/todo`).
  NotificationCoordinatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationCoordinatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationCoordinatorHash();

  @$internal
  @override
  NotificationCoordinator create() => NotificationCoordinator();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$notificationCoordinatorHash() =>
    r'f54adbabc382fc905e035068745776dce13d43c0';

/// Reactive coordinator that:
/// 1. Reschedules on app start, app resume, and whenever `tasks`,
///    `task_series`, `todos`, or `profiles` change in local SQLite (including
///    changes arriving through PowerSync sync).
/// 2. Cancels PlanB-owned notifications on sign-out.
/// 3. Deep-links notification taps (foreground, background, and cold launch)
///    to Task Detail (`/task/:id?date=...`), Home (`/home`), or Todo (`/todo`).

abstract class _$NotificationCoordinator extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
