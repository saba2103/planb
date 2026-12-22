# PlanB · Release Runbook & Store Checklist

PlanB ships to **iOS (App Store / TestFlight)**, **Android (Google Play)**, and **Web (Cloudflare Pages, Wasm PWA)** from a single Flutter **3.50.3** codebase.

---

## 1. One-Time Account & Secrets Setup

Before cutting the first tagged release, provision the external accounts and configure secrets:

### A. Supabase & PowerSync (Staging + Production)
1. Create two Supabase projects: **planb-staging** and **planb-prod** (free tier).
2. Enable **Google** and **Apple** OAuth providers in both Supabase Auth dashboards; add redirect URLs:
   - Mobile deep link: `club.planbapp.saba://login-callback`
   - Web staging URL & Web production URL (from Cloudflare Pages)
3. Create two PowerSync Cloud instances pointing at each Supabase project's Postgres database (`powersync` publication) and deploy [`powersync/sync-config.yaml`](../powersync/sync-config.yaml) to each.
4. Set `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY` in the Supabase Edge Function environment for `delete-account` (automatic on Supabase hosted projects).

### B. PostHog & Sentry
1. Create PostHog projects (or environments) for **staging** and **prod**; copy `POSTHOG_KEY` (`phc_...`) and `POSTHOG_HOST` (`https://us.i.posthog.com` or `https://eu.i.posthog.com`).
2. Create a Sentry Flutter project; copy `SENTRY_DSN`, `SENTRY_ORG`, `SENTRY_PROJECT`, and create an auth token (`project:releases`, `project:write`) -> `SENTRY_AUTH_TOKEN`.

### C. GitHub Actions Secrets & Environments
Create GitHub Environments **`staging`** and **`production`** (optionally add yourself as a required reviewer on `production`).

| Secret / Variable | Scope | Purpose |
|---|---|---|
| `STAGING_ENV_JSON` | Repo / `staging` | Full JSON matching `env/staging.example.json` |
| `PROD_ENV_JSON` | `production` | Full JSON matching `env/prod.example.json` |
| `CLOUDFLARE_API_TOKEN` | Repo | Cloudflare Pages deploy token (`Pages:Edit`) |
| `CLOUDFLARE_ACCOUNT_ID` | Repo | Cloudflare Account ID |
| `CLOUDFLARE_PAGES_PROJECT` (Variable) | Repo | Defaults to `planb-web` |
| `SUPABASE_ACCESS_TOKEN` | Repo | Supabase CLI personal access token |
| `STAGING_PROJECT_REF` | Repo / `staging` | Staging Supabase project ref |
| `SUPABASE_DB_PASSWORD` | Repo / `staging` | Staging Postgres password |
| `PROD_PROJECT_REF` | `production` | Production Supabase project ref |
| `PROD_DB_PASSWORD` | `production` | Production Postgres password |
| `SENTRY_AUTH_TOKEN` | Repo | Sentry CLI upload token (source maps) |
| `SENTRY_ORG` | Repo | Sentry organization slug |
| `SENTRY_PROJECT` | Repo | Sentry project slug |

### D. Cloudflare Pages (`planb-web`)
1. Create a Direct Upload Cloudflare Pages project named `planb-web` (or set repo variable `CLOUDFLARE_PAGES_PROJECT`).
2. Connect your custom production domain (e.g. `app.planb.app`) and staging subdomain.
3. Headers in [`web/_headers`](../web/_headers) (`COOP: same-origin`, `COEP: credentialless`, `Permissions-Policy: microphone=(self)`) are automatically deployed with `build/web`.

### E. Codemagic (`codemagic.yaml`)
1. Connect the GitHub repo to Codemagic and enable `codemagic.yaml`.
2. Add **App Store Connect API Key** integration named `planb_asc_api_key` (Apple Developer Program -> App Store Connect -> Users & Access -> Integrations).
3. Upload Android upload keystore as **`planb_android_keystore`**.
4. Create environment variable groups:
   - `planb_staging_env`: `STAGING_ENV_JSON`
   - `planb_prod_env`: `PROD_ENV_JSON`
   - `planb_sentry`: `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT`
   - `planb_play_store`: `GCLOUD_SERVICE_ACCOUNT_CREDENTIALS` (Google Play API service account JSON with Release Manager role)

