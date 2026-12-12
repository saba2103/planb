# P10a · Tablet and desktop/web layouts
**Phase 10 · Responsive, polish, release.** **Needs:** all feature prompts. **Revamp dependency:** none.

~~~text
Read AGENTS.md, docs/decisions.md, docs/figma-map.md (Responsive) and docs/planb-tech-stack.md section 2 (Responsive layouts). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: PlanB feels native on tablets and on desktop web, not like a stretched phone.

Fetch design through the Figma MCP server:
- Tablet 834×1194 with nav rail https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2184-75128
- Desktop 1440×1024 with side nav https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2185-75142
Use get_metadata on each to find all the screens inside, then get_design_context per screen.

Build:
1. Breakpoints from P01 (< 600 phone, 600–1024 rail + single pane, > 1024 side nav + two panes). Follow the Figma frames for which panes pair up (for example Home beside the Calendar day grid).
2. Sheets become dialogs or side panels on large screens. Max content widths so text lines stay readable.
3. Web polish: keyboard shortcuts (N = new task, T = new todo, D = dump, arrow keys move days on Calendar, Esc closes sheets), hover states from the Button atoms, right-click not hijacked, focus rings visible, page titles per route, a proper favicon and PWA manifest (name "PlanB", brand blue theme colour, icons from Brand https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48494).
4. Landscape on phones and split-screen on iPad and Android tablets don't break.

Acceptance criteria:
- [ ] Goldens for every tab at 834 and 1440 widths in light and dark, matching the Responsive frames (list differences in the build log).
- [ ] Resizing a Chrome window across both breakpoints never loses state or scroll position.
- [ ] Lighthouse PWA and accessibility scores ≥ 90 for the web build.
- [ ] plan/runner/reports/P10a.json is written and docs/build-log.md has a P10a entry.
~~~
