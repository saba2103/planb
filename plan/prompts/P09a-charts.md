# P09a · Charts
**Phase 9 · Charts and Settings.** **Needs:** P04, P06 (data in place). **Revamp dependency:** ⚠️ R6 (day radial, week intensity, weekly review) is pending review and may replace parts of these charts. Recommended: get the R6 decision first.

~~~text
Read AGENTS.md, docs/decisions.md, docs/figma-map.md (Charts, Dark mode) and docs/planb-product-understanding.md section 5.7. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: the centre tab. All MVP charts, computed on the device from the local database.

Fetch design through the Figma MCP server:
- Day https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2175-70072, Week https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2175-70312, Month https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2176-70182, By label https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2176-70445, Patterns https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2176-70608, Empty https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2176-70822
- Dark Charts Day https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-75165

Build with fl_chart (custom painters where fl_chart can't match the design):
1. Day / Week / Month switcher with date navigation.
2. Charts, as designed: time allocation (Fixed, Flexible, Available) per day, week and month; Fixed vs Flexible; available-time trend; breakdown by label (label colours, "No label" grey); planned vs completed (completed = end time passed, per decisions; future time shows as planned only); time-use patterns (e.g. by weekday and hour).
3. A ChartsService in the domain layer that computes all series from resolved DayTasks over a range (using P04: repeats expanded, cancellations applied, midnight rule, untimed counted on their day). Dump tasks and todos never count as time. Add a "dump tasks cleared" count where the design shows it.
4. Empty state for new users.
5. Accessible: each chart has a text summary for screen readers and a tappable legend.

Acceptance criteria:
- [ ] ChartsService unit tests: totals for a known seed week match hand-calculated numbers, including a repeat with a cancelled occurrence and a midnight-crossing sleep.
- [ ] Day chart totals equal Home's totals for the same day.
- [ ] Month view for a busy user renders in under 16 ms per frame on a mid-range Android phone (profile mode).
- [ ] Goldens for each chart and empty state in light and dark; works on Android, iOS and web.
- [ ] plan/runner/reports/P09a.json is written and docs/build-log.md has a P09a entry.
~~~