---

## 2. Versioning Policy

PlanB follows **Semantic Versioning + monotonically increasing build number** in `pubspec.yaml`:

```yaml
version: 1.0.0+1
```

- `MAJOR.MINOR.PATCH` (`1.0.0`) matches the git release tag **`v1.0.0`** (i.e. `v<MAJOR>.<MINOR>.<PATCH>`).
- `+BUILD` (`+1`) increments on every store upload (Codemagic uses `$BUILD_NUMBER` automatically so TestFlight & Play Console never collide on duplicate version codes).
- Sentry releases are tagged `planb@<version>+<build>` across Android, iOS, and Web.

---

## 3. Automated Pipeline Behavior

| Git Event | GitHub Actions | Codemagic |
|---|---|---|
| **Pull Request** | `ci.yml` (format, analyze, unit/widget/golden tests, Wasm build) + `db-ci.yml` (pgTAP RLS tests) + `web-deploy.yml` (Cloudflare preview URL commented on PR) | — |
| **Merge to `main`** | `db-deploy.yml` (staging migrations + `delete-account` function) + `web-deploy.yml` (staging web + Sentry web source maps) + `integration-tests.yml` (Chrome, Android emulator, iOS simulator) | `staging-android` (Play internal track + Sentry symbols) + `staging-ios` (TestFlight + Sentry dSYMs) |
| **Push Tag `v*.*.*`** | `integration-tests.yml` (Android, iOS, Chrome) + `db-deploy.yml` (pgTAP gate -> **production** migrations + Edge Function) + `web-deploy.yml` (**production** Cloudflare Pages + Sentry web source maps) | `release-android` (**prod** AAB -> Play internal track + Sentry symbols) + `release-ios` (**prod** IPA -> App Store Connect / TestFlight + Sentry dSYMs) |
| **Nightly 02:00 IST** | `db-backup.yml` (dumps **production** roles/schema/data, gzips, verifies, stores 30-day private artifact) | — |

---

## 4. Cutting a Release (Step by Step)

1. Verify `main` is green across `ci.yml`, `db-ci.yml`, and `integration-tests.yml`.
2. Verify deferred decision **D10** before public launch:
   - Replace Terms of Service & Privacy Policy placeholder dialogs (`lib/features/settings/presentation/widgets/legal_placeholder_dialog.dart`) with final hosted URLs.
   - Confirm final default for `kDefaultShareUsageData` (`lib/core/analytics/planb_analytics.dart`, currently `false` per D10).
3. Bump `version:` in `pubspec.yaml` (e.g. `1.0.0+1`), commit to `main`, and push.
4. Create and push the matching release tag:
   ```bash
   git tag -a v1.0.0 -m "Release v1.0.0"
   git push origin v1.0.0
   ```
5. Watch the automated jobs finish:
   - GitHub Actions -> **Integration Tests** (Chrome, Android, iOS all green)
   - GitHub Actions -> **DB Deploy** (`verify-before-prod` + `deploy-production`)
   - GitHub Actions -> **Web Deploy** (Cloudflare Pages production live)
   - Codemagic -> **`release-android`** (Play internal track) & **`release-ios`** (TestFlight)

---

## 5. Pre-Submission Spot-Checks (Required Before Clicking Submit)

Run these checks on the tagged staging/prod candidate across **Android, iOS, and Web**:

1. **Web headers check:**
   ```bash
   curl -I https://<your-prod-web-domain>/
   ```
   Confirm `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: credentialless` are present and PowerSync syncs offline changes cleanly in Chrome, Safari, and Edge.
2. **PostHog spot-check (Android, iOS, Web):**
   - Enable **Profile & Settings -> Share usage data** on each platform.
   - Create a task (`"Spot Check Secret Title"`), add a todo, add a dump task, view Charts, and toggle a setting.
   - Open PostHog -> **Activity / Events** -> verify events arrive from all 3 platforms (`app_opened`, `task_created`, `todo_created`, `dump_created`, `chart_viewed`, `settings_changed`), user `distinct_id` is the Supabase UUID only, and **zero titles or emails appear in any property**.
