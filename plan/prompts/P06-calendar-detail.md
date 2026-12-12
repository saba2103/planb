# P06 · Calendar, Task Detail and repeat edit/delete
**Phase 6 · Calendar.** **Needs:** P05b. **Revamp dependency:** ⚠️ R2 "Task Detail: How did it go" check-in is pending review (it would also need a new table). Not built here.

~~~text
Read AGENTS.md, docs/decisions.md, docs/figma-map.md (Task section, Dark mode) and docs/planb-product-understanding.md sections 4 and 5.3. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: the Calendar tab with an hour grid per day, and the Task Detail sheet with edit and delete for one-off and repeating tasks.

Fetch design through the Figma MCP server:
- Calendar https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50484, Agenda https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50320 https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50378
- Task Detail https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50561, repeating https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-72092, delete scope sheet https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-72598, edit scope sheet https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-72489
- Dark Calendar https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-74397
- Components: Month Swap, Date Strip, Calendar in Molecules https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48049; Calendar Strip in Atoms https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-47513; Timeline Base and Timeline Day in Organisms https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48320
Behaviour reference: prototype https://claude.ai/artifact/VmeBcd1v67UduuWfqdJoff (Calendar tab).

Build:
1. Calendar tab (blue header): month header with arrows, horizontally scrolling date chip strip ("21 Thu"; today outlined, selected filled blue), the mini 24h timeline bar, an "Anytime" strip for untimed tasks, then the hour grid with blocks sized by duration (name, Fixed/Flexible tag, duration, time range) and a red now line. Faded "counts tomorrow" blocks for midnight-crossing tasks. Overlapping Flexible blocks sit side by side. Scroll to now on open. Route /calendar/:date so web URLs are shareable.
2. Tapping an empty hour opens Create Task with that date and time. Tapping a block opens Task Detail.
3. Task Detail (route /task/:id with occurrence date for repeats): duration pill, name, time range, label chip, swipeable carousel of the day's tasks, mini timeline, Edit and Delete. Repeating tasks show their repeat summary ("Every Mon, Wed, Fri").
4. Delete: one-off -> soft delete with an Undo snackbar. Repeating -> scope sheet (This task / This and following / All tasks) via SeriesEditor.
5. Edit opens P05b's form for that task or occurrence.

Out of scope: revamp R2 check-in, drag-to-move blocks.

Acceptance criteria:
- [ ] Calendar, Home and Task Detail always agree for the same day (widget test with seed data).
- [ ] Repeating task edit and delete in all three scopes work offline and sync.
- [ ] Undo restores a deleted one-off task.
- [ ] Goldens for Calendar (normal, empty, with Anytime strip), Task Detail (one-off, repeating), scope sheets, light and dark; works on Android, iOS and web, including browser back closing the sheet.
- [ ] plan/runner/reports/P06.json is written and docs/build-log.md has a P06 entry.
~~~
