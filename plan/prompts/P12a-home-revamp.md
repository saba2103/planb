# P12a · Home revamp (R1)
**Phase 11 · Science-backed revamp.** **Needs:** P11. **Decisions:** D03.

~~~text
Read AGENTS.md, docs/decisions.md (D03), docs/figma-map.md (R1 Home), docs/build-log.md (P05a, P11). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: add the five R1 additions to the existing Home tab without changing what is already approved. The countdown stays ticking decimal hours (Saba's decision).

Fetch design through the Figma MCP server (read each frame's "Research note" too):
- R1 section https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-75162
- Countdown payoff https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-75172
- Slack warning https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-75608
- Wind-down https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-76044
- Past task check-in https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-76480
- Monday fresh start https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-76916

Build:
1. Countdown payoff: under the countdown, name what the remaining hours are for: the label with the most planned time still ahead today ("4h of it is for Work") and the next Fixed task with its start and time until it ("Next Fixed task · 11 AM · in 2h 45m"). Hide each line when there's nothing to say.
2. Slack note: when slack_note_enabled and SlackCalculator says under 1h, show the soft card "Only 40m of slack left today" with the copy from Figma and up to two one-tap suggestions: shorten the longest Flexible task still ahead, or move a Flexible task to tomorrow (both editable via the existing edit flow, with Undo). It sits beside the existing "Over by" warning and never replaces it; hide it when the day is already over 24h.
3. Wind-down: after the last Fixed task of today has ended, the countdown keeps ticking but turns grey and quiet (lower contrast, no accent colour) and the "Your committed day is done" card appears with "Plan tomorrow" (opens Create Task for tomorrow) and "Dump what's on your mind" (opens Task Dump input). Respect countdown_format from settings (decimal default, h m, or off).
4. Past task check-in: when checkin_enabled, show one card for the most recent past Flexible task today without a check-in: "How did it go? Optional." with ✓ As planned / Skipped / Ran over +. Ran over asks for the actual duration (quick picks +15m, +30m, +1h, custom). Dismissing or ignoring it changes nothing (it still counts as completed). One card at a time; never for Fixed tasks.
5. Monday fresh start: when new_week_prompt_enabled and FreshStart is true, show the "A fresh week" card with the number of waiting dump tasks and how many fit this week's free time; "Plan my week" opens the Task Dump review flow (P13b builds the review; until then open Task Dump), "Not now" hides it for this period.
6. Card order when several apply: Over by > Slack > Check-in > Fresh start > Wind-down. Show at most two at once.
7. Analytics events for each card shown/tapped (no task titles in events).

Acceptance criteria:
- [ ] Widget tests with a fake clock for each card's show/hide rules, including midnight-crossing Sleep and an untimed day.
- [ ] Goldens for each new state, light and dark, phone/tablet/desktop.
- [ ] The countdown value and tick rate are unchanged from P05a; only its colour changes in wind-down.
- [ ] Works on Android, iOS and web; offline.
- [ ] plan/runner/reports/P12a.json is written and docs/build-log.md has a P12a entry.
~~~
