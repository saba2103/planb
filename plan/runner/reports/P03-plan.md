# P03 · Sign in (Google + Apple) and offline sync with PowerSync — Implementation Plan

## Objective
Implement Google and Apple sign-in (Android, iOS, web), PowerSync offline-first local SQLite storage and Supabase sync (including Flutter web worker/OPFS setup), the 6-table repository layer, auth-aware `go_router` redirects, subtle TitleBar sync status indicator, temporary debug-only `/dev/sync` screen, and Sentry crash reporting initialization.

## Constraints & Environment Notes
- Flutter 3.50.3 (FVM), standalone `package:material_ui` (zero `package:flutter/material.dart` imports).
- Deferred decision D01: keep placeholder bundle/application ID `app.planb.planb`.
- Production/staging keys (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `POWERSYNC_URL`, `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID`, `SENTRY_DSN`) are not yet provisioned; test against local Supabase (`supabase start`) and placeholders read from gitignored `env/staging.json`, while keeping code fully ready for real keys.
- Preserve all existing P00, P01 (including 36 Light/Dark goldens), and P02 tests.

## Implementation Steps

### 1. Dependencies, Web Worker & Platform Setup
- Add `supabase_flutter`, `powersync`, `google_sign_in`, `sign_in_with_apple`, `crypto`, `uuid`, `path_provider`, `path`, and `sentry_flutter` to `pubspec.yaml`.
- Run `fvm dart run powersync:setup_web` to install PowerSync's matching `sqlite3.wasm` and web worker scripts under `web/`.
- Configure deep links for OAuth callbacks:
  - Android: `app.planb.planb://login-callback` intent-filter + `INTERNET` permission in `android/app/src/main/AndroidManifest.xml`.
  - iOS: `CFBundleURLTypes` with `app.planb.planb` scheme in `ios/Runner/Info.plist`.
- Start local Supabase (`supabase start`) and populate gitignored `env/staging.json` with local Supabase URL/anon key and placeholders for PowerSync/Google/Sentry.

### 2. Core Infrastructure: Clock, UUID Generator, Sentry Bootstrap
- `lib/core/time/clock.dart`: pure Dart `Clock` interface (`SystemClock`, `FixedClock`) + `clockProvider`.
- `lib/core/db/id_generator.dart`: pure Dart `IdGenerator` interface (`UuidV4Generator`) + `idGeneratorProvider`.
- `lib/core/monitoring/sentry_bootstrap.dart`: initializes `SentryFlutter` when `AppConfig.sentryDsn` is a real DSN (`sendDefaultPii = false`), with a `reportError` helper and clean fallback when using placeholder/empty DSNs.
- Update `lib/main.dart` to initialize Supabase (when `SUPABASE_URL` & `SUPABASE_ANON_KEY` are valid) and Sentry before `runApp`.

### 3. PowerSync Schema, Connector, Database Lifecycle & Sync Status
- `lib/core/db/powersync_schema.dart`: PowerSync `Schema` mirroring all 6 tables (`profiles`, `labels`, `task_series`, `tasks`, `todos`, `dump_tasks`) with matching columns and indexes.
- `lib/core/db/supabase_connector.dart`: `SupabaseConnector extends PowerSyncBackendConnector`:
  - `fetchCredentials()` reads the active Supabase session JWT + `POWERSYNC_URL` (returns `null` when signed out or when `POWERSYNC_URL` is a placeholder).
  - `uploadData()` applies PowerSync CRUD batches to Supabase via an injectable `SupabaseCrudTransport` (enabling thorough unit tests): `put` -> upsert, `patch` -> update, `delete` -> soft delete (`deleted_at`), automatically converting SQLite `0`/`1` integers on boolean columns (`onboarding_done`, `notify_morning_enabled`, `notify_evening_enabled`, `is_cancelled`) to Dart `bool` for Postgres, completing fatal Postgres constraint errors (`22xxx`/`23xxx`/`42501`) with Sentry reporting and rethrowing transient/network errors for automatic PowerSync retry.
- `lib/core/db/planb_database.dart` & `lib/core/db/database_provider.dart`:
  - Manages `PowerSyncDatabase` opening on native (`getApplicationSupportDirectory()/planb.db`) and web (`planb.db` with OPFS/IndexedDB worker), connects after sign-in when `POWERSYNC_URL` is configured, and calls `disconnectAndClear()` on sign-out or user switch so no previous user's rows ever persist locally.
- `lib/core/db/sync_status.dart`: pure Dart `SyncIndicatorState` (`connected`, `syncing`, `offline`, `error`) + `SyncStatusSnapshot`, mapped from PowerSync `SyncStatus`, exposed via `syncStatusProvider` and `titleBarSyncStatusProvider`.

