# P00 · Repo scaffold and CI skeleton — Implementation Plan

## Goal
Create a clean, production-shaped Flutter 3.50.3 project in the repo root (Android, iOS, web) without disturbing `AGENTS.md`, `docs/`, or `plan/`, configured with standalone `material_ui`, Riverpod 3, GoRouter, Freezed, bundled Montserrat fonts, typed `AppConfig`, folder layout, CI workflow, and helper scripts.

## Steps

1. **Pin Flutter 3.50.3 with FVM & scaffold Flutter project**
   - Configure `.fvmrc` pinning Flutter `3.50.3` (`fvm use 3.50.3`).
   - Run `flutter create . --project-name planb --org app.planb --platforms android,ios,web`.
   - Ensure `AGENTS.md`, `docs/`, and `plan/` remain untouched and tracked.
   - Update `.gitignore` so `.fvm/`, `env/*.json` (except `!env/*.example.json`), and standard Flutter build artifacts are ignored while `plan/` remains tracked.
   - Record a non-blocking `PRODUCT-QUESTION` regarding the final bundle ID / Android applicationId (`app.planb.planb` vs e.g. `app.planb.planner`).

2. **Configure dependencies, standalone `material_ui`, lints, and bundled Montserrat fonts**
   - Add runtime dependencies: `material_ui`, `flutter_riverpod`, `riverpod_annotation`, `go_router`, `freezed_annotation`, `json_annotation`.
   - Add dev dependencies: `build_runner`, `riverpod_generator`, `freezed`, `json_serializable`, `very_good_analysis`.
   - Do NOT add Supabase, PowerSync, or other feature packages yet.
   - Configure `analysis_options.yaml` using `package:very_good_analysis/analysis_options.yaml` (excluding generated `*.g.dart` and `*.freezed.dart` files and disabling `public_member_api_docs` for application code).
   - Bundle Montserrat static TTF weights (`Regular`, `Medium`, `SemiBold`, `Bold`) + `OFL.txt` under `assets/fonts/montserrat/` and register the `Montserrat` font family in `pubspec.yaml` so web and offline builds work without network font fetches.

3. **Create folder layout & READMEs**
   - Create `lib/core/{config,theme,time,recurrence,db,widgets,analytics}/`.
   - Create `lib/features/<feature>/{data,domain,presentation}/` for `auth`, `onboarding`, `home`, `calendar`, `tasks`, `todo`, `task_dump`, `charts`, `settings`, and `notifications`.
   - Create `supabase/{migrations,tests}/` and `powersync/`.
   - Add a concise `README.md` in every empty directory describing its purpose so the structure is documented and tracked by git.

4. **Environment config & typed `AppConfig`**
   - Add `env/staging.example.json` and `env/prod.example.json` with placeholder values for `APP_ENV`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `POWERSYNC_URL`, `POSTHOG_KEY`, `SENTRY_DSN`, `GOOGLE_WEB_CLIENT_ID`, and `GOOGLE_IOS_CLIENT_ID`.
   - Implement `AppConfig` (Freezed immutable model in `lib/core/config/app_config.dart`) with `AppConfig.fromEnvironment()` reading `--dart-define-from-file` keys via `const String.fromEnvironment(...)`.
   - Expose `appConfigProvider` via `@riverpod` in `lib/core/config/app_config_provider.dart` to verify both `freezed` and `riverpod_generator` codegen work cleanly.

5. **Minimal placeholder home screen**
   - Implement `lib/app.dart` and `lib/main.dart` using `package:material_ui/material_ui.dart` and `ProviderScope`.
   - Render a minimal placeholder home screen displaying `"PlanB"` in `Montserrat` (no theme, navigation, backend, or auth design yet).
   - Confirm zero imports of `package:flutter/material.dart` anywhere in `lib/`.

6. **CI workflow & Makefile**
   - Create `.github/workflows/ci.yml` triggered on `pull_request` (and `workflow_dispatch`):
     - `actions/checkout@v4`
     - `subosito/flutter-action@v2` with `flutter-version-file: .fvmrc` and `cache: true`
     - `flutter pub get`
     - `dart format --output=none --set-exit-if-changed lib test`
     - `flutter analyze`
     - `flutter test`
     - `flutter build web --wasm --dart-define-from-file=env/staging.example.json`
   - Create `Makefile` with common developer targets (`get`, `codegen`, `codegen-watch`, `format`, `format-check`, `analyze`, `test`, `check`, `run-android`, `run-ios`, `run-web`, `build-web`).

7. **Tests & multi-platform verification**
   - Unit tests for `AppConfig` (`test/core/config/app_config_test.dart`).
   - Widget tests for `PlanBApp` / placeholder screen (`test/app_test.dart`) covering normal render, Montserrat font, light/dark brightness, and 200% text scaling.
   - Run `build_runner`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, and `flutter build web --wasm`.
   - Verify live run on available platforms: Chrome (`flutter run -d chrome --wasm`), iOS Simulator (`flutter run -d <simulator-id>`), and Android (`flutter build apk --debug` — note: host has Android SDK 36/37 and Java 21, no Android AVD image/emulator currently installed).

8. **Reporting & commits**
   - Commit in small logical steps with messages prefixed `P00:`.
   - Write `plan/runner/reports/P00.json` and append the P00 entry to `docs/build-log.md`.
   - Make a final commit on `p00-repo-scaffold` without merging, pushing, or switching branches.
