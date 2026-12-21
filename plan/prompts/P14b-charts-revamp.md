# P14b · Charts revamp (R6)
**Phase 11 · Science-backed revamp.** **Needs:** P11, P12b. **Decisions:** D08.

~~~text
Read AGENTS.md, docs/decisions.md (D08), docs/figma-map.md (R6 Charts), docs/build-log.md (P09a, P11, P12b). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: charts that show where hours actually go and how realistic plans were, using check-ins.

Fetch design through the Figma MCP server (read each "Research note"):
- R6 section https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79069
- Day radial https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79079
- Week intensity https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79284
- Weekly review https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79498

Build:
1. Day view: 24h radial ("Your 24 hours", tap a slice for the task/label), inner ring for time passed today, "still ahead" in the centre. Planned vs completed split into as planned / ran over / skipped / no check-in with the copy "No check-in still counts as completed…". By label and Available time by hour with the free blocks line.
2. Week view: totals row (Planned, Fixed, Flexible, Free), Week intensity heatmap (rows = 3-hour blocks, midnight at top, columns = days) with one filter at a time (Fixed / Flexible / Free), time allocation per day, "How realistic were your plans?" (share of checked tasks as planned, the most over-running repeat with "Plan 1h 20m" which updates the series duration after a confirm), and the Available time trend.
3. Weekly review (Overview tab on Mondays, or from the fresh-start card): last week in three numbers (planned hours, dump tasks placed, % as planned), "Plan this week" (opens the P13b review flow), "Repeats you kept" (count of repeat occurrences kept vs skipped per series, with the forgiving copy; no streak storage, no gamification; label it as in Figma), and Insights (Flexible time shrink, most free window, dump tasks cleared vs last week).
4. Month view keeps the P09a design, using the new completion split.
5. All numbers are calculated, never stored. fl_chart where it fits; custom painter for the radial and heatmap. Accessible: each chart has a text summary for screen readers.

Acceptance criteria:
- [ ] Unit tests for every aggregation (fake clock, midnight crossing, series occurrences, skipped vs no check-in).
- [ ] Goldens for day, week and weekly review, light and dark, phone/tablet/desktop.
- [ ] Charts load under 300 ms for 90 days of seed data on a mid-range device profile (existing perf test pattern).
- [ ] Works on Android, iOS and web.
- [ ] plan/runner/reports/P14b.json is written and docs/build-log.md has a P14b entry.
~~~
