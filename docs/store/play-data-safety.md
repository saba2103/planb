# PlanB · Google Play Data Safety Notes

Use these answers when filling out **App content -> Data safety** in Google Play Console for `club.planbapp.saba`.

## 1. Overview
- **Does your app collect or share any of the required user data types?** **Yes** (collected for app functionality, optional opt-in analytics, and crash diagnostics; **never shared with third-party ad networks or data brokers**).
- **Is all of the user data collected by your app encrypted in transit?** **Yes** (HTTPS/TLS across Supabase Auth/Postgres, PowerSync, PostHog, and Sentry).
- **Do you provide a way for users to request that their data is deleted?** **Yes** — inside the app at **Profile & Settings -> Delete account** (cascades and permanently deletes all rows in Supabase + clears local SQLite). Also provide a hosted deletion info URL once the Terms/Privacy web page is live (deferred D10).

## 2. Data Types Collected

| Category | Data type | Collected | Shared | Optional? | Purposes | Notes |
|---|---|---|---|---|---|---|
| Personal info | Name | Yes | No | Yes (editable in Onboarding / Settings) | App functionality | Stored in `profiles.display_name` for greeting & avatar initial. Never sent to PostHog or Sentry. |
| Personal info | Email address | Yes | No | No (from Google / Apple Sign-In) | App functionality, Account management | Stored in Supabase Auth only. Never sent to PostHog or Sentry. |
| Personal info | User IDs | Yes | No | No | App functionality, Analytics (opt-in) | Supabase UUID `user_id` used for RLS isolation, PowerSync sync bucket, and (if opted in) PostHog `identify(userId)`. |
| App activity | App interactions | Yes | No | Yes (**Share usage data** toggle, OFF by default per D10) | Analytics | Anonymous feature counts (`task_created`, `todo_toggled`, `chart_viewed`, etc.). **Never includes task, todo, or dump titles or free text.** |
| App activity | Other user-generated content | Yes | No | No (core feature) | App functionality | Tasks, repeating series, labels, todos, and Task Dump items stored locally in SQLite and synced privately to the user's Supabase account via PowerSync. |
| App info and performance | Crash logs | Yes | No | No | App functionality, Diagnostics | Sentry (`sendDefaultPii = false`, titles/free-text scrubbed in `beforeSend`). |
| App info and performance | Diagnostics | Yes | No | No | App functionality, Diagnostics | Sentry performance traces (20% sampled in production, zero PII). |

## 3. Data Types NOT Collected
- **Audio / Voice recordings:** **Not collected.** Voice Dump uses the device's built-in speech recognizer (`android.speech.RecognitionService`) and saves only the resulting text locally as a dump task. PlanB never records, stores, or uploads audio files. (Privacy Policy should note that Google's on-device/cloud speech recognizer handles audio according to the user's Android settings.)
- **Location, Contacts, Photos/Videos, Files, Financial info, Health, Advertising ID:** **Not collected.**

## 4. Android Permissions Declarations
- `android.permission.INTERNET` — Sync via Supabase & PowerSync; optional analytics & crash reporting.
- `android.permission.RECORD_AUDIO` — Used exclusively when the user taps the Voice Dump microphone button to dictate a dump task into text.
- `android.permission.POST_NOTIFICATIONS` — Local scheduled reminders (timed tasks, morning plan summary, evening open-todo nudge). No push server.
- `android.permission.RECEIVE_BOOT_COMPLETED` — Reschedules pending local reminders after device reboot.
- `android.permission.SCHEDULE_EXACT_ALARM` — Used for accurate task-start reminders on Android 14+. If denied, PlanB falls back gracefully to inexact reminders (`AndroidScheduleMode.inexactAllowWhileIdle`). **Play Console Declaration:** Select **Calendar / Alarm & time-sensitive reminders** (user-configured planner reminders).
