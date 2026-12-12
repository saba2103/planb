# PlanB Figma map

File: **Plan B** (`5QrQkbj2GES106rhZHk2P9`), page **UI 2.0** (`2157:45100`). Mobile frames are 390×850.

How to use (for the coding agent): fetch each node through the Figma MCP server (`get_design_context` for structure and styles, `get_screenshot` for the look, `get_variable_defs` for tokens). Treat the output as a **reference to adapt** to our Flutter widgets and `tokens.dart`, not code to paste. Layer names in Figma are sometimes stale ("Negotiable", "Log"): follow `docs/decisions.md` for naming.

Behaviour reference (not code): clickable prototype https://claude.ai/artifact/VmeBcd1v67UduuWfqdJoff (responsive, sample data). Older Lovable prototype https://planbackwards.lovable.app/ is behaviour-only and partly outdated (it says Logs and Negotiable, deletes dump tasks on convert).

## Main design (approved for build)

### Design system · [section 2174:70067](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2174-70067)
- Colours: [2157:47494](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-47494)
- Brand (logo): [2157:48494](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48494)
- Iconography: [2157:48454](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48454)
- Navigation: Navbar, Title Bar, Footer: [2157:48331](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48331)
- Atoms: Button, Toggle, Timeline, Calendar Strip, Input, Options Item, Label, Text Input, Tab, Color Selection: [2157:47513](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-47513)
- Molecules: Task Block, Task Type, Task List Item, Date Strip, Calendar, Empty, Todo items, Dump Item, Chips, Greetings Bar, Time/Day Strip, Header, Pie Chart, Pie-Data: [2157:48049](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48049)
- Organisms: Timeline Base, Timeline Day: [2157:48320](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-48320)

### Auth · [section 2157:50960](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50960)
- Auth carousel 1: [2157:50965](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50965)
- Auth carousel 2: [2157:50981](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50981)
- Auth carousel 3: [2157:50997](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50997)
- Auth-iOS (Google + Apple): [2178:70704](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70704)
- Auth-Android: [2178:70752](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70752)

### Onboarding · [section 2157:51270](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-51270)
- Name: [2178:70771](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70771)
- Plan Backwards: [2178:70863](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70863)
- Fixed / Flexible: [2178:70975](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-70975)
- Todo & Dump: [2178:71084](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71084)
- Labels: [2178:71189](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71189)
- Sleep: [2178:71294](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71294)
- Routine: [2178:71402](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71402)
- Summary: [2178:71543](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2178-71543)
- Older text-only slides (reference only): [2157:51277](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-51277)

### Profile & Settings · [section 2157:51334](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-51334)
- Settings: [2177:70406](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-70406)
- Labels: [2177:70651](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-70651)
- New label: [2177:70809](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-70809)
- Routine: [2177:70974](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-70974)
- Appearance: [2177:71102](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-71102)
- Sign out: [2177:71227](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-71227)
- Delete account: [2177:71397](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2177-71397)

### Home · [section 2157:49086](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49086)
- Home-Planned (default): [2157:49087](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49087)
- Home: [2157:49105](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49105)
- Home: [2157:49123](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49123)
- Home-Work (label state): [2157:49141](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49141)
- Home-Fixed: [2157:49159](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49159)
- Home-Flexible (layer named Negotiable): [2157:49177](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49177)
- Home-Available: [2157:49195](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49195)
- Home-Anytime (untimed tasks): [2180:72134](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2180-72134)
- Home-Over24h: [2180:72619](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2180-72619)

### Task (Calendar, Create/Edit, Detail) · [section 2157:50319](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50319)
- Agenda: [2157:50320](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50320)
- Agenda: [2157:50378](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50378)
- Calendar: [2157:50484](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50484)
- Add-Task (v1): [2157:50523](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50523)
- Add-Task-v2 (use this): [2179:70942](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-70942)
- Add-Task-Flexible: [2179:71095](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71095)
- Label picker: [2179:71248](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71248)
- Repeat: [2179:71450](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71450)
- Custom repeat: [2179:71654](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71654)
- Fixed conflict: [2179:71782](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71782)
- Crosses midnight: [2179:71929](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-71929)
- Task-Detail: [2157:50561](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-50561)
- Task-Detail-Repeating: [2179:72092](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-72092)
- Edit scope sheet: [2179:72489](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-72489)
- Delete scope sheet: [2179:72598](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2179-72598)

