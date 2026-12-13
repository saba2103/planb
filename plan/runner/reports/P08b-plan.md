# P08b Implementation Plan · Local Notifications

## Scope & Decisions
- **Goal**: Offline-first local reminders with no push server, built on `flutter_local_notifications` + `timezone`, covering Android, iOS, and Web.
- **Deferred decision honoured**: **D07 (Revamp R5 Onboarding)** is pending review — we will NOT build the R5 notifications permission screen (`2209:78716`). Instead we build a simple, calm system-style explainer dialog (using `tokens.dart` and `PlanBButton`) invoked before asking the OS/browser for permission.
- **Schema compatibility**: Uses existing `public.profiles` notification columns (`notify_task_default_min`, `notify_morning_enabled`, `notify_morning_time`, `notify_evening_enabled`, `notify_evening_time`) and `tasks`/`task_series` `remind_offset_min` without adding migrations. `notify_task_default_min == null` acts as global task reminders off (documented as a non-blocking `PRODUCT-QUESTION`).

## Architecture

### 1. Pure-Dart Domain Layer (`lib/features/notifications/domain/`)
Zero Flutter imports; `Clock` injected everywhere.
- `notification_settings.dart`:
  - `NotificationSettings` immutable model derived from `ProfileModel` (defaults: Fixed task default `10` min, morning enabled at `08:00`, evening enabled at `20:00`, `UTC`).
  - Helpers `parseSqlTimeToMinuteOfDay` and `formatMinuteOfDayToSqlTime`.
- `notification_payload.dart`:
  - `NotificationKind` (`task`, `morning`, `evening`).
  - `NotificationPayload` JSON codec (privacy-safe: stores only `type`, `date`, and optional `taskId` — never titles) and `toRouteLocation()` mapping:
    - `task` -> `/task/<encodedId>?date=YYYY-MM-DD`
    - `morning` -> `/home`
    - `evening` -> `/todo`
- `notification_permission_state.dart`:
  - `NotificationPermissionStatus` (`notDetermined`, `granted`, `denied`, `unsupported`).
  - `NotificationPermissionSnapshot` (`status`, `exactAlarmsGranted`, `isWeb`).
- `planned_notification.dart`:
  - `PlanBNotificationIds`: reserves `410000..419999` (`isOwnedId(int id)`), deterministic ID generation per kind/date/task with collision probing so reschedules only ever cancel PlanB's own IDs.
  - `PlannedNotification`: `id`, `kind`, `fireAtUtc`, `timeZone`, `title`, `body`, `payload`.
