# P14a plan · Onboarding revamp (R5, D07)

Source frames (Figma MCP): Head start 2195:78876, Plan backwards (copy) 2195:78945, Why this works 2195:79012 (sheet 2198:78703), Notifications 2209:78716, plus the research notes.

## Flow (9 steps)
name, planBackwards, fixedFlexible, todoDump, labels, sleep, routine, **notifications (new)**, summary (head start).
- `OnboardingStep.notifications` added; "Step x of 9" and the 9-segment bar follow automatically.
- Skip stays on steps 1–5 (jumps to Sleep, unchanged). Notifications has "Not now", so the flow stays skippable.
- Persisted drafts store a step index; an old draft saved at index 7 (old summary) resumes at Notifications, which is harmless.

## Steps
1. **Plan backwards:** copy from the frame, the countdown note "The countdown ticks in decimal hours on purpose. Your day is finite: spend it on purpose.", and a "Why this works ›" link.
2. **Todo / Task Dump:** Task Dump copy from the frame, plus a "Why this works ›" link (offloading).
3. **Why this works sheet:** shared `WhyThisWorksSheet` modal bottom sheet (title, "Research: strong" pill, body, source). Two entries in a pure-Dart `ResearchNote` const list:
   - offloading: Figma text, "Source: Risko & Gilbert, 2016 · Trends in Cognitive Sciences".
   - planning fallacy (24h step): body and source are not in Figma. I'll write a short line (Buehler, Griffin & Ross, 1994) and record a PRODUCT-QUESTION.
   - head start: the frame link says "Why we show this ›". It reuses the sheet with an endowed-progress line (Grade B, so the pill says "Research: moderate"). This copy is ours too, so it gets a PRODUCT-QUESTION.
4. **Notifications step:** in-page screen from the frame. The primary CTA is "Allow notifications": it refreshes the permission state, asks the OS only when `shouldExplainBeforeRequest`, then moves on. "Not now" moves on without asking. This replaces the P08b dialog in onboarding. The dialog stays for Settings.
5. **Head start (summary):** title "Your weekday is already {planned} planned", subtitle "That's your head start. Let's place the {available} that's left.", the donut with "Available / after routine", rows for Fixed routine, Flexible and Available, the weekend line, a "Why we show this ›" link and the "Start Planning" CTA. Over-budget copy: "That's more than 24 hours. Go back to trim your routine." (PRODUCT-QUESTION). Text comes from a pure function `headStartCopy(summary)` so it can be unit-tested.
6. **Midnight fix:** a routine item that crosses midnight counts on the day it ends (DayBudget rule). `toRecurrenceSpec()` now shifts its weekdays by +1, so a Mon–Fri 10 PM shift counts Tue–Sat. This fixes both the head start and the saved series. Sleep is daily, so it isn't affected.

## Tests
- Domain: head-start copy and maths for weekday vs weekend, midnight-crossing sleep (bedtime 11 PM vs 1 AM), a midnight-crossing weekday routine shifting into Saturday, and over-budget.
- Widget: step order and counter (1..9), notifications Allow/Not now (requester called or not), why sheets open with the correct source, head start text shown.
- Banned words: a test scans `lib/**/*.dart` for "Zeigarnik", "willpower", "open loops" and "achieve more" (case-insensitive).
- Goldens (light + dark) in `test/goldens/p14a/`: planBackwards, todoDump, notifications, summary, over-budget summary, and both why sheets. The p08a goldens are regenerated for the 9-step header.

## Then
format, analyze, tests, builds (web wasm, iOS sim, Android apk), report, build-log.
