# P08a · Onboarding Implementation Plan

**Goal:** Build the approved Main design 8-step `/onboarding` flow (`PlanB/Onboarding-Name` through `PlanB/Onboarding-Summary`, excluding deferred D07 R5 revamp) so new accounts go `Auth -> Onboarding -> Home` and land on a real, pre-filled day with Sleep and Routine saved as repeating Fixed tasks.

## 1. Architecture & Data Flow
- **Local-only resumable progress (`lib/core/db/powersync_schema.dart`):**
  - Add `Table.localOnly('onboarding_progress', [Column.integer('step_index'), Column.text('draft_json'), Column.text('updated_at')])`.
  - Never enqueues `ps_crud` sync mutations, works identically on Android, iOS, and Web Wasm OPFS/IndexedDB, persists across app kills/restarts, and is wiped automatically on sign-out via `disconnectAndClear()`.
- **Device IANA time zone detection (`lib/core/time/device_time_zone*.dart`):**
  - Web (Wasm-safe `dart:js_interop`): `Intl.DateTimeFormat().resolvedOptions().timeZone`.
  - iOS (`AppDelegate.swift`) & Android (`MainActivity.kt`): `getTimeZone` method on existing `app.planb/system_settings` MethodChannel returning `TimeZone.current.identifier` / `TimeZone.getDefault().id`.
  - Validated against `DayPolicy` embedded IANA database with `'UTC'` fallback.
- **Pure-Dart domain (`lib/features/onboarding/domain/`):**
  - `onboarding_models.dart`: `OnboardingStep` (8 steps), `OnboardingLabelDraft`, `OnboardingSleepDraft` (default 11:00 PM – 7:00 AM -> `startMinute = -60`, `durationMin = 480`), `OnboardingRoutineItemDraft` (default 6 items matching Figma `2178:71402`), `OnboardingDraft` with JSON persistence, and `computeOnboardingSummary` using P04 `DayBudget.compute` + `RecurrenceEngine` for typical weekday & weekend budgets and donut segments.
  - `notification_permission_hook.dart`: `NotificationPermissionRequester` interface + `NoOpNotificationPermissionRequester` marked `TODO(P08b)` invoked right after Step 7 (Routine).
- **Local-first repository (`lib/features/onboarding/data/onboarding_repository.dart`):**
  - `loadDraft` / `saveDraft` / `clearDraft` on `onboarding_progress`.
  - `saveProfileDraft` to persist `display_name` and `time_zone` on Step 1 while keeping `onboarding_done = false`.
  - `completeOnboarding`: single atomic SQLite `writeTransaction` creating/updating `profiles` (`display_name`, `time_zone`, `onboarding_done = 1`), inserting starter/edited `labels`, inserting daily midnight-crossing Fixed `Sleep` `task_series` (`FREQ=DAILY`, `start_minute = -60`, `duration_min = 480`, `starts_on = today`), inserting enabled Routine Fixed `task_series` with proper RRULEs (`FREQ=DAILY`, `FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR`, etc.), and deleting the local `onboarding_progress` row.
- **Privacy-safe analytics (`lib/core/analytics/planb_analytics.dart`):**
  - Add `PlanBOnboardingAnalytics.trackOnboardingCompleted` (counts and durations only — never names or titles).

## 2. Presentation Layer (`lib/features/onboarding/presentation/`)
- `onboarding_providers.dart`: Riverpod 3 codegen `OnboardingController` managing resumable state, profile draft persistence, notification permission hook after Step 7, and atomic completion on Step 8.
- `onboarding_screen.dart`: Responsive centered scaffold (`maxWidth: 480` on tablet/desktop), `PopScope` back handling, 8-segment Brand Blue progress bar, Back + `Step X of 8` + conditional `Skip` (Steps 1–5 only, jumping to Step 6 Sleep), calm loading/error UI, and bottom primary CTA (`Next` / `Start Planning`).
- 8 step views in `lib/features/onboarding/presentation/steps/`:
  1. `onboarding_name_step.dart` (`2178:70771`)
  2. `onboarding_plan_backwards_step.dart` (`2178:70863`)
  3. `onboarding_fixed_flexible_step.dart` (`2178:70975`)
  4. `onboarding_todo_dump_step.dart` (`2178:71084`)
  5. `onboarding_labels_step.dart` (`2178:71189`) + `OnboardingLabelEditorSheet`
  6. `onboarding_sleep_step.dart` (`2178:71294`) with `showTimePicker` for Bedtime & Wake up
  7. `onboarding_routine_step.dart` (`2178:71402`) with `PlanBToggle` rows + `OnboardingRoutineItemSheet` for editing & `+ Add something else`
  8. `onboarding_summary_step.dart` (`2178:71543`) with 200×200 routine donut painter + `DayBudget` breakdown + weekend free-time caption
- Wire `/onboarding` in `lib/core/router/app_router.dart` to `OnboardingScreen` and remove `onboarding_placeholder_screen.dart`.

## 3. Verification & Acceptance Checklist
- Unit tests for sleep midnight math, RRULEs, `DayBudget` summary, draft JSON round-trip, and timezone resolution.
- Real PowerSync SQLite repository tests for kill-and-resume persistence across DB reopen, atomic commit, today/tomorrow expansion on `TaskRepository`, and `onboarding_done` sync queue.
- Widget/integration tests for full `Auth -> Onboarding -> Home` flow (Home displaying routine tasks for today and tomorrow), notification hook trigger after Routine, mid-flow kill/resume, cross-device `onboarding_done = true` skip, error state, and 200% text scale.
- 16 Light & Dark goldens covering all 8 steps (`test/goldens/p08a/`).
- `dart format`, `fvm flutter analyze` (0 warnings), `fvm flutter test --timeout 120s`, and Android / iOS / Web Wasm verification.