3. **Sentry spot-check (Android, iOS, Web):**
   - Trigger a synthetic test crash/error from each platform (via `/dev/sync` -> **Send Sentry Test Error** on a staging build, or temporary check).
   - Open Sentry -> **Issues** -> confirm readable, symbolicated Dart stack traces (not obfuscated `a.b()` or raw Wasm/JS offsets) with `release: planb@<version>+<build>` and `environment` tags, and zero PII/titles.

---

## 6. Store Assets & Screenshot Sizes

### App Store Connect (iOS & iPadOS)
Capture Light Mode (+ optional Dark Mode) screenshots in PNG/JPEG (no transparency):

| Device Class | Required Resolution (Portrait) | Notes |
|---|---|---|
| **iPhone 6.9"** (iPhone 16 Pro Max / 18 Pro Max) | **1320 × 2868 px** (or 1290 × 2796 px for 6.7") | Required primary iPhone set |
| **iPhone 6.5"** (fallback if 6.9" not supplied) | **1284 × 2778 px** | Optional if 6.9" supplied |
| **iPad 13"** (iPad Pro 13") | **2064 × 2752 px** (or 2048 × 2732 px) | Required because PlanB supports iPad |

### Google Play Console (Android)
| Asset | Required Dimensions | Format |
|---|---|---|
| **App icon** | **512 × 512 px** | 32-bit PNG (<= 1 MB) |
| **Feature graphic** | **1024 × 500 px** | PNG or JPEG |
| **Phone screenshots** (2–8 images) | **1080 × 1920 px** (16:9 or 9:16, 320–3840 px) | PNG or JPEG |
| **7-inch Tablet screenshots** (up to 8) | **1200 × 1920 px** | PNG or JPEG |
| **10-inch Tablet screenshots** (up to 8) | **1600 × 2560 px** | PNG or JPEG |

### Recommended 6-Screenshot Storyboard
1. **Home** — Daily 24h donut, ticking countdown, Fixed/Flexible/Available split (`Your day. Reverse engineered.`).
2. **Calendar** — 24-hour day grid with label-coloured blocks, Anytime strip, and red now line.
3. **Create Task** — Duration-first sheet with Fixed/Flexible toggle and conflict guidance.
4. **Charts** — Day/Week/Month visual breakdown of where hours actually go.
5. **Task Dump & Voice Dump** — Quick brain-dump list with one-tap "Add to Calendar".
6. **Dark Mode / Tablet** — Calm high-contrast dark mode or two-pane Tablet/iPad layout.

---

## 7. What Saba Must Click to Submit for Store Review

### App Store Connect (iOS)
1. Open **App Store Connect -> My Apps -> PlanB**.
2. Complete **App Privacy** using [`docs/store/app-store-privacy.md`](store/app-store-privacy.md) (one-time per privacy change).
3. Open **Distribution -> iOS App -> + Version** matching the tag (e.g. `1.0.0`).
4. Upload the iPhone 6.9" and iPad 13" screenshots, description, keywords, support URL, and privacy policy URL.
5. Under **Build**, click **Select a build** and pick the Codemagic-uploaded TestFlight build for `1.0.0`.
6. Under **App Review Information**, paste the review notes from [`docs/store/app-store-privacy.md`](store/app-store-privacy.md) and attach a demo reviewer account (or confirm Apple/Google sign-in works).
7. Click **Add for Review -> Submit to App Review**.

### Google Play Console (Android)
1. Open **Google Play Console -> PlanB**.
2. Complete **Policy & programmes -> App content**:
   - **Data safety** using [`docs/store/play-data-safety.md`](store/play-data-safety.md)
   - **Privacy policy** URL
   - **Exact alarm permission declaration** (Calendar / time-sensitive planner reminders)
   - **Account deletion** (in-app Settings -> Delete account + web info URL)
3. Open **Test and release -> Testing -> Internal testing**, smoke-test the Codemagic-uploaded AAB on a real Android device.
4. Click **Promote release -> Production** (or create a Production release from the verified AAB).
5. Fill in **Release notes** (what's new), choose rollout percentage (e.g. 20% staged rollout or 100%), and click **Next -> Save -> Go to Publishing overview -> Send changes for review**.
