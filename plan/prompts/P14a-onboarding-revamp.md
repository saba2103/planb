# P14a · Onboarding revamp (R5)
**Phase 11 · Science-backed revamp.** **Needs:** P11. **Decisions:** D07.

~~~text
Read AGENTS.md, docs/decisions.md (D07), docs/figma-map.md (R5 Onboarding), docs/build-log.md (P08a, P08b). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: honest onboarding copy, the routine shown as a head start, and a "why this works" explainer.

Fetch design through the Figma MCP server (read each "Research note"):
- R5 section https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78866
- Head start https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78876
- Plan backwards (copy) https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78945
- Why this works https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79012
- Notifications permission https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2209-78716

Build:
1. Plan backwards step: new copy "Start with the 24 hours you have · People underestimate how long things take. Seeing all 24 hours keeps your plan honest." and the decimal countdown note. Never claim "achieve more".
2. Two places step: Todo / Task Dump explainer copy from Figma.
3. "Why this works ›" links open a short bottom sheet with the research line and source from the frame (Risko & Gilbert 2016 for offloading; planning fallacy for the 24h step). No Zeigarnik or willpower/ego-depletion claims anywhere.
4. Head start (last routine step): "Your weekday is already 20h 30m planned · That's your head start. Let's place the 3h 30m that's left." computed from the routine just entered, with the Fixed / Flexible / Available bar and the weekend line. Correct for routines that cross midnight.
5. Notifications permission step after the routine step as in the frame (if P08b already built it, align copy and order with the frame and keep behaviour). Step counter updates ("Step x of 9").
6. Onboarding stays skippable.

Acceptance criteria:
- [ ] Widget tests for head-start maths (weekday vs weekend, midnight-crossing sleep) and step order.
- [ ] A test or lint check that the words "Zeigarnik", "willpower", "open loops" and "achieve more" appear nowhere in lib/ strings.
- [ ] Goldens for each changed step, light and dark.
- [ ] Works on Android, iOS and web.
- [ ] plan/runner/reports/P14a.json is written and docs/build-log.md has a P14a entry.
~~~
