# P03 · Sign in (Google + Apple) and offline sync with PowerSync
**Phase 3 · Auth and sync.** **Needs:** P01, P02, Saba's Google OAuth clients, Apple Sign In setup and PowerSync instance. **Revamp dependency:** none.

~~~text
Read AGENTS.md, docs/decisions.md, docs/planb-tech-stack.md sections 4 and 5, and docs/planb-product-understanding.md section 5.1. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: a user can sign in with Google or Apple on Android, iOS and web, and the app reads and writes a local SQLite database that syncs with Supabase through PowerSync, including while offline. This is the riskiest technical step, so prove it on all three platforms before any feature screens are built.

Fetch design through the Figma MCP server:
- Auth carousel https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50965, https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50981, https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50997
- Auth iOS with Google + Apple https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70704 and Auth Android https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70752

Build:
1. Auth screen: the 3-slide carousel (app icon, "Plan B", the three taglines), "Continue with Google" and "Continue with Apple" buttons, Terms/Privacy note (links can be placeholders, mark PRODUCT-QUESTION). Show Apple on iOS, web and Android; Google everywhere.
2. Google: native google_sign_in on Android and iOS passing the ID token to supabase.auth.signInWithIdToken; Supabase OAuth redirect on web. Apple: sign_in_with_apple on iOS (native) and Supabase OAuth redirect on web and Android. Handle cancel and error states with a calm message.
3. Auth state provider and go_router redirect: signed out -> /auth; signed in but profiles.onboarding_done = false -> /onboarding (placeholder for now); otherwise -> /home.
4. PowerSync: client schema mirroring the six tables, a SupabaseConnector (fetchCredentials from the Supabase session, uploadData applying CRUD batches to Supabase with upsert/patch/soft delete), open the database after sign-in, disconnect and clear local data on sign-out. Web: configure the PowerSync web worker and OPFS per PowerSync's Flutter web docs (beta). Run codegen.
5. Repository layer: one repository per table in its feature's data/ folder, all reading via PowerSync watch queries (streams) and writing to the local db with device-generated UUIDs and updated_at. Soft delete only. Expose them through Riverpod providers.
6. A sync status indicator provider (connected, syncing, offline, error) and a small unobtrusive indicator in the TitleBar avatar area (PRODUCT-QUESTION on exact look, keep it subtle).
7. Temporary debug screen (/dev/sync, debug builds only): list labels, add a label, delete it, show sync status. And a temporary sign-out button there (the real one comes with Settings in P09b).
8. Sentry init (SENTRY_DSN from env) for crash reporting from here on.

Out of scope: onboarding content, real feature screens.

Acceptance criteria:
- [ ] Google and Apple sign-in work on Android, iOS and web against staging. A cancelled sign-in returns to the auth screen without an error dialog.
- [ ] Offline test on each platform: turn network off, add two labels on the debug screen, kill and reopen the app (or reload the web tab), labels are still there; turn network on, they appear in Supabase within seconds.
- [ ] Two-device test: a change on the phone appears on web within seconds and vice versa. A soft delete propagates.
- [ ] Signing out clears the local database; signing in as a different user never shows the previous user's rows.
- [ ] Web works in Chrome, Safari and Edge (note any beta issues in the build log).
- [ ] plan/runner/reports/P03.json is written and docs/build-log.md has a P03 entry.
~~~
