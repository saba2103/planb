# P12b · Create Task and Task Detail revamp (R2)
**Phase 11 · Science-backed revamp.** **Needs:** P11. **Decisions:** D04.

~~~text
Read AGENTS.md, docs/decisions.md (D04), docs/figma-map.md (R2 Create Task), docs/build-log.md (P05b, P06, P11). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: help people pick a real time for Fixed tasks, keep leisure loose, and let them say how a past task went.

Fetch design through the Figma MCP server (read each "Research note"):
- R2 section https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77349
- Fixed time nudge + usually takes https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77359
- Leisure = Anytime https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77479
- Task Detail: How did it go https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77599

Build:
1. Fixed time nudge: for Fixed tasks the Time row shows "Boosts follow-through" next to Start time. It stays optional (decisions.md: Fixed time is suggested, not enforced). No nag dialog.
2. "Usually takes": when DurationHint returns a hint for the typed title or series, show "Your Gym tasks usually run 1h 20m · Based on your last 6 · from 'ran over' check-ins" under Duration with "Use 1h 20m". Debounce while typing.
3. Leisure = Anytime: for tasks whose label is a leisure label (the default labels Chill and Hobbies, plus any label the user marks as leisure if labels have that flag; if not, use those two names and record a PRODUCT-QUESTION about a leisure flag), Flexible tasks default to Anytime (no start time) with the helper copy from Figma. The user can still add a time.
4. Remind me copy as in the frames: default 10 min for timed Fixed, Off by default for Flexible (unchanged behaviour, updated helper text).
5. "Fits your day · 4h 40m still available after this" footer line, live as the user edits.
6. Task Detail check-in: for a past Flexible task (end time passed), show the "How did it go? Optional" block with ✓ As planned / Skipped / Ran over… (actual duration picker). Show the current answer and allow changing or clearing it. Hidden for Fixed tasks, future tasks, and when checkin_enabled is off. Works for single tasks and series occurrences; never edits the series.

Acceptance criteria:
- [ ] Widget tests: hint appears only with enough data; leisure default; check-in only on past Flexible tasks; changing and clearing a check-in.
- [ ] Goldens for the three frames, light and dark.
- [ ] Tasks are still never marked done; Home and Charts treat no check-in as completed.
- [ ] Works on Android, iOS and web; offline.
- [ ] plan/runner/reports/P12b.json is written and docs/build-log.md has a P12b entry.
~~~
