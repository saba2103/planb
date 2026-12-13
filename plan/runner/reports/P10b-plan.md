# P10b Implementation Plan — Analytics, Hardening, and Release Pipeline

**Branch:** `p10b-release`  
**Task:** `plan/prompts/P10b-release.md`  
**Deferred Decisions Applied:**
- **D10:** Placeholder Terms & Privacy URLs remain in place; **"Share usage data"** toggle in Settings defaults to **OFF** (`false`) until decided (marked `// PRODUCT-QUESTION:` in code and listed in `P10b.json` and `docs/build-log.md`).

---

## 1. PostHog Analytics & Privacy Consent (`lib/core/analytics/`, Settings, Onboarding, Charts, App Lifecycle)
- Add `posthog_flutter` and `shared_preferences` to `pubspec.yaml` (both listed in `docs/planb-tech-stack.md` §1).
- Extend `AppConfig` (`lib/core/config/app_config.dart`) and `env/{staging,prod}.example.json` with optional `POSTHOG_HOST` (default `https://us.i.posthog.com`), `APP_VERSION` (default `1.0.0`), `APP_BUILD_NUMBER` (default `1`), `SENTRY_RELEASE` (computed default `planb@<version>+<build>`), and `hasPosthogKey` helper. Keep full backward compatibility with existing `env/*.json` files.
- Disable native PostHog auto-init (`com.posthog.posthog.AUTO_INIT = false`) in `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`, and configure PostHog JS loader / initialization cleanly for Web Wasm so PostHog never captures data before env check + user opt-in.
- Implement pure-Dart privacy guard (`sanitizeAnalyticsProperties` + `isAllowedAnalyticsPropertyKey`) inside `lib/core/analytics/planb_analytics.dart` that rejects/strips any forbidden free-text/PII keys (`title`, `name`, `display_name`, `label_name`, `email`, `text`, `transcript`, `body`, `notes`, `description`, `phone`, `address`) and long free-text strings.
- Extend `PlanBAnalytics` with:
  - Lifecycle/identity methods: `identify(String userId)` (Supabase user ID ONLY — never email or name), `reset()`, `setEnabled(bool enabled)`.
  - New typed helpers (in addition to all existing task/todo/dump/onboarding_completed helpers):
    - `trackAppOpened({required String platform, required String environment, required bool isSignedIn})` -> `app_opened`
    - `trackOnboardingStep({required String stepName, required int stepIndex, required String action})` -> `onboarding_step`
    - `trackChartViewed({required String rangeKind, required String subView, required bool isEmpty})` -> `chart_viewed`
    - `trackSettingsChanged({required String settingKey, String? value})` -> `settings_changed`
- Implement `AnalyticsConsentStore` (`SharedPreferencesAsync` implementation + in-memory test implementation) with default `kDefaultShareUsageData = false` (D10) and Riverpod `analyticsConsentControllerProvider` (`keepAlive: true`).
- Implement `PostHogPlanBAnalytics` wrapping `posthog_flutter` behind a thin `PostHogClientAdapter` interface so all init/identify/reset/optIn/optOut/capture flows are 100% unit-testable without native channels.
- Add `AnalyticsLifecycleCoordinator` (`keepAlive: true`) hooked into `PlanBApp`:
  - Syncs `PostHogPlanBAnalytics` enabled state with `analyticsConsentControllerProvider`.
  - Identifies user by Supabase `user.id` only on sign-in, calls `reset()` on sign-out / account deletion, and syncs `SentryUser(id: user.id)` / clears on sign-out.
  - Emits `app_opened` once on startup (and on foreground resume after backgrounding).
- Emit the new events from features (zero titles/free text):
  - `onboarding_step` in `OnboardingController` (`viewed`, `continued`, `skipped`).
  - `chart_viewed` in `ChartsScreen` / `ChartsFilterController` when Charts tab/range/sub-view is viewed.
  - `settings_changed` in `SettingsActionsController`, `NotificationSettingsController`, and `AnalyticsConsentController` (theme, notifications, display_name updated [no text], label CRUD [no label name], share_usage_data).
- Add **"Share usage data"** toggle (`PlanBToggle`) in `SettingsScreen` (both Phone and Tablet/Desktop layouts, under Privacy / About section) with calm privacy copy explaining that titles and personal text are never shared. Update affected Settings goldens cleanly.

## 2. Sentry Hardening & Symbol/Source-Map Uploads
- Upgrade `lib/core/monitoring/sentry_bootstrap.dart`:
  - Set `options.release = config.sentryRelease`, `options.dist = config.buildNumber`, `options.environment = config.environment`, `options.sendDefaultPii = false`.
  - Add `beforeSend` scrubber (`scrubSentryEvent`) removing any accidental PII/title keys from extras/contexts/breadcrumbs.
  - Add `syncSentryUser(String? userId)` setting `SentryUser(id: userId)` only (no email/name/IP) or clearing on sign-out.
  - Add `triggerSentryTestCrash()` (invocable from debug-only `/dev/sync` screen) so Saba can verify readable stack traces on Android, iOS, and Web.
- Add `sentry_dart_plugin` dev_dependency and `sentry:` configuration in `pubspec.yaml` (reading `SENTRY_ORG`, `SENTRY_PROJECT`, `SENTRY_AUTH_TOKEN` from CI env vars, never committed) for:
  - Web source maps (`--source-maps`)
  - iOS dSYMs + Dart split debug symbols (`--obfuscate --split-debug-info`)
  - Android R8 ProGuard mapping + Dart split debug symbols (`--obfuscate --split-debug-info`)
