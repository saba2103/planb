# P07a · Todo
**Phase 7 · Todo, Task Dump, Voice Dump.** **Needs:** P01, P03, P04. Can run in parallel with P05/P06. **Revamp dependency:** ⚠️ R3 Todo (progress, "when" chips) is pending review. Not built here.

~~~text
Read AGENTS.md, docs/decisions.md, docs/figma-map.md (Todo, Dark mode) and docs/planb-product-understanding.md sections 3 and 5.5. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: the Todo tab: quick dated checklists that never count against the 24 hours.

Fetch design through the Figma MCP server:
- Todo https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49763, row menu https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49788, input https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49816, input filled https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49841, empty https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49899, header collapsed https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49913, overdue https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2180-73073
- Dark Todo https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-74853
- Components: Todo Date Header, Todo Task Item, Filter Chip, Chip-sm, Header (Todo) in Molecules https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48049
Behaviour reference: prototype https://claude.ai/artifact/VmeBcd1v67UduuWfqdJoff (Todo tab).

Build:
1. Green-themed header "All Your Simple Todos In One Place · Quick checklists to lighten your day!" that collapses on scroll.
2. List grouped by date (collapsible date headers), each row: checkbox, text, ⋮ menu (Edit, Delete). Ticking sets done_at (with a light haptic on mobile); unticking clears it.
3. Overdue: unticked todos before today stay on their own date with an overdue indicator; header shows "N overdue" which scrolls to the oldest overdue group (our default).
4. Input bar pinned to the bottom (above the keyboard): "Add a todo", Today / Tomorrow / 📅 chips, Add. Enter adds on web.
5. Inline edit; delete with Undo snackbar. Drag a todo to another date group (as in the prototype) updates its date.
6. Empty state "Nothing logged yet · Add a Todo". Footer tagline "Sometimes, simple wins."

Acceptance criteria:
- [ ] Todos never appear on Home or Calendar and never change Available time.
- [ ] Overdue count and indicators are correct across midnight (widget test with a fake clock).
- [ ] Works offline; goldens for normal, empty, overdue, input open, collapsed header, light and dark; works on Android, iOS and web.
- [ ] plan/runner/reports/P07a.json is written and docs/build-log.md has a P07a entry.
~~~
