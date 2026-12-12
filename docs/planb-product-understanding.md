# PLANB: What We Understand (for review)

**Status:** Aligned. Reviewed by Saba on 8–9 Dec · last updated 9 December 2026
**Sources combined:**
1. *Plan B Product & Technical Context Handoff* (called "the handoff" below)
2. *PLANB Complete Product Context & Vision* (called "the vision doc")
3. Figma file "Plan B", page **UI 2.0** (plus a look at the older **UI** and **App Store** pages)
4. Lovable prototype at planbackwards.lovable.app (walked through with sample data and read its code)

**Status update, 9 Dec:** all of Saba's answers are in. Nothing is waiting on Saba now. A few small defaults are marked "our default", and you can change any of them.

---

## 1. The product in one paragraph

PLANB (Plan Backwards) is a daily planner that starts from the 24 hours you have, not from a to-do list. You add **tasks** with a **duration** ("Gym, 1 hour"), mark each one **Fixed** or **Flexible**, and the app shows how the day splits into **Fixed**, **Flexible** and **Available** time. When something new comes up and there's no room, you look at your flexible items and decide what moves. Quick checklist **todos** live in **Todo**, and things you want to remember but haven't scheduled live in the **Task Dump**. The tone is calm: clarity over guilt, progress over perfection. Tagline: *Your day. Reverse engineered.* Positioning: *Smarter than a checklist. More flexible than a calendar.*

**Terms used in this doc (decided by Saba, 9 Dec):**
- **Task**: anything with a duration that goes on the calendar (e.g. "Gym, 1 hour", "Work 11 AM – 2 PM"). Tasks are Fixed or Flexible, use up the 24h budget and are **never marked done**.
- **Dump task**: a task captured in the Task Dump that isn't scheduled yet. Scheduling it turns it into a calendar task.
- **Todo**: a quick checklist item on the Todo screen. It can be ticked off.

The existing "New Task" / "Create Task" / "Add New Task" button wording in Figma and the prototype stays as it is.

---

## 2. Navigation

| Source | Tabs (in order) |
|---|---|
| Handoff | Home, Tasks, Charts, Todo, Dump |
| Vision doc | Home, Calendar, Charts, Todo, Logs |
| Figma (UI 2.0) | 5 icon-only tabs: home, calendar, charts, checklist, clock. Screen headers say "Tasks", "Todo", "Task Dump" |
| Prototype | Home, Calendar, Charts, Todo, Logs (labelled) |

**Decided (Saba, 8 Dec):** the capture section is called **Task Dump**, everywhere, not "Logs". Tabs: **Home · Calendar · Charts · Todo · Task Dump**. This matches the Figma headers; the prototype's "Logs" label is out of date.

**Figma nav details:**
- **Charts is the centre tab** and is always drawn as a filled blue square, like a primary button.
- The selected tab gets a small blue bump under its icon.
- The handoff names the section "Tasks", but its header is blue and the Calendar screen sits under it, so "Tasks" and "Calendar" look like the same screen.

✅ Naming settled: **Task Dump** (things in it are "dump tasks").

---

## 3. The three item types

| | **Task** | **Todo** | **Dump task (Task Dump)** |
|---|---|---|---|
| Purpose | Planned time commitment | Quick checkbox item | "Capture now, decide later" |
| Has a date | Yes | Yes (Today / Tomorrow / pick a date) | No. Only "Added on <date>" is kept |
| Has a duration | Yes | No | No (only a title is captured) |
| Has a start time | Optional (decided, see §4) | No | No |
| Fixed / Flexible | Yes | No | No |
| Counts against the 24h | Yes | Never | Never |
| Shown on Home and Calendar | Yes | No | No |
| Can be completed | **No, by design.** Marking tasks done would be one more chore | Yes, with a checkbox. If it's left unticked, it stays on its date with an overdue indicator | No. It gets scheduled (kept as "cleared") or deleted |
| Actions | View, Edit, Delete | Edit, Delete. The prototype also lets you drag a todo between dates | **Add to Calendar**, Edit, Delete. The prototype also lets you drag to reorder |

