# P07b · Task Dump and Voice Dump
**Phase 7 · Todo, Task Dump, Voice Dump.** **Needs:** P05b (for Add to Calendar). **Revamp dependency:** ⚠️ R4 (review card, "when + by when", evening voice dump) is pending review. Not built here.

~~~text
Read AGENTS.md, docs/decisions.md, docs/figma-map.md (Task Dump, Voice Dump, Dark mode), docs/planb-product-understanding.md sections 3 and 5.6, and docs/planb-tech-stack.md section 8 (Voice Dump). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: capture now, decide later. A fast title-only inbox, voice capture that keeps only text, and one-tap conversion to a calendar task that keeps the dump task as "cleared".

Fetch design through the Figma MCP server:
- Dump https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49366, row menu https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49384, input https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49406, input filled https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49424, header collapsed https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49460, empty https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49478, Add to Calendar https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73140, Cleared https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73289
- Voice: idle https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73409, permission https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73496, listening https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73599, review https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73739, saved https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73846, error https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73971
- Dark Task Dump https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-75025
- Components: Dump Item, Header (named "Logs" in Figma: it is Task Dump) in Molecules https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48049
Behaviour reference: prototype https://claude.ai/artifact/VmeBcd1v67UduuWfqdJoff (its "Logs" tab is the Task Dump; ignore its delete-on-convert).

Build:
1. Orange-themed header "A Safehouse for your Unplanned Tasks · Save it now. Plan it later!" collapsing on scroll.
2. Active list (cleared_at is null): calendar icon, title, "Added on 12 Mar", ⋮ menu (Add to Calendar, Edit, Delete). Drag to reorder (sort_order).
3. Input bar: "Dump a task", mic button, Add. Title only.
4. Add to Calendar: opens Create Task (P05b) with title pre-filled and fromDump=id. On save the dump task becomes cleared and linked; it leaves the active list. A "Cleared" view (per https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73289) shows cleared items with what they became.
5. Voice Dump with speech_to_text: tap mic -> permission explainer (iOS microphone + speech recognition usage strings, Android RECORD_AUDIO) -> listening with live transcript -> review (edit text) -> save as dump task with source='voice' -> saved confirmation. Error state for no speech, denied permission, recogniser unavailable. Hide the mic where speech recognition isn't available (e.g. Firefox, Brave). No audio is stored or uploaded by PlanB.
6. Empty state and footer tagline "Your brain's second pocket!".
7. Analytics: dump_created (source), dump_converted, dump_deleted. Never titles.

Acceptance criteria:
- [ ] Converting a dump task never deletes it: it is cleared, linked, and counted (repository test).
- [ ] Voice Dump works on Android, iOS, Chrome, Edge and Safari; mic is hidden on Firefox. Note results per platform in the build log.
- [ ] Denying mic permission shows the error state with a way to open system settings, and typing still works.
- [ ] Works offline (voice may need network on some devices; the error state says so).
- [ ] Goldens for list, empty, cleared, each voice state, light and dark.
- [ ] plan/runner/reports/P07b.json is written and docs/build-log.md has a P07b entry.
~~~
