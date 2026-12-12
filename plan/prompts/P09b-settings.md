# P09b · Profile and Settings (labels, routine, appearance, notifications, sign out, delete account)
**Phase 9 · Charts and Settings.** **Needs:** P03, P08a, P08b. **Revamp dependency:** ⚠️ R7 "Science settings" is pending review. Not built here.

~~~text
Read AGENTS.md, docs/decisions.md and docs/figma-map.md (Profile & Settings, Dark mode). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: everything a user can change about their account and app, reachable from the avatar.

Fetch design through the Figma MCP server:
- Settings https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-70406, Labels https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-70651, New label https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-70809, Routine https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-70974, Appearance https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-71102, Sign out https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-71227, Delete account https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-71397
- Dark Settings https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-75370, Dark Appearance https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-75576

Build:
1. Route /settings from the avatar in every TitleBar. Profile header (name editable, email, sign-in provider).
2. Labels: list, create (name + colour swatch), rename, recolour (every task with that label changes colour), delete (tasks keep existing with no label = grey; confirm first).
3. Routine: edit the repeating Fixed tasks created in onboarding (opens Create Task with the "All tasks" scope).
4. Appearance: Light / Dark / System, saved to profiles.theme and applied instantly.
5. Notifications section (add it in the same visual style; Figma has no frame for it yet): toggles for task reminders, morning plan with time, evening nudge with time, default reminder minutes for Fixed; permission status with a button to fix it; on web the "only while PlanB is open" note. Uses P08b providers.
6. Sign out (confirm as designed): disconnect PowerSync, clear the local database, cancel notifications, go to /auth.
7. Delete account (as designed, two-step confirm): a Supabase Edge Function or RPC that deletes the auth user (cascade removes rows), then the same cleanup as sign out. This is required by Apple's App Store rules. Put the function in supabase/functions with a test.
8. Remove the temporary /dev/sync sign-out button from P03.
9. App version and links to Terms and Privacy (placeholders, PRODUCT-QUESTION).

Acceptance criteria:
- [ ] Recolouring a label updates Home, Calendar and Charts instantly and on other devices after sync.
- [ ] Sign out then sign in as another user shows none of the first user's data and no leftover notifications.
- [ ] Delete account removes all the user's rows in Supabase (verify in staging) and returns to /auth.
- [ ] Goldens for each settings screen in light and dark; works on Android, iOS and web.
- [ ] plan/runner/reports/P09b.json is written and docs/build-log.md has a P09b entry.
~~~