**Todos and dates:** the handoff says Todos are "independent of the calendar". The vision doc, Figma and the prototype all give todos a date and group the Todo list by date (e.g. "March 21", "March 20"), with collapsible groups in Figma. We read "independent" as *never on the timeline and never counting time*, not "dateless".

**What happens to a dump task after conversion:**
- **Figma:** the item's menu has "Add to Calendar". There's no design for what happens next.
- **Prototype:** it opens Create Task with the item's name filled in. When you save, **the dump task is deleted** ("Log scheduled as a task and removed from Logs").
- The handoff leaves this open: delete, archive, or keep a link?

✅ **Decided (Saba, 8 Dec):** keep cleared dump tasks. Converting a dump task creates an **task** and marks the dump task as **cleared** (hidden from the active Task Dump list, linked to the new task) instead of deleting it. This lets Charts and later gamification count "dump tasks cleared". This replaces the prototype's delete-on-convert behaviour.

**Data model warning (prototype):** the prototype stores all three types in one list and guesses the type. No date means it's a Log. The label "Todo" with 0 minutes means it's a Todo. The handoff explicitly says not to do this, so the real app will give each type its own explicit type.

---

## 4. The duration model: Fixed, Flexible, Available

### What every source agrees on
- A day is **24 hours (1,440 minutes)**.
- **Available = 24h − sum of task durations for that day.**
- Fixed and Flexible totals are shown separately.

### What the designs actually show (important)
Both Figma and the prototype treat tasks as **time-slotted**, not only duration-based:
- The **Create Task** form has **Time (start)** and **Duration**, and both are filled in. The prototype defaults to the current time and 30 minutes.
- The Home list shows each task with a **duration chip and a clock range**, e.g. "Work · 4H · 11 AM – 2 PM".
- The gaps between tasks appear as **"Add New Task" rows that are real free slots**, e.g. "5H 30M · 3 PM – 8:30 PM". The prototype counts them ("Available 10h 15m · 4 Slots").
- The Calendar is an **hourly grid** with blocks sized by duration and a red "now" line.

This sits a little against the vision doc's "Gym: 1 hour, whenever possible" pitch. **Our reading:** today's designs are *duration-first with a start time attached*, so the timeline is an actual ordered sequence of evsks, not just a picture of how the day splits.

✅ **Decided (Saba, 8 Dec): start time is optional.** A task always has a date and a duration, and may have a start time.
- **Fixed tasks (Saba, 9 Dec):** a Fixed task *should* have a start time, but the field stays optional. **Confirmed:** for Fixed, the form asks for a time (pre-filled or highlighted) but lets you save without one. Flexible tasks can be "1 hour, sometime today".
- **What this changes:**
  - **Budget:** tasks without a time still count toward Fixed/Flexible/Available for the day.
  - **Home:** the list gets an **"Anytime today"** group for tasks without a time, next to the timed sequence. The donut and the thin timeline only place timed tasks in position. Untimed time is shown as a block that's allocated but not placed.
  - **Calendar:** the hour grid gets an "Anytime" strip above it, like all-day tasks.
  - **Free slots:** gaps are worked out from timed tasks only, so "Add New Task" slots still show their full length, and the donut centre shows how much untimed time is waiting (e.g. "2h unplaced"). That's our default, so change it if you disagree.
  - **Overlap check:** this only applies to timed Fixed tasks.
  - **Create Task:** the Time field becomes optional.

### What "Fixed" means
- **Figma Create Task:** the toggle is **Fixed (lock icon) / Flexible (⇄ icon)**, and calendar cards say "Flexible".
- **Prototype:** the toggle is **Fixed / Negotiable** (old name), with "F" and "N" badges on Home.
- **Prototype rule:** a Fixed task **can't overlap another Fixed task** ("Time Conflict" error). Flexible tasks can overlap anything.
- **Our reading:** Fixed means *a commitment locked to its time that can't move*. Flexible means *it could be moved or dropped if the day changes*. It isn't about priority.

