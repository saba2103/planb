# P13b · Task Dump and Voice revamp (R4)
**Phase 11 · Science-backed revamp.** **Needs:** P11. **Decisions:** D06.

~~~text
Read AGENTS.md, docs/decisions.md (D06), docs/figma-map.md (R4 Task Dump & Voice), docs/build-log.md (P07b, P08b, P11). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: capture stays fast, and dump tasks actually get reviewed and placed.

Fetch design through the Figma MCP server (read each "Research note"):
- R4 section https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78392
- Review card https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78402
- When + by when https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78542
- Evening voice dump https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78732

Build:
1. Review card at the top of Task Dump when dump tasks are waiting: "4 dump tasks are waiting · 2 of them fit into today's free slot (3 PM – 8:30 PM)". "Review & place" opens a review flow that steps through waiting dump tasks (fitting ones first, then by due date): place on a date/time (the existing convert-to-task flow, which keeps the dump item as cleared), keep for later, or delete. "Later" hides the card until tomorrow. Home's Monday fresh-start "Plan my week" (P12a) opens this same flow for the week.
2. When + by when on capture: after typing or speaking, optional "When might you do this?" (This morning / Afternoon / Evening / Decide later) and "By when?" (No deadline / This week / 📅 Pick a date). Stored in when_slot and due_date. Rows show a by-when tag; overdue by-when shows a calm indicator (no red alarm).
3. Evening voice dump: when evening_dump_enabled and the user has a Sleep task (a Fixed task whose label or title is Sleep; record a PRODUCT-QUESTION if detection is ambiguous), schedule a local notification 30 minutes before its start: "Anything on your mind for tomorrow?". Tapping opens the evening dump screen from Figma (hold to speak, type, "Not tonight"). Items land in Task Dump. Copy makes no sleep promise. Reschedule when the Sleep task changes; respect the notifications permission and Settings toggle; works offline (local notifications).
4. Voice Dump still stores text only.

Acceptance criteria:
- [ ] Tests: review ordering, fit calculation against free slots, placing clears the dump item and links the task, by-when "This week" date, evening notification scheduling and rescheduling (fake clock).
- [ ] Goldens for review card, capture with when/by when, evening dump screen, light and dark.
- [ ] Works on Android, iOS and web (web: no local notification; show the evening prompt in-app when the app is open in that window and record it as a deviation).
- [ ] plan/runner/reports/P13b.json is written and docs/build-log.md has a P13b entry.
~~~
