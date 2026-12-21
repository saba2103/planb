# P13b plan · Task Dump and Voice revamp (R4, D06)

Figma read: review card `2197:78721`, when + by when `2197:78729`, evening dump prompt `2197:78751`, and the three research notes.

## Domain (pure Dart, `lib/features/task_dump/domain/`)
- `dump_by_when.dart`: `DumpByWhen` (none / thisWeek / pickDate), `resolveThisWeek(today, weekStart)` = `weekStart.endOfWeek(today)`, `isDumpOverdue(item, today)` (due_date < today, calculated), `formatByWhenTag`.
- `dump_review.dart`: `DumpReviewSummary.forToday(freeSlots, nowMinute, dumpTasks, resolver)` reuses `DumpFit` with today's free slots clipped to now, picks the largest remaining slot, counts fitting tasks. `orderDumpReviewQueue(tasks, fittingIds)`: fitting first, then due date (none last), then list order. `DumpReviewSummary.forWeek` for Home's "Plan my week" (`DumpFit.forDateRange`).
- `evening_dump.dart`: `isSleepTask` (Fixed + label name or title "Sleep", case-insensitive), `EveningDumpPlanner.prompts(tasks, ...)` → one prompt per evening, 30 min before the earliest timed Sleep task start (handles negative start_minute), and `activePromptAt(now)` for the in-app web prompt.

## Notifications
- New `NotificationKind.eveningDump`, payload route `/dump?evening=1`, ID range `419000..419999` (task range shrinks to `412000..418999`).
- `NotificationSettings.eveningDumpEnabled` from `profiles.evening_dump_enabled`.
- Planner adds evening dump candidates when enabled and `includeEveningDump` (false on web). Reschedules through the existing DB watch on `tasks`/`task_series`/`profiles`; permission is respected by the existing service.

## UI
- `DumpReviewCard` at top of Task Dump (phone + wide) when tasks wait and not hidden today. "Later" stores today's date (SharedPreferences store `DumpPromptStore`) and hides until tomorrow.
- `/dump/review?scope=today|week` (`DumpReviewScreen`, root route): steps through a queue snapshot. Place → existing `/task/new?title&fromDump` flow (clears + links); Keep for later → next; Delete → soft delete. Done state at the end. Home "Plan my week" opens `/dump/review?scope=week`.
- `DumpWhenByWhenPicker` above the input bar (while focused / has text / has a choice) and in the Voice Dump review step; values saved with `createDumpTaskAtTop(whenSlot, dueDate)`. Rows show a by-when tag; overdue reads "Was due …" in calm secondary colour.
- `EveningDumpPromptCard` on Task Dump when opened with `?evening=1` or (web) inside the evening window; "Hold to speak" opens Voice Dump, tapping elsewhere types, "Not tonight" hides it for tonight.

## Tests
Domain: ordering, fit vs free slots, this-week date, sleep detection, evening scheduling + rescheduling with a fake clock. Repository: placing clears + links. Widgets: review card, review flow, when/by-when capture, evening card. Goldens light/dark for review card, capture, evening dump.
