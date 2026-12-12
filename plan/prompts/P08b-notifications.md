# P08b · Local notifications
**Phase 8 · Onboarding and notifications.** **Needs:** P05b (remind_offset_min), P07a (todos). **Revamp dependency:** ⚠️ R5 includes a designed notifications permission screen https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2209-78716, pending review. Until approved, use a simple system-style explainer.

~~~text
Read AGENTS.md, docs/decisions.md (Notifications) and docs/planb-tech-stack.md section 8 (Notifications). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: three local reminder types that work offline, with no push server.

Build with flutter_local_notifications (plus timezone data):
1. Reminder types:
   - Before a timed task: remind_offset_min before its start (default 10 for Fixed, off for Flexible, set in Create Task). "Gym starts in 10 min".
   - Morning plan at profiles.notify_morning_time (default 8 AM): "You have 6h Fixed, 3h Flexible and 15h Available today." (numbers from DayBudget).
   - Evening todo nudge at profiles.notify_evening_time (default 8 PM), only if today's todos are still unticked: "3 todos still open today."
2. Scheduler service: keeps the next 7 days scheduled (stay under iOS's 64 pending). Reschedules on app start, on resume, and whenever tasks, todos or profile settings change (including changes arriving through sync). Idempotent: cancel and re-create PlanB's own ids only. Evening nudge is re-evaluated when todos change.
3. Permission helper used by onboarding (P08a) and Settings: explain first, then ask. Android 13+ POST_NOTIFICATIONS; Android 14+ exact alarms: ask, but if denied fall back to inexact (a few minutes late is acceptable). iOS provisional is not used; ask normally.
4. Tapping a notification deep-links: task reminder -> Task Detail, morning -> Home, evening -> Todo.
5. Web: use the browser Notification API while a tab is open (schedule with timers while the app is open); show a note in Settings that web reminders only work with PlanB open.
6. Expose settings providers for P09b's Notifications section (toggles and times).

Acceptance criteria:
- [ ] Unit tests for the scheduler: what gets scheduled for a given week (repeats, cancellations, untimed tasks skipped, midnight-crossing tasks, off reminders), never more than 60 pending.
- [ ] Real-device check on Android and iOS: a task reminder fires on time in airplane mode; morning and evening fire at the set times; tapping each opens the right screen.
- [ ] Editing or deleting a task updates or removes its reminder; a change synced from another device reschedules.
- [ ] Web shows reminders while the tab is open and never errors when permission is denied.
- [ ] plan/runner/reports/P08b.json is written and docs/build-log.md has a P08b entry.
~~~
