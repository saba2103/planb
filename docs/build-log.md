# PlanB build log

The coding agent appends one entry per prompt it completes. Newest at the bottom. Saba copies open `PRODUCT-QUESTION`s back to the planning project.

Template:

## P<NN> · <title> · <date>
- Built:
- Files:
- Ran on: Android / iOS / web (say which were actually run)
- Deviations from Figma or docs:
- PRODUCT-QUESTIONs:
- Left for later:

## P00 · Repo scaffold and CI skeleton · 2026-12-12
- Built: Pinned Flutter 3.50.3 with FVM (`.fvmrc`); scaffolded Android, iOS, and web app in repo root (`--org app.planb --project-name planb`); configured standalone `material_ui` (`^1.13.0`, zero `package:flutter/material.dart` imports), `flutter_riverpod` + `riverpod_generator`, `go_router`, `freezed` + `json_serializable`, `very_good_analysis`, and bundled Montserrat static TTF weights (Regular/Medium/SemiBold/Bold + `OFL.txt`); created full `lib/core/`, `lib/features/<feature>/{data,domain,presentation}`, `supabase/{migrations,tests}`, and `powersync/` folder layout with READMEs; added `env/staging.example.json` and `env/prod.example.json` (real `env/*.json` gitignored) plus typed `AppConfig` and `appConfigProvider`; added minimal Montserrat `"PlanB"` placeholder screen with unit and widget tests (5 passing); added `.github/workflows/ci.yml` and `Makefile`.
- Files: `.fvmrc`, `.gitignore`, `.github/workflows/ci.yml`, `Makefile`, `README.md`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `assets/fonts/montserrat/*`, `env/staging.example.json`, `env/prod.example.json`, `lib/main.dart`, `lib/app.dart`, `lib/core/config/app_config.{dart,freezed.dart,g.dart}`, `lib/core/config/app_config_provider.{dart,g.dart}`, `test/app_test.dart`, `test/core/config/app_config_test.dart`, `android/`, `ios/`, `web/`, and 39 folder `README.md` files under `lib/core/`, `lib/features/`, `supabase/`, `powersync/`.
- Ran on: iOS Simulator (`iPhone 18 Pro`, iOS 27.2, Impeller Metal) and Chrome (`flutter run -d chrome --wasm` + `flutter build web --wasm`). Android verified via `flutter build apk --debug` (no Android emulator/AVD installed on host).
- Deviations from Figma or docs: Android verified via debug APK build only because no AVD/emulator is installed on the host; disabled `public_member_api_docs` and `unnecessary_type_name_in_constructor` in `analysis_options.yaml` for compatibility with Freezed factories; skipped OS-specific PNG goldens for the undesigned P00 placeholder screen.
- PRODUCT-QUESTIONs: Confirm final bundle ID / Android applicationId (`app.planb.planb` vs e.g. `app.planb.planner`) before store/OAuth setup (non-blocking).
- Left for later: Verify `.github/workflows/ci.yml` on a real GitHub pull request once pushed; install an Android AVD to run live emulator tests; theme/tokens, routing, backend, and auth (P01+).
