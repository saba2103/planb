# P15 · Saba's answers: dump durations, sleep task, week start
**Phase 11 · Science-backed revamp.** **Needs:** P11 to P14c, P12a-fix. **Decisions:** the four answers dated 22 Dec 2026 in docs/decisions.md.

~~~text
Read AGENTS.md, docs/decisions.md (Tasks, Task Dump, the 22 Dec answers), docs/figma-map.md, docs/build-log.md (P07b, P08a, P11, P13b, P14a, P14b, P14c). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: apply Saba's answers to Q37, Q38/Q28 and Q53/Q48. No new Figma frames: reuse existing components, chips and pickers.

Build:
1. Optional duration on dump tasks (Q38, Q28).
   - New migration (never edit an old one): nullable `duration_min` on `public.dump_tasks`, check `duration_min is null or duration_min > 0`. Update the PowerSync schema and models, the seed, and the pgTAP tests. Sync rules already select all columns: confirm.
   - When adding a dump task (typed or voice), the existing duration chips or picker let the user set a duration. It stays optional and never blocks adding. The user can also set, change or clear it later on an existing dump task.
   - DumpFit and the review card use the stored duration first, then the existing history-based guess, then treat the task as unknown as today.
   - Converting a dump task to a task pre-fills that duration.
2. Sleep task survives a rename (Q37).
   - Mark the sleep task with a stable, synced flag set when onboarding creates it, not by its title. Choose the simplest schema (for example a nullable boolean on the series and the one-off task, or a sleep series id on profiles) in the same new migration.
   - Evening dump, wind-down and anything else that finds "the sleep task" uses the flag first. Keep the old title or label match as a fallback for users onboarded before this change.
   - Renaming, retiming or editing the routine keeps the flag. If the user deletes it, there is no sleep task.
3. Week starts on everywhere (Q53, Q48).
   - The Calendar week view, the Charts week range, the Patterns and Month heatmap columns, the weekly review and Fresh Start all follow `profiles.week_start` (Monday or Sunday). Changing the setting updates them straight away.
4. Night shifts (Q45): keep the current rule. A routine item that crosses midnight counts on the day it ends. Add a test if one is missing.

Acceptance criteria:
- [ ] Unit tests for DumpFit with stored, guessed and unknown durations; sleep detection after a rename, with the title fallback and after deletion; week ranges for Monday and Sunday starts, including month edges.
- [ ] Widget tests: set and clear a duration on a dump task; the evening dump still appears after renaming Sleep; the Calendar week view and the heatmap columns start on Sunday when the setting is Sunday.
- [ ] pgTAP tests for the new columns and RLS. `supabase db reset` passes locally. Don't touch the hosted project.
- [ ] Goldens in light and dark for any screen whose look changes.
- [ ] Works on Android, iOS and web; offline.
- [ ] plan/runner/reports/P15.json is written and docs/build-log.md has a P15 entry.
~~~
