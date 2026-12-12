# P10b · Analytics, hardening and release pipeline (Android, iOS, web)
**Phase 10 · Responsive, polish, release.** **Needs:** P10a, Saba's Apple Developer and Google Play accounts, Codemagic and Cloudflare accounts, production Supabase and PowerSync projects. **Revamp dependency:** none.

~~~text
Read AGENTS.md, docs/decisions.md and docs/planb-tech-stack.md sections 8 (Analytics), 9 and 10. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: PlanB can be shipped to the App Store, Google Play and the web from tagged releases, with analytics and crash reporting, and with end-to-end tests guarding the main flows.

Build:
1. PostHog: init from env, identify by Supabase user id only, events from earlier prompts plus app_opened, onboarding_step, chart_viewed, settings_changed. Never titles or free text. Respect a "Share usage data" toggle in Settings (default on, PRODUCT-QUESTION on default).
2. Sentry: release and environment tags, source maps for web, dSYMs for iOS, obfuscation symbols for Android.
3. integration_test flows run in CI before each release: sign in (test account), onboarding, create a timed Fixed task, create a repeating task and edit "this and following", add and tick a todo, dump a task and convert it, offline create then sync.
4. Web deploy: GitHub Actions builds `flutter build web --wasm --release` and deploys to Cloudflare Pages; preview URL per pull request (comment the link on the PR), staging on merge to main, production on a version tag. Configure headers needed for Wasm and PowerSync web (COOP/COEP if required by the current PowerSync web docs).
5. Codemagic (codemagic.yaml): on merge to main build Android (AAB) and iOS (IPA) with staging env and ship to Play internal testing and TestFlight; on a version tag build with prod env for store submission. App icons, splash screens, app names, bundle ids, permission strings (microphone, speech, notifications), privacy manifest for iOS (PrivacyInfo.xcprivacy) and Play data-safety notes in docs/store/.
6. Production: migrations applied to production Supabase only from a version tag; nightly backup workflow pointed at production.
7. Release checklist in docs/release.md: versioning, store screenshots sizes, what Saba must click in App Store Connect and Play Console.

Acceptance criteria:
- [ ] A test tag produces: a TestFlight build, a Play internal testing build, and a production web deploy, without manual steps except store review.
- [ ] Integration tests pass on an Android emulator, an iOS simulator and Chrome in CI.
- [ ] PostHog shows events from all three platforms with no titles in any property (spot-check).
- [ ] Sentry receives a test crash from each platform with readable stack traces.
- [ ] plan/runner/reports/P10b.json is written and docs/build-log.md has a P10b entry.
~~~
