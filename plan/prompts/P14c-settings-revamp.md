# P14c · Settings revamp (R7)
**Phase 11 · Science-backed revamp.** **Needs:** P11, P12a, P13b. **Decisions:** D09.

~~~text
Read AGENTS.md, docs/decisions.md (D09), docs/figma-map.md (R7 Settings), docs/build-log.md (P09b, P11). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: the Settings screen from R7, with the new nudge toggles and "Why PlanB works".

Fetch design through the Figma MCP server (read the "Research note"):
- R7 section https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79678
- Settings · Science https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79688

Build:
1. Match the frame's sections and order: Planning (Labels, Daily routine, Week starts on, Tasks crossing midnight), Notifications, Countdown & nudges, Appearance, About, Account.
2. Countdown & nudges: Countdown format (Decimal default · Hours & min · Off) with the helper copy, and toggles for Evening brain dump, New-week planning, How did it go?, Slack note, wired to the P11 profile fields so Home, Task Dump and notifications react immediately.
3. Week starts on (Monday/Sunday) feeds FreshStart and week charts.
4. About › "Why PlanB works": a simple page with the research in plain words (one short paragraph per idea: planning fallacy, implementation intentions, fresh start, offloading, progress), each with its source, using only claims graded A-C in the research notes. No Zeigarnik or ego-depletion.
5. Keep existing items working (sign out, delete account, theme, terms, privacy, version).

Acceptance criteria:
- [ ] Widget tests: each toggle persists and changes the related behaviour (e.g. slack note hidden on Home when off; countdown format applied).
- [ ] Goldens light and dark, phone/tablet/desktop.
- [ ] Works on Android, iOS and web; offline.
- [ ] plan/runner/reports/P14c.json is written and docs/build-log.md has a P14c entry.
~~~
