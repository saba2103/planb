# P09b · Profile and Settings — Implementation Plan

## Scope & Guardrails
- **Approved Main design only** (Figma section `2157:51334` + Dark mode `2183:75370`, `2183:75576`). Deferred decision **D09 (Revamp R7 Science settings)** is excluded.
- **Standalone `material_ui`** only (`package:material_ui/material_ui.dart`, zero `package:flutter/material.dart` imports).
- **Local-first PowerSync**: all profile, label, and routine reads/writes go through local SQLite repositories (`ProfileRepository`, `LabelRepository`, `TaskSeriesRepository`); the only direct backend call is account deletion (Edge Function / RPC), followed by full local cleanup.
- **Design tokens**: all colours, typography (Montserrat), radii, and spacing come from `tokens.dart` and `PlanBTheme`. No hard-coded hex colours or magic sizes in widgets.
- **Accessibility**: `>= 44 px` tap targets, semantic labels on icon buttons and rows, clean layout at 200% text scale.

## Architecture & File Plan

### 1. Domain & Data Layer
- **Auth (`lib/features/auth/`)**
  - Extend `AuthUser` with optional `provider` (`String?`, e.g. `'google'`, `'apple'`, `'email'`) and computed `signInProviderLabel` (`"Signed in with Google"`, `"Signed in with Apple"`, etc.); populate from `user.appMetadata['provider']` in `mapSupabaseUser`.
  - Add `Future<void> deleteAccount()` to `AuthRepository` (`SupabaseAuthRepository` invokes `supabase/functions/delete-account` with `{confirm: 'DELETE'}`, falling back to `rpc('delete_my_account')` when local functions runtime is not served; `UnconfiguredAuthRepository` throws a calm `StateError`).
  - Add `isDeletingAccount` to `AuthActionState` and `Future<String?> deleteAccount()` to `AuthController`: invokes `authRepository.deleteAccount()`, cancels PlanB-owned notifications, runs `disconnectAndClear()` on PowerSync SQLite, clears local auth session, and returns `null` on success or a calm error message on failure (preserving local data if server deletion fails).
- **Profile & Theme Sync (`lib/features/settings/data/profile_repository.dart`, `lib/core/theme/theme_mode_provider.dart`)**
  - Add `updateDisplayName({required String userId, required String displayName})` and `updateThemePreference({required String userId, required ThemePreference theme})` to `ProfileRepository`.
  - Add `themePreferenceToThemeMode` / `themeModeToPreference` helpers and wire reactive `profileThemeSyncProvider` in `PlanBApp` so `profiles.theme` applies immediately on startup, cross-device sync, and user selection (while keeping `ThemeModeController.setThemeMode` standalone-testable and resetting to `ThemeMode.system` on sign-out).
- **Labels (`lib/features/settings/data/label_repository.dart`, `lib/features/settings/domain/settings_models.dart`)**
  - Pure-Dart `LabelWithUsageCount`, `RoutineSeriesSummary`, `RoutineSummarySnapshot`, and `SettingsProfileSummary` in `lib/features/settings/domain/settings_models.dart` (zero Flutter imports).
  - Add `watchLabelUsageCounts()` (reactive query counting active one-off `tasks` + active `task_series` per `label_id`, watching `labels`, `tasks`, `task_series`) and atomic `deleteLabelAndClearReferences(String labelId)` (clears `label_id = NULL` on active `tasks` and `task_series` and soft-deletes the label in one SQLite write transaction so tasks keep existing with no label = grey and sync cleanly across devices).
  - Add case-insensitive duplicate label name validation helper so rename/create never hits Postgres `labels_user_name_active_uidx`.
