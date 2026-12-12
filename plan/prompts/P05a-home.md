# P05a · Home: the daily time console
**Phase 5 · Home and Create Task.** **Needs:** P01, P03, P04. **Revamp dependency:** ⚠️ R1 Home (countdown payoff, slack warning, wind-down, past-task check-in, Monday fresh start) is pending Saba's review. This prompt builds the approved main design only.

~~~text
Read AGENTS.md, docs/decisions.md, docs/figma-map.md (Home and Dark mode) and docs/planb-product-understanding.md sections 4 and 5.2. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: the Home tab exactly as designed, driven by real data from the domain core.

Fetch design through the Figma MCP server:
- Home default (Planned) https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49087, other Home frames https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49105 https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49123
- Donut states: Work/label https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49141, Fixed https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49159, Flexible https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49177 (layer is named "Negotiable": call it Flexible), Available https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49195
- Untimed tasks https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2180-72134, Over 24h https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2180-72619
- Dark Home https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-73961
- Components: Greetings Bar, Time Strip, Day Strip, Pie Chart, Pie-Data, Task List Item in Molecules https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48049
Behaviour reference: prototype https://claude.ai/artifact/VmeBcd1v67UduuWfqdJoff (Home tab: donut cycling, tapping free slots). Copy behaviour, not code.

Build, top to bottom:
1. TitleBar: "Plan B" logo, "+ New Task" button (opens Create Task route, built in P05b; for now a placeholder sheet), avatar (opens Settings later).
2. Greeting "Hello, <display_name>!" and the live countdown "16.78631 hours left today": a Ticker-driven isolated widget in a RepaintBoundary that repaints only itself, pauses in background, always computed from the real clock (P04 hoursLeftToday).
3. Date and Duration Strip: red Fixed, yellow Flexible, hatched Available, legend "8h Fixed · 5h Flexible · 11h Available".
4. Mini 24h timeline bar coloured by each timed task's label colour, with a now marker. Tasks that count tomorrow are drawn faded.
5. "TODAY" donut (custom painter): one arc per timed task in its label colour, hatched empty time, a now needle with a time chip. Centre shows Planned "19h 20m · 12 Tasks" by default; tapping cycles Planned, Available, Fixed, Flexible; tapping an arc shows that task's label total and range; tapping a free arc shows its length and range. Centre shows "2h unplaced" when untimed tasks exist (our default). Available state shows the count of active dump tasks ("6 in Task Dump") as in Figma.
6. Today's list: timed tasks in order (colour dot, name, Fixed lock / Flexible ⇄ icon, duration chip, time range), with "Add New Task" rows for each free slot showing length and range; tapping one opens Create Task pre-filled with that slot's start and length. An "Anytime today" group for untimed tasks. Tapping a task opens Task Detail (built in P06; placeholder route for now).
7. Over 24h state: Available 0 and an "Over by 1h 30m" warning as in https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2180-72619.
8. Empty state: "Planned 0h · 0 Tasks" and one "Add New Task · 24H · 12 AM – 12 AM" row.
9. Footer tagline "Your day. Reverse engineered." and "Crafted with love from Team Plan B ❤️".
10. Everything updates live when tasks change (watch streams) and when the clock passes midnight (rolls to the new day).

Out of scope: revamp R1 frames; Create Task form; Task Detail.

Acceptance criteria:
- [ ] With the seed data, totals, strip, timeline, donut and list agree with each other and with P04's DayBudget (add a widget test that checks the numbers).
- [ ] Countdown ticks smoothly with no jank (profile mode: Home frame build times stay under 8 ms; only the countdown repaints, verify with the repaint rainbow).
- [ ] Midnight-crossing sleep shows on the right day; the evening before shows it faded and excludes its minutes.
- [ ] Empty, normal, untimed and over-24h states have widget tests and goldens in light and dark.
- [ ] Works on Android, iOS and web; text scales to 200% without overflow.
- [ ] Visual differences from Figma are listed under "deviations" in plan/runner/reports/P05a.json and in docs/build-log.md.
~~~
