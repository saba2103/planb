# P04 · Domain core: time maths, repeats, completion (fully tested)
**Phase 4 · Domain core.** **Needs:** P02 (models). Can run in parallel with P03. **Revamp dependency:** none.

~~~text
Read AGENTS.md, docs/decisions.md, docs/planb-product-understanding.md sections 3 and 4, and docs/planb-tech-stack.md sections 6, 7 and 10. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: all of PlanB's time rules as pure Dart in lib/core/time and lib/core/recurrence, covered by unit tests, before any screen depends on them. No Flutter imports in this layer.

Build:
1. `Clock` interface with a system clock and a fake clock for tests. Everything that needs "now" takes a Clock.
2. `DayTask` value type: the resolved occurrence the UI uses (id, title, label, kind, date, startMinute nullable, durationMin, seriesId, occurrenceDate, remindOffsetMin). Helpers: isTimed, startDateTime, endDateTime, crossesMidnight.
3. `RecurrenceEngine` interface plus an implementation using the `rrule` package: expand a series into occurrences for a date range, then apply exception rows (edited occurrence replaces it, is_cancelled removes it). Build RRULE strings for: daily, weekly, chosen weekdays, custom (interval, by weekday, monthly by day-of-month, until date, count).
4. `SeriesEditor`: the three edit and delete scopes as pure functions returning the rows to write:
   - This task: upsert an exception row (or is_cancelled for delete).
   - This and following: set the old series ends_on to the day before, create a new series from this date with new values.
   - All tasks: update the series; keep cancellations, drop single-occurrence edits (our default).
5. `DayBudget` for a date: fixedMin, flexibleMin, plannedMin, availableMin (= max(0, 1440 - planned)), overByMin (> 0 when planned exceeds 24h), untimedMin, taskCount. Midnight rule: a task crossing midnight counts entirely on the day it ends; on the evening before, its minutes do not count but it is returned in a `countsTomorrow` list so timelines can draw it faded.
6. `FreeSlots`: gaps between timed tasks on a day (untimed tasks don't create or fill slots), each with start, end, length. Empty day = one slot 12 AM to 12 AM (24H).
7. `FixedOverlapChecker`: given a candidate timed Fixed task and the day's occurrences (including repeat occurrences), return conflicting timed Fixed tasks. Flexible and untimed never conflict.
8. Completion: isCompleted(task, now) = end time passed; untimed = after its day ends. Planned vs completed totals for a range.
9. Todos: isOverdue(todo, today) = date before today and not done; overdueCount.
10. Countdown: hoursLeftToday(now) as a double (time until local midnight / 3600), formatted to 5 decimals.
11. Duration formatting helpers matching Figma copy ("4H", "5H 30M", "11 AM – 2 PM", "19h 20m").
12. Day policy: every day is a 24h budget, including DST days (our default); time zone comes from the profile.

Tests (the most important part of this prompt): table-driven unit tests with a fake clock covering at least: empty day; 24h exactly; over 24h; untimed tasks; midnight-crossing sleep (11 PM to 7 AM counts 8h on the next day and 0 on the previous, appears in countsTomorrow); free slots with overlapping Flexible tasks; Fixed overlap including a repeat occurrence; every repeat type; all three edit scopes and both delete scopes; cancelled occurrence; completion just before and after the end minute; overdue todos across a date boundary; countdown at 00:00:00, 12:00 and 23:59:59; a DST day in America/New_York.

Out of scope: UI and repositories.

Acceptance criteria:
- [ ] lib/core/time and lib/core/recurrence have no Flutter or package:material_ui imports.
- [ ] Test coverage of these two folders is at least 95% (report the number).
- [ ] The `rrule` package is only imported inside the RecurrenceEngine implementation.
- [ ] Repositories from P03 gain a `watchDay(date)` and `watchRange(from, to)` that return resolved DayTask lists using the engine (add tests against an in-memory database).
- [ ] plan/runner/reports/P04.json is written and docs/build-log.md has a P04 entry listing every rule implemented and any PRODUCT-QUESTIONs.
~~~