✅ **Decided (Saba, 8 Dec): "Flexible"** replaces "Negotiable" everywhere (UI, code, charts). The vision doc and the prototype said "Negotiable". This doc now says Flexible throughout.

### Sleep, meals and routine
- Both Figma and the prototype treat these as **ordinary tasks**: Sleep 8h (12–8 AM), Getting Ready, Travel, Lunch, Dinner, Chill. They count in the 24h like anything else.
- Create Task has a **Repeat** toggle. In the prototype, repeats are **by weekday** (e.g. Mon/Wed/Fri), starting from the task's date. **Decided (9 Dec): the MVP needs all repeat types: daily, weekly, chosen weekdays and custom.**
- There's no separate "day setup" or sleep setting.

✅ **Decided (Saba, 8 Dec):** onboarding asks about sleep and daily routine (e.g. sleep, meals, commute, work) and **pre-fills them as repeating Fixed tasks**. You can edit them later like any task. This needs onboarding screens designed, since the current ones are text only.

### Completion and carry-over (decided, Saba, 8 Dec)
- **Tasks are never marked done.** That's deliberate, because ticking off tasks would be one more chore. A task that's past has simply happened (or not). **It counts as completed automatically once its end time passes** (decided 9 Dec). A task without a time is completed at the end of its day (confirmed 9 Dec).
- **Tasks (Todo) can be ticked.** An unticked todo **stays on its own date** and doesn't move. It gets an **overdue indicator** so you can see it's still open.
- **Our default:** overdue todos are marked beside their own date, and the Todo screen header shows a small "3 overdue" count that jumps to them. Change it if you disagree.

---

## 5. Screens and flows

### 5.1 Splash, Auth, Onboarding
- **Auth (Figma §01):** a 3-slide carousel with app icon, "Plan B" and taglines ("Plan Backwards, Beginning with the end in mind", "Built for Unpredictable Days, Not Perfect Schedules", "A System That Thinks the Way Humans Actually Do"). It has a single **Continue with Google** button and a Terms/Privacy note. This matches "Google OAuth only".
- **Onboarding (Figma §02/§03):** a progress bar, then "What's your name?", then concept slides: Plan Backwards, Fixed/Flexible/Available/Time Left/Free Hours, Separate Todo Checklist, "Save Obligations, Add to your Day Anytime", "Add colours to your day".
  - These are **wireframe level**: text only, no visuals yet.
  - The §03 "Profile" section is a copy of onboarding. **No profile or settings screen is designed.**
- **Prototype:** there's no login or onboarding. The name "Saba" is hard-coded.

