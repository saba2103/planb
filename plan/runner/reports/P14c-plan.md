# P14c plan · Settings revamp (R7, D09)

Figma read: R7 section `2195:79678`, Settings · Science `2195:79688`, Research note `2199:79006`.

P11 already stores all settings on `profiles` (`countdown_format`, `evening_dump_enabled`, `new_week_prompt_enabled`, `checkin_enabled`, `slack_note_enabled`, `week_start`) and exposes `currentNudgeSettingsProvider` and `SettingsActionsController.update*`. Home, Task Dump, Task Detail, notifications and the side nav countdown already read them reactively. So this step is mostly UI plus wiring week start into Charts.

## Settings screen (phone)
Order from the frame: Profile card, Planning, Notifications, Countdown & nudges, Appearance, About, Account, footer.
- Planning: Week starts on shows the stored value and opens a small Monday/Sunday picker sheet (persists via `updateWeekStart`). Tasks crossing midnight stays an info dialog.
- Notifications: keep the existing `NotificationsSettingsCard` (P08b permission, pickers and toggles keep working).
- New `CountdownNudgesSection` widget: Countdown format segmented control (Decimal · default / Hours & min / Off, static sample values from Figma) + helper copy; card with four `PlanBToggle`s (Evening brain dump, New-week planning, How did it go?, Slack note). New-week subtitle uses the chosen week start day.
- About: "Why PlanB works" card row (→ `/settings/why-planb`), then the existing Share usage data, Terms, Privacy, Version.

## Tablet / desktop
Add `SettingsDetailSection.nudges` ("Countdown & nudges" row in the App group) showing the same section in the detail pane; add Week starts on picker and the Why PlanB works row to the master column.

## Why PlanB works
New route `/settings/why-planb` with `WhyPlanBScreen`; content in pure-Dart `lib/features/settings/domain/why_planb_research.dart` (5 ideas: planning fallacy, implementation intentions, fresh start, offloading, progress), each with a source. Add "ego depletion" / "ego-depletion" to the banned-claims test.

## Week start → Charts
`ChartsDateRange.forAnchor(..., weekStart:)`; week previous/next shift by 7 days; `ChartsService.computeWeek` uses `[weekStart, +6]` directly; `ChartsFilterState` carries `weekStart` (from `currentNudgeSettingsProvider`, updated via listen); weekly review shows on the configured start day.

## Tests
- Widget: each toggle persists to the in-memory profile and changes behaviour (slack note hidden on Home when off; countdown format applied to the Home countdown; week start updates; check-in toggle; evening dump flag).
- Unit: week range with Sunday start; research content sources present.
- Goldens: settings + why-planb, light/dark × phone/tablet/desktop. Regenerate affected P09b/P10a goldens.