### 4. Repository Layer (6 Tables)
One repository per table in its feature's `data/` directory, reading via PowerSync `watch(...)` streams and writing to local SQLite with device-generated UUIDs, injected `Clock` `updated_at`, and soft deletes only:
- `lib/features/settings/data/profile_repository.dart` (`profiles`)
- `lib/features/settings/data/label_repository.dart` (`labels`)
- `lib/features/tasks/data/task_series_repository.dart` (`task_series`)
- `lib/features/tasks/data/task_repository.dart` (`tasks`)
- `lib/features/todo/data/todo_repository.dart` (`todos`)
- `lib/features/task_dump/data/dump_task_repository.dart` (`dump_tasks`)
Expose all six repositories and key reactive providers (`currentProfileProvider`, `labelsStreamProvider`) via Riverpod `@riverpod` codegen.

### 5. Auth Feature (`lib/features/auth/`)
- Pure Dart domain models: `AuthUser`, `AuthResult` (`AuthSuccess`, `AuthCancelled`, `AuthRedirectInitiated`, `AuthFailure`), `AuthRouteState`.
- `SupabaseAuthRepository`:
  - Google: native `google_sign_in` v7 (`initialize` -> `authenticate` -> `authorizationClient`) passing ID token & access token to `supabase.auth.signInWithIdToken` on Android/iOS; `supabase.auth.signInWithOAuth(OAuthProvider.google)` on web.
  - Apple: native `sign_in_with_apple` with SHA-256 nonce + `supabase.auth.signInWithIdToken` on iOS; `supabase.auth.signInWithOAuth(OAuthProvider.apple)` on web and Android.
  - Cancelled sign-ins return `AuthCancelled` (silent return, no error dialog). Errors map to calm messages.
  - Sign-out clears PowerSync local DB (`disconnectAndClear`), signs out Supabase, and signs out native Google session.
  - Debug-only local email/password sign-in helper for `/dev/sync` testing against local Supabase.
- `AuthScreen` (`lib/features/auth/presentation/auth_screen.dart`):
  - Adapted from Figma nodes `2157:50965`, `2157:50981`, `2157:50997`, `2178:70704`, `2178:70752`.
  - Swipeable 3-slide carousel (brand visual card, "Plan B", 3 taglines, interactive pill dots).
  - "Continue with Apple" (iOS, web, Android) + "Continue with Google" (all platforms) buttons with >= 44px tap targets and clean brand icons.
  - Terms / Privacy Policy note with placeholder links (`// PRODUCT-QUESTION:`).
  - Calm inline error banner (hidden on cancel), Light & Dark support, responsive tablet/desktop centering, safe at 200% text scale.

### 6. Router Redirect, Onboarding Placeholder, TitleBar Sync Dot & `/dev/sync`
- `lib/features/onboarding/presentation/onboarding_placeholder_screen.dart`: placeholder `/onboarding` screen allowing completion (`onboarding_done = true`) and sign-out.
- `lib/core/router/app_router.dart`: add `/auth`, `/onboarding`, and debug-only `/dev/sync` routes; wire `appRouterProvider` redirect (`signedOut -> /auth`, `signedIn && !onboardingDone -> /onboarding`, else `/home`) with pure testable `computeAuthRedirect`. Keep `createAppRouter()` backwards-compatible for isolated P01 shell/golden tests.
- `lib/core/widgets/planb_avatar.dart` & `lib/core/widgets/planb_title_bar.dart`: add subtle bottom-right sync status dot on the TitleBar avatar when signed in (`// PRODUCT-QUESTION:` on exact look); tapping avatar in debug builds pushes `/dev/sync`.
- `lib/core/widgets/dev_sync_screen.dart`: temporary debug-only screen at `/dev/sync` displaying auth state, local dev sign-in (when signed out) or sign-out button, live sync status details, and live labels list with add (name + palette colour picker) and soft-delete actions backed by PowerSync SQLite.

### 7. Tests, Cross-Platform Verification & Reporting
- Unit tests:
  - `SupabaseConnector` (credentials, upsert/patch/soft-delete, SQLite bool conversion, fatal vs transient error handling)
  - All 6 repositories against a real SQLite PowerSync database (create, watch stream updates, update, soft delete, sign-out clear / user isolation)
  - `AuthController` (Google/Apple success, cancel returns cleanly without error, calm failure message, sign-out clears DB)
  - `computeAuthRedirect` (signed out, onboarding pending, onboarding done, dev routes)
  - `SyncStatusSnapshot` mapping (connected, syncing, offline, error)
- Widget & golden tests:
  - `AuthScreen` (3 slides, Apple + Google buttons, cancel vs error banner, Terms/Privacy placeholder, 200% text scale, Light & Dark goldens at 390/834/1440)
  - `DevSyncScreen` (empty, labels populated, add/delete, offline/error sync states)
  - `PlanBTitleBar` / `PlanBAvatar` sync status dot states
  - Local Supabase end-to-end persistence & upload test (against `supabase start`)
- Cross-platform verification:
  - `fvm dart format`, `fvm flutter analyze` (0 warnings), `fvm flutter test`
  - Run on Chrome (`flutter run -d chrome --wasm` + `flutter build web --wasm`), iOS Simulator (`iPhone 18 Pro`), and Android debug APK build (`flutter build apk --debug`, checking if any AVD is installed).
- Write `plan/runner/reports/P03.json`, append to `docs/build-log.md`, and make final commit.