- **Routine (`lib/features/settings/domain/settings_models.dart`, `lib/features/settings/presentation/settings_providers.dart`)**
  - Watch active repeating Fixed `task_series` (`kind == TaskKind.fixed`, active on/after today) joined with active labels, sorted chronologically (midnight-crossing sleep first), computing `"Routine per weekday"` total Fixed minutes via P04's `RecurrenceEngine` + `DayBudget`.
  - Tapping a routine row opens `/task/:seriesId/edit?scope=allTasks` (P05b's Create/Edit Task sheet in `"All tasks"` scope).
  - Support optional `repeat=daily` query param on `/task/new` so `"Add Routine Task"` opens Create Task pre-set to Fixed + Daily repeat.

### 2. Backend: Delete Account Edge Function + RPC + Tests
- `supabase/functions/delete-account/handler.ts`: pure request handler validating CORS, POST, Bearer JWT (`auth.getUser`), `{confirm: 'DELETE'}`, and calling `admin.deleteUser(user.id)`.
- `supabase/functions/delete-account/index.ts`: Supabase Edge Function entrypoint wiring `Deno.serve` + `@supabase/supabase-js`.
- `supabase/functions/delete-account/index_test.ts`: Deno unit tests covering OPTIONS, method guard, missing/invalid JWT (401), missing confirmation (400), successful delete (200), and admin failure (500).
- `supabase/migrations/20261213000003_delete_account_rpc.sql`: `public.delete_my_account(confirmation text)` `SECURITY DEFINER` RPC (restricted to `authenticated`) deleting `auth.users` row so Postgres cascades all six tables.
- `supabase/tests/03_delete_account.test.sql`: pgTAP tests verifying anonymous denial, confirmation check, complete cascade across all 6 tables for User A, and complete preservation of User B.

### 3. Presentation & Routing (`lib/features/settings/presentation/`)
- Routes in `lib/core/router/app_router.dart`:
  - `/settings` -> `SettingsScreen`
  - `/settings/labels` -> `LabelsSettingsScreen`
  - `/settings/routine` -> `RoutineSettingsScreen`
  - `/settings/appearance` -> `AppearanceSettingsScreen`
  - `/settings/delete-account` -> `DeleteAccountScreen`
- Shared widgets in `lib/features/settings/presentation/widgets/`:
  - `settings_section_card.dart`: reusable Figma-adapted section header + bordered 16px card + dividers + icon-badge rows (`>= 44 px` tap target, dark/light tokens).
  - `edit_profile_name_sheet.dart`: edit display name bottom sheet.
  - `label_editor_sheet.dart`: create & edit (rename + recolour) bottom sheet matching Figma `2177:70809` with live preview pill chip and duplicate-name guard.
  - `sign_out_sheet.dart`: confirmation bottom sheet matching Figma `2177:71227`.
  - `notifications_settings_card.dart`: Notifications section in Settings matching Settings visual style (permission status + fix button, Task reminders toggle, Fixed default minutes row opening `TaskReminderPickerSheet`, Morning plan toggle + time picker, Evening todo nudge toggle + time picker, web limitation note via `notificationWebNoteProvider`).
  - `legal_placeholder_dialog.dart`: shared placeholder dialog for Terms of Service & Privacy Policy (`PRODUCT-QUESTION`).
- Wire avatar taps to `/settings` across `HomeScreen`, `CalendarScreen`, `ChartsScreen`, `TodoScreen`, `TaskDumpScreen`, and `PlanBAppShell` (`PlanBNavRail` + `PlanBSideNav`), plus `"Manage"` link in `TaskLabelPickerSheet` to `/settings/labels`.
- Remove temporary `dev_sync_sign_out_button` from `lib/core/widgets/dev_sync_screen.dart`.

### 4. Testing & Verification
- Unit tests (`test/features/settings/domain/settings_models_test.dart`): profile summary, label duplicate validation, routine sorting & weekday Fixed total calculation, theme preference mapping.
- Repository & integration SQLite tests (`test/features/settings/data/settings_repositories_test.dart`):
  - Recolouring a label immediately propagates to `TaskRepository.watchDay` / `watchRange` (Home, Calendar, Charts).
  - Deleting a label clears `label_id` on tasks/series so they keep existing with `label == null` (grey).
  - Updating `display_name` and `theme` persists in local SQLite.
  - Sign-out clears local SQLite and cancels scheduled notifications; signing in as User B shows none of User A's rows or notifications.
- Widget tests (`test/features/settings/presentation/settings_screens_test.dart`):
  - Avatar navigation from tabs -> `/settings`.
  - Profile name edit, Labels create/rename/recolour/delete-confirm + empty state, Routine list + empty state + edit link (`scope=allTasks`), Appearance instant theme switch, Notifications toggles + time pickers + denied/granted permission states + web note, Sign-out sheet + confirm, Delete Account two-step confirmation + error state, 200% text-scale overflow check.
- Golden tests (`test/goldens/p09b_settings_goldens_test.dart`): Light and Dark goldens for Settings, Labels, New/Edit Label sheet, Routine, Appearance, Sign Out sheet, and Delete Account screen.
- Local Supabase test (`supabase db reset && supabase test db`) verifying `03_delete_account.test.sql` + existing 92 pgTAP assertions.
- Formatting, static analysis, full test suite (`fvm flutter test --timeout 120s`), and platform checks (iOS Simulator, Chrome Web Wasm, Android debug APK).