### Todo · [section 2157:49762](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49762)
- Todo: [2157:49763](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49763)
- Row menu: [2157:49788](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49788)
- Input: [2157:49816](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49816)
- Input filled: [2157:49841](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49841)
- Empty: [2157:49899](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49899)
- Header collapsed: [2157:49913](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49913)
- Overdue: [2180:73073](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2180-73073)

### Task Dump · [section 2157:49357](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49357)
- Dump: [2157:49366](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49366)
- Row menu: [2157:49384](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49384)
- Input: [2157:49406](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49406)
- Input filled: [2157:49424](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49424)
- Header collapsed: [2157:49460](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49460)
- Empty: [2157:49478](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49478)
- Add to Calendar: [2182:73140](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73140)
- Cleared: [2182:73289](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73289)

### Voice Dump · [section 2157:49627](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2157-49627)
- Idle: [2182:73409](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73409)
- Permission: [2182:73496](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73496)
- Listening: [2182:73599](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73599)
- Review: [2182:73739](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73739)
- Saved: [2182:73846](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73846)
- Error: [2182:73971](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2182-73971)

### Charts · [section 2175:70062](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2175-70062)
- Day: [2175:70072](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2175-70072)
- Week: [2175:70312](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2175-70312)
- Month: [2176:70182](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2176-70182)
- By label: [2176:70445](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2176-70445)
- Patterns: [2176:70608](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2176-70608)
- Empty: [2176:70822](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2176-70822)

### Dark mode · [section 2183:73951](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-73951)
- Home: [2183:73961](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-73961)
- Calendar: [2183:74397](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-74397)
- Create Task: [2183:74733](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-74733)
- Todo: [2183:74853](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-74853)
- Task Dump: [2183:75025](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-75025)
- Charts Day: [2183:75165](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-75165)
- Settings: [2183:75370](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-75370)
- Appearance: [2183:75576](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2183-75576)

### Responsive · [section 2184:75127](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2184-75127)
- Tablet 834×1194 (nav rail): [2184:75128](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2184-75128)
- Desktop 1440×1024 (side nav): [2185:75142](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2185-75142)

Known design flags: the Navbar "Charts" variant renders as a full blue bar (build the centre tab as a filled blue square button as in the screens). Dark-mode `text/secondary` maps to white in Figma variables, which loses hierarchy: use a dimmer secondary in dark mode.

## Science-backed revamp (PENDING Saba's review, do not build unless docs/decisions.md marks it approved)

Section [2195:75161](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-75161). Each frame has a "Research note" card beneath it explaining why.

| Revamp group | Frames | Affects prompt |
|---|---|---|
| [R1 Home](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-75162) | [Countdown payoff](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-75172); [Slack warning](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-75608); [Wind-down](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-76044); [Past task check-in](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-76480); [Monday fresh start](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-76916) | P05a Home |
| [R2 Create Task](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77349) | [Fixed time nudge](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77359); [Leisure = Anytime](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77479); [Task Detail: How did it go](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77599) | P05b Create Task, P06 Calendar/Detail, P02 schema (check-in needs a table) |
| [R3 Todo](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77991) | [Progress](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78001); [When chips](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78173) | P07a Todo |
| [R4 Task Dump & Voice](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78392) | [Review card](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78402); [When + by when](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78542); [Evening voice dump](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78732) | P07b Dump/Voice, P02 schema (by-when needs a field) |
| [R5 Onboarding](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78866) | [Head start](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78876); [Plan backwards (copy)](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78945); [Why this works](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79012); [Notifications permission](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2209-78716) | P08a Onboarding, P08b Notifications |
| [R6 Charts](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79069) | [Day radial](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79079); [Week intensity](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79284); [Weekly review](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79498) | P09a Charts |
| [R7 Settings](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79678) | [Science settings](https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79688) | P09b Settings |
