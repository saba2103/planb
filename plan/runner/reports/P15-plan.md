# P15 plan · Saba's answers: dump durations, sleep task, week start

Decisions: 22 Dec 2026 answers (Q45, Q38/Q28, Q37, Q53/Q48/Q22). No new Figma frames.

## 1. Migration `20261222000001_product_answers.sql` (new, never edit old ones)
- `dump_tasks.duration_min integer` nullable, `check (duration_min is null or duration_min > 0)`.
- `task_series.is_sleep boolean` and `tasks.is_sleep boolean`, nullable (null = not sleep). Simplest schema: the flag lives on the row onboarding creates (a series) and on a one-off made from it.
- No new tables, so RLS policies already cover the new columns. Sync rules use `SELECT *`: confirmed, no change.
- Update PowerSync schema, `DumpTaskModel.durationMin`, `TaskSeriesModel.isSleep`, `TaskModel.isSleep`, seed (demo Sleep series flagged, two dump tasks with durations), new pgTAP file `04_product_answers.test.sql` (columns, check, defaults, RLS on new columns).

## 2. Dump durations (Q38, Q28)
- `DumpCaptureHints.durationMin`; the existing `DumpWhenByWhenPicker` gains a "How long?" Optional row of `PlanBChipSm` presets (15m, 30m, 1h, 2h) plus "Other" opening the existing `TaskDurationPickerSheet`. Tapping the selected chip clears it. Used for typed and voice capture. Never blocks adding.
- Repository: create functions take `durationMin`; new `updateDumpTaskDuration(id, int?)`.
- Existing rows: ⋮ menu gets "Set duration" / "Change duration" (opens `TaskDurationPickerSheet`) and "Clear duration" when set. Rows show the duration next to the added subtitle. Same on the desktop tile.
- `DumpFit.forFreeBlocks`: stored `durationMin` first, then the resolver (history guess), else unknown.
- Convert: a shared `dumpToTaskUri(item)` adds `duration=` to `/task/new?fromDump` (Task Dump, desktop views, review screen).

## 3. Sleep flag (Q37)
- Onboarding sets `is_sleep = 1` on the Sleep series. `DayTask.isSleep` from the series (or task row); a series exception inherits its series' flag in the recurrence engine.
- Series edits: `this and following` splits copy the flag (`copyWith` + INSERT includes `is_sleep`); plain updates don't touch it; turning the repeat off (series → one-off) copies it to the task row.
- Detection: `sleepTasks(tasks, {flagInUse})`: flagged tasks if any; else if the user has ever had a flagged row (`flagInUse`, includes soft-deleted rows) → none (deleted = no sleep task); else the old title/label "Sleep" fallback for users onboarded before P15.
- `TaskRepository.watchSleepFlagInUse()` / `sleepFlagInUse()`, fed to the evening-dump provider and the notification planner. Wind-down uses the last Fixed end, not the sleep task, so it needs no change (noted).

## 4. Week starts on (Q53, Q48)
- Charts week, weekly review, Fresh Start already follow `week_start` (P14c).
- Calendar: `startOfCalendarWeek` via `WeekStart.startOfWeek`; week providers, tablet strip, desktop week grid and desktop month grid (header + grid start) follow the setting.
- Patterns heatmap: columns rotate to start on the week start (`computePatterns(firstWeekday:)`); header letters come from the data. Month heatmap: `leadingEmptyCells` and headers follow `weekStart` (`MonthChartData.firstWeekday`).
- Todo desktop "This week" summary follows it too.
- All read `currentNudgeSettingsProvider`, so changing the setting updates at once.

## 5. Night shifts (Q45)
- Keep the rule. Add a test if a Mon–Fri 10 PM routine stored Tue–Sat isn't already covered (P14a has one: confirm).

## Tests
- Unit: DumpFit stored / guessed / unknown; `sleepTasks` flagged after rename, title fallback, after deletion; week ranges Monday/Sunday incl. month/year edges; patterns columns Sunday; month leading cells Sunday; series split keeps flag.
- Widget: set and clear a duration on a dump task; evening dump card after renaming Sleep; Calendar desktop week grid and heatmap columns start on Sunday.
- Goldens: dump row with a duration and the picker with the How long? row, light and dark.
- pgTAP: `supabase db reset` + `supabase test db` locally only.
