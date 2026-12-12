# P08a · Onboarding (name, labels, sleep and routine as repeating Fixed tasks)
**Phase 8 · Onboarding and notifications.** **Needs:** P03, P04, P05b. **Revamp dependency:** ⚠️ R5 (head start, plan-backwards copy, "why this works", notifications permission screen) is pending review and could change this flow noticeably. Recommended: get the R5 decision before running this prompt.

~~~text
Read AGENTS.md, docs/decisions.md, docs/figma-map.md (Onboarding) and docs/planb-product-understanding.md sections 4 (Sleep, meals and routine) and 5.1. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: a first-run flow that explains PlanB and leaves the user with a real, pre-filled day: sleep and routine saved as repeating Fixed tasks.

Fetch design through the Figma MCP server:
- Name https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70771, Plan Backwards https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70863, Fixed/Flexible https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70975, Todo & Dump https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71084, Labels https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71189, Sleep https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71294, Routine https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71402, Summary https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71543
- Older text-only slides https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-51277 are reference only.

Build:
1. Route /onboarding with a progress bar, back and skip where the design shows them. Resumable: progress kept locally so a killed app resumes at the same step.
2. Name -> profiles.display_name. Also store the device time zone in profiles.time_zone.
3. Concept slides as designed (Plan Backwards; Fixed / Flexible / Available; Todo and Task Dump).
4. Labels: starter labels with colours as designed (e.g. Work blue), editable; saved to labels.
5. Sleep: bedtime and wake time (default 11 PM to 7 AM) -> one daily repeating Fixed task "Sleep" that crosses midnight (counts on the wake day, per decisions).
6. Routine: pick and time common items as designed (getting ready, meals, commute, work with weekdays) -> repeating Fixed tasks with the right RRULE (work defaults to Mon–Fri).
7. Summary: shows the resulting typical day split (Fixed / Flexible / Available) using DayBudget, then "Start planning" sets onboarding_done = true and goes to Home.
8. Notification permission ask happens right after the routine step: call the permission helper from P08b if it exists, otherwise leave a clearly marked hook (TODO P08b).
9. Everything editable later in Settings (Routine screen in P09b).

Acceptance criteria:
- [ ] A new account goes Auth -> Onboarding -> Home, and Home shows the routine tasks for today and tomorrow.
- [ ] Sleep 11 PM to 7 AM counts 8h on the wake day.
- [ ] Killing the app mid-flow resumes at the same step; finishing never runs onboarding again on another device (onboarding_done syncs).
- [ ] Goldens for every step, light and dark; works on Android, iOS and web.
- [ ] plan/runner/reports/P08a.json is written and docs/build-log.md has a P08a entry.
~~~