- Add `android/app/proguard-rules.pro` and configure release signing (`key.properties` / Codemagic env vars with safe local fallback) + R8 minification in `android/app/build.gradle.kts`.

## 3. End-to-End Integration Tests (`integration_test/` + CI)
- Add `integration_test` (Flutter SDK) to `dev_dependencies` and `test_driver/integration_test.dart` for `flutter drive` on Chrome.
- Build `integration_test/test_harness.dart` and `integration_test/app_flows_test.dart` running the full `PlanBApp` + real `GoRouter` + real local SQLite `PowerSyncDatabase` + real repositories + recording analytics sink:
  1. Sign in (test account — deterministic fake auth harness by default, with optional live Supabase email/password override via `--dart-define`)
  2. Onboarding (8 steps -> Home with pre-filled Sleep + Routine tasks)
  3. Create a timed Fixed task -> visible on Home & Calendar, day budget updated
  4. Create a repeating task and edit `"This and following tasks"` -> prior occurrence unchanged, target + future occurrences updated
  5. Add and tick a todo -> marked done, 24h Home budget unchanged
  6. Dump a task and convert it -> dump task moves to Cleared, task added to schedule
  7. Offline create then sync -> task saved locally while disconnected, queued in `ps_crud`, uploaded cleanly when connection resumes
  8. Privacy assertion: verify analytics events fired (`app_opened`, `onboarding_step`, `onboarding_completed`, `task_created`, `task_edited`, `todo_created`, `todo_toggled`, `dump_created`, `dump_converted`, `chart_viewed`, `settings_changed`) with **zero** task/todo/dump titles in any property.
- Add `.github/workflows/integration-tests.yml` running the suite on Chrome, Android emulator, and iOS simulator before each release (`push` tags `v*`, PRs labelled/manual dispatch, and `main`).

## 4. Web Deploy & Headers (`web/_headers`, `.github/workflows/web-deploy.yml`)
- Add `web/_headers` configured for Cloudflare Pages with Wasm multi-threading (`skwasm`) + PowerSync web OPFS support:
  - `Cross-Origin-Opener-Policy: same-origin`
  - `Cross-Origin-Embedder-Policy: credentialless`
  - Security & `Permissions-Policy: microphone=(self)` headers
  - Appropriate cache control for immutable assets vs `index.html` / `flutter_bootstrap.js` / `manifest.json`.
- Add `.github/workflows/web-deploy.yml`:
  - Pull requests: builds `flutter build web --wasm --release --source-maps`, deploys preview to Cloudflare Pages, and posts/updates a PR comment with the preview URL.
  - Merge to `main`: builds with staging env, deploys to Cloudflare Pages staging, uploads Sentry web source maps.
  - Version tag `v*`: builds with prod env, deploys to Cloudflare Pages production, uploads Sentry web source maps with release tag.

## 5. Codemagic, Store Metadata, App Icons, Splash Screens, Privacy Manifest
- Generate crisp Brand Blue (`#002DFF`) PlanB app icons for all iOS `AppIcon.appiconset` sizes (opaque PNGs, no alpha) and Android `mipmap-*` + `mipmap-anydpi-v26` adaptive icons via reproducible script `tool/generate_app_icons.py`.
- Configure branded Light + Dark splash screens for Android (`drawable/launch_background.xml`, `drawable-night/launch_background.xml`, `values-v31/styles.xml`, `values-night-v31/styles.xml`) and iOS (`LaunchImage.imageset`, adaptive `LaunchScreen.storyboard`).
- Verify app names (`PlanB`), bundle IDs (`app.planb.planb`), and permission strings (microphone, speech recognition, notifications, `ITSAppUsesNonExemptEncryption = false`).
- Add `ios/Runner/PrivacyInfo.xcprivacy` and wire it into `ios/Runner.xcodeproj/project.pbxproj` so Xcode bundles it in `Runner.app`.
- Create `codemagic.yaml` (Flutter `3.50.3`) with staging workflows on `main` (Play internal testing + TestFlight) and production release workflows on `v*` tags (AAB + IPA + Sentry symbols/dSYMs).
- Create `docs/store/play-data-safety.md` and `docs/store/app-store-privacy.md`.

## 6. Production Supabase Migrations & Nightly Backup
- Update `.github/workflows/db-deploy.yml` to keep staging migrations on `main` AND add production migrations + `delete-account` Edge Function deployment triggered **strictly** on version tags `v*` (protected by `production` environment).
- Update `.github/workflows/db-backup.yml` so scheduled nightly backups (02:00 IST) target **production** (`PROD_PROJECT_REF` + `PROD_DB_PASSWORD`) and `workflow_dispatch` supports choosing `prod` or `staging`.

## 7. Release Checklist & Verification (`docs/release.md`, tests, builds, report)
- Write `docs/release.md` covering versioning, secrets/accounts setup, automated tag release flow, exact App Store & Play Store screenshot dimensions, store review clicks, and post-release PostHog/Sentry spot-checks.
- Add unit tests for analytics privacy sanitizer, consent persistence, PostHog adapter, Sentry scrubber/release config, and widget tests for the Settings "Share usage data" toggle + updated goldens.
- Run `dart format`, `fvm flutter analyze`, `fvm flutter test --timeout 120s`, live integration test on iOS Simulator and Chrome (`--wasm`), and Android release/debug APK/AAB build verification.
- Write `plan/runner/reports/P10b.json`, append to `docs/build-log.md`, and make final commit.