### 5.2 Home ("Your Daily Time Console")
Top to bottom, in Figma §04 and the prototype:
1. **Header:** "Plan B", a **+ New Task** button and the avatar. The prototype also has a light/dark toggle.
2. **Greeting and countdown:** "Hello, Saba!" next to **"16.78631 hours left today"**, a live decimal countdown to midnight. **Decided (9 Dec): keep the decimals. The sense of urgency is intended.**
3. **Date** and the **Duration Strip**: a horizontal bar in red (Fixed), yellow (Flexible) and hatched grey (Available), with a legend like "8h Fixed · 5h Flexible · 11h Available".
4. **Mini timeline bar:** a thin 24h bar coloured by each task's colour, with a marker for now.
5. **"TODAY" circular chart:** a donut where each task is an arc in its colour, empty time is hatched, and a "now" needle shows a time chip (12:34 PM).
   - The centre shows **Planned 19h 20m · 12 Tasks** by default.
   - Figma shows other states: **Work** (one category's total and time range), **Fixed**, **Flexible**, and **Available 4h 40m · "6 Logs Available"**. That last one links free time to Logs, which is the early version of the "AI Time Filler" idea.
   - The prototype cycles through Planned, Available, Fixed, Flexible and Unplanned, and tapping a free slot shows its length and time range.
6. **Today's list:** tasks in time order with colour dot, name, lock or ⇄ icon, duration chip and time range. "Add New Task" rows fill the gaps, and tapping one opens Create Task for that slot.
7. **Footer:** a large grey tagline ("Your day. Reverse engineered.") and "Crafted with love from Team Plan B ❤️". Each screen has its own tagline.
8. **Empty state:** "Planned 0h · 0 Tasks" and a single "Add New Task · 24H · 12 AM – 12 PM".

### 5.3 Calendar (Figma §05 "Task", prototype /day-agenda)
- Month header with arrows, and a horizontally scrolling **date chip strip** ("21 Thu"; today is outlined, the selected day is filled blue).
- The same mini timeline bar.
- An **hour grid** with colour blocks sized by duration. Each block shows name, Fixed/Flexible tag, duration and time range, and there's a "now" line.
- Figma has a variant with a **blue header** (the "Tasks" theme colour).
- **Task Detail:** a bottom sheet with a duration pill ("3 hours"), name, time range, label chips (Health, Essentials), a **swipeable carousel of the day's tasks**, a mini timeline, **Edit**, and **Delete** (trash icon).

### 5.4 Create / Edit Task
Fields:
- Name
- Date (with **Today** and **Tomorrow** chips and a date picker)
- **Time** (start)
- **Duration**
- **Type**: Fixed or Flexible
- **Labels** (comma separated, e.g. "Work, Health, Personal")
- **Colour**: 8 swatches in Figma, 6 in the prototype. Figma mislabels this row as a second "Task Type".
- **Repeat** toggle

Then the **Add Task** button.

**Decided (Saba, 9 Dec): each label owns its colour.** You pick a colour when you create a label, and every task with that label shows that colour (e.g. Work is always blue). So the colour row on the form becomes part of creating or managing a label, not a per-task choice. **Each task has one label**, and a task with no label is a subtle grey.

### 5.5 Todo (Figma §06, prototype /todo)
- **Green** theme. Header: "All Your Simple Todos In One Place · Quick checklists to lighten your day!"
- Todos are grouped by date, and each date group can be collapsed. Each row has a checkbox, the text and a ⋮ menu (Edit, Delete).
- An input bar is pinned to the bottom: "Add a todo", **Today / Tomorrow / 📅** chips, and **Add**.
- States designed: empty ("Nothing logged yet · Add a Todo"), keyboard open, and a collapsed header on scroll.
- Footer tagline: "Sometimes, simple wins."

### 5.6 Task Dump (Figma §07, prototype /logs)
- **Orange** theme. Header: "A Safehouse for your Unplanned Tasks · Save it now. Plan it later!"
- Each row has a calendar icon, the title, "Added on 12 Mar" and a ⋮ menu (**Add to Calendar**, Edit, Delete).
- Input bar: "Dump a task" and **Add**. Capturing a dump task takes only a title.
- Footer tagline: "Your brain's second pocket!"
- Figma also has a **"Voice Dump"** section, but it's an exact copy of Task Dump, so it's a placeholder for voice capture (Phase 5 in the vision doc). **Decided (9 Dec): Voice Dump is in the MVP.** You tap a mic in the Task Dump input bar, speak, and the text becomes a dump task. Only text is kept, no audio.

### 5.7 Charts
- **Figma has no Charts screen**, even though it's the centre tab.
- **Prototype:** has two tabs.
  - **Time Distribution**: a Fixed vs Flexible pie with totals.
  - **By Label**: "Time by Label".
  - In the prototype these totals add up **every task across all dates, including dump tasks**. That's a prototype shortcut, not intended behaviour.
- **Vision doc MVP:** time split by day, week and month; fixed vs flexible; planned vs completed; available-time trends.

✅ **Decided (Saba, 8 Dec): all the vision doc's planned charts are in the MVP.** That covers:
- Time allocation by day, week and month
- Fixed vs Flexible time
- Available-time trends
- Breakdown by category or label
- Planned vs completed
- Time-use patterns and productivity trends

Two things follow from this:
- ✅ **Decided (Saba, 9 Dec):** "planned vs completed" treats a task as **completed once its end time has passed**. **Confirmed:** a task with no start time counts as completed at the end of its day.
- **Charts still needs a Figma design.**

---

## 6. Visual design notes (Figma)

- **Font:** Montserrat throughout (Regular, Medium, SemiBold, Bold). Text styles include h4 32/Bold, h5 24/Bold, body 14, paragraph-sm 12 and captions 10.
- **Brand colours:** Brand Blue **#002DFF**, white and black.
- **Accent colours** (also the task colour swatches): Red #FA3532, Green #37C058, Pink #FA294E, Blue #1D6DF8, Yellow #FDC633, Orange #FB8B28.
- **Meaning of colours:**
  - **Red** = Fixed, **Yellow** = Flexible, **hatched grey** = Available.
  - Each section has a theme colour: **Calendar = blue, Todo = green, Task Dump = orange**.
- **Figma variables already exist** for components. These include button, header, navbar, task-list and footer: surface/colour, padding, spacing and radius (button radius 8, task-list radius 12, header padding 24/16). They map cleanly to a Flutter theme.
- **Design system pages** (Colours, Atoms, Molecules, Organisms, Navigation, Iconography, Brand) are in the file. Buttons come in Primary, Secondary, Tertiary and Outline, each with Default, Hover, Active and Disabled states. Inputs come with and without a title.
- **Style:** clean, white, mostly monochrome, with bold colour blocks for tasks. Lots of whitespace, and a warm tagline footer on every screen.
- **Only mobile (390×850) is designed.** There are no tablet or web layouts, though the handoff asks for responsive web.
- **Dark mode:** the prototype has it, Figma doesn't.
- Also in the file:
  - App Store / iPhone mockup frames.
  - A landing-page copy brief ("Plan Backwards. Get Ahead.", feature list incl. "Intelligent Nudges", "Get Early Access" CTA).
  - An unrelated landing-page reference ("superC"), which we're ignoring.
  - Sample data uses 2024 dates and doesn't add up (8+5+11h shown next to "19h 20m planned"). That's only placeholder content.

---

## 7. Later phases (from the vision doc, unchanged)

- **Phase 2, AI:**
  - Natural-language task input, AI duration estimates and the "Time Filler" (suggest dump tasks that fit free time).
  - Rebalancer, recurring-task detection, insights and forecasting.
  - The AI only suggests. You approve every change.
- **Phase 3:** energy-aware suggestions, focus windows, a weekly coach and mindful nudges.
- **Phase 4, gamification:** XP and levels, streaks, achievements, Focus Garden, Mindful Missions, Trophy Room and unlockable customisation. It should never create anxiety.
- **Phase 5:** widgets, lock-screen awareness, voice capture and external calendar sync.

In the designs, the "6 Logs Available" donut state and the Voice Dump placeholder are the first hints of Phases 2 and 5.

---

## 8. Tech direction (from the handoff; no change)

- **Agreed:**
  - Flutter for iOS, Android and web (PWA), using **Riverpod**, **GoRouter** and **fl_chart**.
  - **Supabase** (Postgres, Auth with Google sign-in only, Row Level Security) as the source of truth. The app calls Supabase directly.
  - Code organised by feature (data, domain, presentation).
  - Figma variables are the source of design tokens.
- **Open:**
  - Local storage (Hive's web support is uncertain; Drift is an alternative).
  - Signals (probably skip it).
  - Analytics tool (Firebase, PostHog, Amplitude…).
  - How design tokens get exported from Figma.
- **Antigravity** is only where the code gets written. It's not part of the running app.
- **The prototype is a reference only.** It's a React web app that keeps data in the browser's localStorage, with no accounts and one shared list for all item types. Its behaviour is worth keeping. Its code and data model aren't.

---

## 9. Where the sources disagree

| # | Topic | Handoff | Vision doc | Figma | Prototype | Our proposed reading |
|---|---|---|---|---|---|---|
| 1 | Tab names | Tasks, Dump | Calendar, Logs | Icons; headers "Tasks", "Task Dump" | Calendar, Logs | ✅ Calendar and **Task Dump** (decided) |
| 2 | Todo dates | Independent of calendar | Today/Tomorrow/custom | Grouped by date | Grouped by date, drag between dates | Todos have a date, never a duration |
| 3 | Start time | "Optional time or duration" | Duration-first, time not needed | Time and duration fields; slotted timeline | Both required (defaults filled) | ✅ Optional (decided); suggested but skippable for Fixed |
| 4 | Fixed's opposite | — | Negotiable | **Flexible** | Negotiable | ✅ **Flexible** (decided) |
| 5 | Dump task → Task | Open question | One-tap convert | "Add to Calendar" | Convert, then log deleted | ✅ Convert and keep the dump task as "cleared", linked to the task (decided) |
| 6 | Priority | Listed as a field | Not mentioned | Not in form | Not in form | Drop priority for the MVP |
| 7 | Completing tasks | Completion status listed | "Planned vs completed" chart | Not designed | Not possible | ✅ Tasks are never marked done (decided). Only todos get ticked |
| 8 | Charts | Completion trends | Allocation, fixed vs flexible, trends | Not designed | 2 basic pies | Needs a design |
| 9 | Reminders | Optional | Phase 3 nudges | Not designed | None | Leave out of the MVP |

---

## 10. Open questions (in the order they affect the build)

1. ~~Start time~~: settled. It's optional for all tasks. For Fixed tasks the form strongly suggests a time, but you can skip it (confirmed 9 Dec).
2. ~~Completing tasks~~: settled. Tasks are never marked done by hand. A task counts as **completed automatically once its end time has passed**. Charts' "planned vs completed" uses this rule.
3. ~~Unfinished todos~~: settled. Unticked todos stay on their date with an overdue indicator.
4. **Overlaps (our default, change it if you disagree):** Fixed tasks with a time can't overlap each other, as in the prototype. Total planned time *can* go over 24h. When it does, Home shows Available as 0 and an "Over by 1h 30m" warning, so you can see which Flexible tasks to move.
5. ~~Dump task conversion~~: settled. Keep it as "cleared" with a link to the task.
6. ~~Naming~~: settled. It's **Flexible** and **Task Dump**.
7. ~~Sleep and routine~~: settled. Onboarding pre-fills them as repeating Fixed tasks.
8. ~~Repeat~~: settled. The MVP supports **daily, weekly, chosen weekdays and custom** repeats. Like Google Calendar, editing or deleting a repeating task asks: **"This task" / "This and following tasks" / "All tasks"**.
9. ~~Colour vs labels~~: settled. **One label per task, and each label owns its colour** (e.g. Work is always blue). A task with no label is a **subtle grey**.
10. ~~Charts scope~~: settled. All the planned charts are in, and the Charts screen gets designed in Figma first (see 11).
11. ~~Undesigned screens~~: settled. **Charts, Profile/Settings, sign-out, web/tablet layouts and dark mode are all in the MVP.** Claude designs them in Figma first, following Saba's direction, then Saba reviews and finalises them before they're built.
12. ~~Voice Dump~~: settled. **It's in the MVP, as text only.** You speak, speech-to-text turns it into a dump task, and no audio is stored. That keeps it simple and private, and audio can be added later.
13. ~~Countdown format~~: settled. **Keep the ticking decimal hours** (e.g. "16.78631 hours left today"). The urgency is deliberate. This overrides the vision doc's "awareness, not pressure" note for the countdown.
