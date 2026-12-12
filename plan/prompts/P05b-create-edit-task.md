# P05b · Create and Edit Task (labels, repeat, reminder, conflicts)
**Phase 5 · Home and Create Task.** **Needs:** P04, P05a. **Revamp dependency:** ⚠️ R2 "Fixed time nudge" and "Leisure = Anytime" are pending review. Build the main design; the Fixed time suggestion below is already decided and is not the revamp version.

~~~text
Read AGENTS.md, docs/decisions.md, docs/figma-map.md (Task section and Dark mode), docs/planb-product-understanding.md sections 4 and 5.4, and docs/planb-tech-stack.md sections 6, 7 and 8 (Notifications). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: one Create/Edit Task sheet that handles every task rule: optional time, Fixed/Flexible, one label with its colour, repeats, reminders, overlap conflicts and the midnight rule.

Fetch design through the Figma MCP server:
- Add-Task-v2 (the main form) https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-70942, Flexible variant https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71095
- Label picker https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71248, Repeat https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71450, Custom repeat https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71654
- Fixed conflict https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71782, Crosses midnight https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71929
- Edit scope sheet https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-72489
- Dark Create Task https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-74733
- Old Add-Task v1 https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50523 is reference only.
Behaviour reference: prototype https://claude.ai/artifact/VmeBcd1v67UduuWfqdJoff ("New Task" flow).

Build:
1. Route /task/new (with optional query params date, start, duration, title, fromDump) and /task/:id/edit. Bottom sheet on phone, dialog or side panel on tablet/desktop.
2. Fields: Name (required); Date with Today / Tomorrow chips and a date picker; Time (optional); Duration (required, presets plus custom hours and minutes); Type Fixed (lock) / Flexible (⇄); Label (one, from the user's labels, each showing its colour; "No label" = subtle grey; "New label" creates one with name + colour swatch inline); Repeat (off, daily, weekly, chosen weekdays, custom: interval, weekdays, monthly day, ends never / on date / after N); "Remind me" (off, at start, 5, 10, 15, 30, 60 min; default 10 min for Fixed, off for Flexible, only enabled when a time is set). The Figma colour row is replaced by the label's colour (labels own colours).
3. Fixed suggestion: when Type is Fixed and Time is empty, highlight the Time field with a short hint ("Fixed tasks work best with a time") but still allow saving.
4. Midnight: if start + duration passes midnight, show "Counts toward <next day>" as in https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71929 and save on the end day with a negative start_minute (P04 rules).
5. Conflict: on save, if a timed Fixed task overlaps another timed Fixed task (including repeat occurrences), show the conflict state https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71782 naming the other task, and don't save until resolved.
6. Save: one-off -> tasks row. Repeat on -> task_series row with RRULE. Editing a repeating task opens the scope sheet (This task / This and following / All tasks) and applies P04's SeriesEditor. Coming from a dump task (fromDump=id) -> after save, set that dump task's cleared_at and cleared_task_id or cleared_series_id in the same local transaction.
7. Validation messages are calm and specific. Keyboard and focus order work; Enter saves on web.
8. Analytics event task_created / task_edited with kind, duration bucket, has_time, repeat type, has_label, from_dump. Never the title.

Out of scope: notification scheduling itself (P08b reads remind_offset_min), Task Detail (P06), revamp R2.

Acceptance criteria:
- [ ] Every field combination saves correct rows (repository tests for: untimed Flexible, timed Fixed with reminder, crosses midnight, each repeat type, converted dump task cleared and linked).
- [ ] The three edit scopes produce the expected rows and Home updates instantly.
- [ ] Conflict state appears only for timed Fixed vs timed Fixed.
- [ ] Tapping an "Add New Task" free slot on Home pre-fills date, start and duration.
- [ ] Works offline; goldens for default, Flexible, label picker, repeat, custom repeat, conflict and midnight states in light and dark; works on Android, iOS and web.
- [ ] plan/runner/reports/P05b.json is written and docs/build-log.md has a P05b entry.
~~~