- `notification_schedule_planner.dart`:
  - `NotificationSchedulePlanner`: computes up to `maxPendingNotifications = 60` reminders across the next `7` days (`today` through `today + 6` inclusive, querying tasks in `[today, today + 7]` so midnight-crossing tasks ending on `today + 7` that start on `today + 6` evening are included):
    1. **Task reminders**: timed tasks (`startMinute != null`) with `remindOffsetMin != null`, firing at wall-clock `startDateTime - remindOffsetMin` in profile timezone (`"<Title> starts in 10 min"` / `"<Title> starts now"`). Skips untimed tasks, null offsets, cancelled occurrences, and all tasks when `taskRemindersEnabled == false`.
    2. **Morning plan**: daily at `notify_morning_time` when `notify_morning_enabled == true`, using `DayBudget.compute` (`"You have 6h Fixed, 3h Flexible and 15h Available today."`).
    3. **Evening todo nudge**: daily at `notify_evening_time` when `notify_evening_enabled == true`, only for days with at least one active unticked todo on that date (`"1 todo still open today."` / `"3 todos still open today."`).
  - Filters strictly `fireAt > now`, sorts chronologically with deterministic tie-breakers, and caps at `60` pending notifications (safely below iOS's 64 limit).
- `notification_platform_adapter.dart`:
  - Platform-agnostic interface implemented by mobile (`FlutterLocalNotificationsAdapter`), web (`WebNotificationAdapter`), and in-memory test fakes (`FakeNotificationPlatformAdapter`).

### 2. Data & Platform Adapters (`lib/features/notifications/data/`)
- `flutter_local_notifications_adapter.dart`:
  - Wraps `flutter_local_notifications` (v23 API) for Android & iOS.
  - Android: notification channel `planb_reminders`, requests `POST_NOTIFICATIONS` (Android 13+), requests exact alarms (Android 14+) and gracefully falls back to `AndroidScheduleMode.inexactAllowWhileIdle` if denied.
  - iOS: requests alert/badge/sound with `provisional: false`.
  - Reads `getNotificationAppLaunchDetails()` for cold-start deep-linking and streams foreground/background taps.
  - Idempotent cancellation: inspects `pendingNotificationRequests()` and cancels ONLY `PlanBNotificationIds.isOwnedId(id)`.
- `web_notification_bridge.dart`, `_stub.dart`, `_web.dart`:
  - Wasm-safe `dart:js_interop` wrapper over browser `window.Notification` API (permission query, permission request, notification display + `onclick` window focus & callback). Never throws when unsupported or denied.
- `web_notification_adapter.dart`:
  - Schedules `PlannedNotification`s using Dart `Timer`s while the tab is open, cancelling prior timers on reschedule/sign-out/dispose, and silently no-oping if permission is denied/revoked.
- `notification_scheduler_service.dart`:
  - Coordinates reading local SQLite (`TaskRepository.getRange(today, today + 7)`, `TodoRepository`, `ProfileRepository`), calling `NotificationSchedulePlanner`, and applying the diff/reschedule through `NotificationPlatformAdapter` inside a serialized queue (preventing overlapping async reschedules).
  - Supports `rescheduleNow()` and `cancelAllOwned()`.
- Extend `ProfileRepository` with `updateNotificationSettings(...)` for clean partial updates without overwriting unrelated profile columns.
- Update `TaskFormController` so an explicit `profile.notifyTaskDefaultMin == null` respects global reminders off instead of falling back to `10`.

### 3. Native Platform Configuration
- **Android**:
  - `android/app/build.gradle.kts`: enable `isCoreLibraryDesugaringEnabled = true` and add `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")` (as required by `flutter_local_notifications`).
  - `android/app/src/main/AndroidManifest.xml`: add `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, plus `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver`.
- **iOS**:
  - `ios/Runner/AppDelegate.swift`: assign `UNUserNotificationCenter.current().delegate = self` on iOS 10+ for foreground presentation & tap handling.

### 4. Presentation, Lifecycle, Onboarding & Settings Providers (`lib/features/notifications/presentation/`)
- `notification_settings_providers.dart`:
  - Exposes `notificationSettingsProvider`, `notificationSettingsControllerProvider` (task toggle, default Fixed minutes, morning toggle/time, evening toggle/time), `notificationPermissionControllerProvider` (status, request, open system settings), and `notificationWebNote` for P09b Settings.
- `notification_lifecycle_providers.dart`:
  - Reactive scheduler controller watching auth, local PowerSync DB (`triggerOnTables: ['tasks', 'task_series', 'todos', 'profiles']`), and `AppLifecycleListener` (`onResume`).
  - Reschedules on start, resume, and any local or synced DB change; cancels owned notifications on sign-out (also wired into `AuthController.signOut()`).
  - Handles notification tap stream and cold-start launch payload, routing to `/task/:id?date=...`, `/home`, or `/todo` once signed in & onboarded.
- `notification_permission_explainer_dialog.dart`:
  - Simple system-style explainer dialog (Light & Dark, 200% text-scale safe, `>= 44 px` tap targets, web note on web) + `explainAndRequestNotificationPermission(context, ref)` helper shared by Onboarding and Settings.
- Wire `OnboardingScreen` + `notificationPermissionRequesterProvider` so completing Step 7 (Routine) explains first then requests permission without breaking existing P08a tests.
- Mount lightweight `NotificationLifecycleHost` inside `PlanBApp` (safe in headless widget tests with no hanging timers).

### 5. Verification Plan
- Unit tests (`test/features/notifications/domain/notification_scheduler_planner_test.dart`): week expansion, repeats, edits/cancellations, untimed skipped, off reminders, midnight-crossing tasks (including day+7 boundary), morning `DayBudget` copy, evening open-todo count & suppression when ticked/deleted, <= 60 cap, owned ID isolation, payload routes.
- Data/integration tests (`test/features/notifications/data/notification_scheduler_service_test.dart` & `web_notification_adapter_test.dart`): real `:memory:` PowerSync SQLite DB CRUD + simulated sync update rescheduling, idempotent owned-only cancel, sign-out cleanup, Android inexact fallback, web timer firing & denied-permission safety.
- Widget & golden tests (`test/features/notifications/presentation/notification_flow_test.dart` & `test/goldens/p08b_notifications_goldens_test.dart`): explainer dialog (Light/Dark, mobile & web, 200% text scale), Onboarding explain-then-ask flow, deep-link routing for all 3 types, Settings provider round-trip.
- Build & run checks: `dart format`, `fvm flutter analyze`, `fvm flutter test --timeout 120s`, iOS Simulator launch, Chrome Wasm build/run, Android debug APK build.
