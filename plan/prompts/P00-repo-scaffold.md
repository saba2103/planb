# P00 · Repo scaffold and CI skeleton
**Phase 0 · Setup.** Run after Saba's one-off setup in the build plan (repo created, context pack copied, MCP servers added).
**Needs:** nothing built yet. **Revamp dependency:** none.

~~~text
You are starting the PlanB Flutter app (Android, iOS and web from one codebase). The repo already contains AGENTS.md, docs/ and plan/ (prompts and tracker). Create the Flutter app in the repo root without overwriting or moving them. Note Flutter ignores /build/; our planning files are in plan/ and must stay tracked by git. Read AGENTS.md, docs/decisions.md and docs/planb-tech-stack.md sections 1, 2, 3, 9 and 10 first. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: an empty but production-shaped Flutter project that builds and runs on Android, iOS and web, with CI checks on every pull request.

Build:
1. Pin Flutter 3.50.3 with FVM (.fvmrc), as decided in docs/decisions.md. Create the app with org id "app.planb" (PRODUCT-QUESTION if you think another bundle id is needed), platforms android, ios, web only.
2. Switch to the standalone `material_ui` package as described in docs/planb-tech-stack.md section 2. Add MaterialUiCompatibilityBridge only if a dependency needs it.
3. Add dependencies (latest stable, check pub.dev): flutter_riverpod, riverpod_annotation, riverpod_generator, go_router, freezed, freezed_annotation, json_serializable, build_runner, google_fonts or bundled Montserrat font files (prefer bundled so web and offline work), very_good_analysis (or flutter_lints with strict rules). Do NOT add Supabase, PowerSync or other feature packages yet.
4. Create the folder layout from AGENTS.md (lib/core/..., lib/features/<feature>/{data,domain,presentation}, supabase/, powersync/) with a README.md in each empty folder saying what goes there.
5. Environment config: env/staging.example.json and env/prod.example.json with placeholder keys (SUPABASE_URL, SUPABASE_ANON_KEY, POWERSYNC_URL, POSTHOG_KEY, SENTRY_DSN, GOOGLE_WEB_CLIENT_ID, GOOGLE_IOS_CLIENT_ID). Real env/*.json files are gitignored. Read them with --dart-define-from-file into a typed `AppConfig`.
6. A placeholder home screen that says "PlanB" in Montserrat, so we can see it run.
7. GitHub Actions workflow `.github/workflows/ci.yml` on pull requests: set up Flutter via FVM version, `dart format --set-exit-if-changed`, `flutter analyze`, `flutter test`, and `flutter build web --wasm`. Cache pub.
8. A Makefile or `tool/` scripts for common commands: codegen (build_runner), run on each platform with the staging env, test.

Out of scope: theme, navigation, backend, auth. Do not design anything.

Acceptance criteria:
- [ ] `flutter run` works on an Android emulator, an iOS simulator and Chrome (`-d chrome --wasm`) and shows the placeholder.
- [ ] No import of package:flutter/material.dart anywhere in lib/.
- [ ] CI workflow passes on a test pull request.
- [ ] env/*.json (real) is gitignored; only *.example.json is committed.
- [ ] plan/runner/reports/P00.json is written and docs/build-log.md has a P00 entry.
~~~
