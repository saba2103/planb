# PlanB · App Store Privacy & Review Notes

Use this reference when filling out **App Privacy** and **App Review Information** in App Store Connect for `club.planbapp.saba`.

## 1. Privacy Manifest (`ios/Runner/PrivacyInfo.xcprivacy`)
Bundled in `Runner.app` via `ios/Runner.xcodeproj/project.pbxproj`.
- `NSPrivacyTracking`: `false` (no cross-app tracking, no IDFA, no ATT prompt required).
- `NSPrivacyAccessedAPITypes`:
  - `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`) — app-only preferences (`shared_preferences`, Settings consent toggle).
  - `NSPrivacyAccessedAPICategoryFileTimestamp` (`C617.1`) — local SQLite / PowerSync database storage.
  - `NSPrivacyAccessedAPICategoryDiskSpace` (`E174.1`) — SQLite / Sentry local storage checks.
  - `NSPrivacyAccessedAPICategorySystemBootTime` (`35F9.1`) — Flutter / Sentry monotonic timing.

## 2. App Store Privacy Nutrition Label

| Data Type | Linked to User | Used for Tracking | Purpose | Notes |
|---|---|---|---|---|
| Contact Info -> Email Address | Yes | No | App Functionality | Google / Apple Sign-In account identity in Supabase Auth. |
| Contact Info -> Name | Yes | No | App Functionality | Display name on Home greeting & Profile. |
| Identifiers -> User ID | Yes | No | App Functionality, Analytics (opt-in) | Supabase UUID only. |
| User Content -> Other User Content | Yes | No | App Functionality | Private planner tasks, labels, todos, and dump tasks synced via PowerSync. |
| Usage Data -> Product Interaction | Yes | No | Analytics | Opt-in only (`Settings -> Share usage data`, OFF by default per D10). Never includes titles or free text. |
| Diagnostics -> Crash Data | Yes | No | App Functionality | Sentry crash reports, tagged with the Supabase user ID while signed in (`syncSentryUser`). No email, name or titles (`sendDefaultPii = false`). |
| Diagnostics -> Performance Data | Yes | No | App Functionality | Sentry performance traces, tagged with the same user ID. No email, name or titles. |

## 3. Compliance & Guideline Notes
- **Guideline 4.8 (Sign in with Apple):** Both **Continue with Apple** and **Continue with Google** are offered on iOS, Android, and Web.
- **Guideline 5.1.1(v) (Account Deletion):** Users can permanently delete their account and all synced data inside the app at **Profile & Settings -> Delete account** (two-step confirmation typing `DELETE`, invoking the `delete-account` Supabase Edge Function + clearing local SQLite & notifications).
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` is set in `ios/Runner/Info.plist` (standard HTTPS/TLS only).
- **Permission Strings (`Info.plist`):**
  - `NSMicrophoneUsageDescription`: explains Voice Dump dictation (text only, no audio stored).
  - `NSSpeechRecognitionUsageDescription`: explains Apple speech recognition for Voice Dump (no audio stored).
  - Local notifications permission is requested via a calm explainer dialog after the Routine step in Onboarding or from Settings -> Notifications.

## 4. App Review Notes Template
Paste into App Store Connect -> **App Review Information -> Notes**:
> PlanB is a duration-first daily planner. You can sign in using Sign in with Apple or Google, or use the reviewer test account credentials provided above.
> - **Voice Dump (Microphone & Speech Recognition):** Open the **Task Dump** tab and tap the orange microphone button in the bottom input bar to dictate a quick task into text. No audio is ever stored or uploaded.
> - **Local Notifications:** Requested after the Routine step in Onboarding (or in Profile & Settings -> Notifications). Reminders are scheduled locally on-device with no remote push server.
> - **Account Deletion:** Available in-app at Profile & Settings -> Delete account.
