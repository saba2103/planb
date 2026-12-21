# P13a · Todo revamp (R3)
**Phase 11 · Science-backed revamp.** **Needs:** P11. **Decisions:** D05.

~~~text
Read AGENTS.md, docs/decisions.md (D05), docs/figma-map.md (R3 Todo), docs/build-log.md (P07a, P11). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: show today's todos as progress toward done, and let people say roughly when they'll do one.

Fetch design through the Figma MCP server (read each "Research note"):
- R3 section https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77991
- Progress https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78001
- When chips https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78173

Build:
1. Progress header for today: "2 of 4 done · 2 to go today" with a progress bar and the encouraging line from Figma (vary it by stage: just started / halfway / one left / all done; keep copy calm, no guilt). Only today's todos count; overdue ones are not part of the bar.
2. When chips in the add-todo input: "When will you do it? Optional" with Morning / Afternoon / Evening / Any time, stored in when_slot. Show a small when tag on rows that have one, and within a date group sort by when (morning, afternoon, evening, any, none), keeping manual order inside each.
3. Editing a todo can change its when.
4. Todos still never touch Home or Available time.

Acceptance criteria:
- [ ] Widget tests for the progress counts across midnight (fake clock), and for when sorting.
- [ ] Goldens for progress states and input with chips, light and dark.
- [ ] Works on Android, iOS and web; offline.
- [ ] plan/runner/reports/P13a.json is written and docs/build-log.md has a P13a entry.
~~~
