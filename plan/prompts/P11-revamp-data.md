# P11 · Revamp data: check-ins, when / by when, nudge settings
**Phase 11 · Science-backed revamp.** **Needs:** P00-P10b (all built). **Decisions:** D02 (approved by Saba, 21 Dec 2026). Every later revamp prompt (P12a-P14c) builds on this one.

~~~text
Read AGENTS.md, docs/decisions.md (D02-D09 and "Science-backed revamp"), docs/figma-map.md ("Science-backed revamp"), docs/planb-tech-stack.md sections 4-7 and docs/build-log.md. Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: everything the revamp screens need to store and calculate, with no UI yet. Tasks are still never marked done: a check-in is optional extra information and silence still counts as completed.

Design references (read the "Research note" card under each frame for the why):
- Past task check-in https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-76480 and Task Detail "How did it go" https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77599
- "Usually takes" hint https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-77359
- Todo when chips https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78173, Dump when + by when https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-78542
- Settings, Countdown & nudges https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-79688

Build:
1. New Supabase migration (never edit old ones):
   - task_checkins: id, user_id, task_id nullable, series_id nullable, occurrence_date date, outcome ('as_planned'|'skipped'|'ran_over'), actual_duration_min int nullable (required when ran_over, > 0), plus the standard columns (created_at, updated_at, deleted_at). One live check-in per task occurrence (unique where deleted_at is null). Check: task_id or (series_id and occurrence_date) is set.
   - todos: when_slot text nullable ('morning'|'afternoon'|'evening'|'any').
   - dump_tasks: when_slot text nullable ('morning'|'afternoon'|'evening'|'later'), due_date date nullable ("by when"; "This week" stores the week's last day per profiles.week_start).
   - profiles: countdown_format ('decimal'|'hm'|'off', default 'decimal'), evening_dump_enabled bool default true, new_week_prompt_enabled bool default true, checkin_enabled bool default true, slack_note_enabled bool default true, week_start ('monday'|'sunday', default 'monday') if it isn't there yet.
   - RLS and pgTAP tests for task_checkins like every other table, constraint tests for the new checks.
   - Extend seed.sql: a few check-ins (as planned, skipped, ran over for a repeating Gym task) and dump tasks with when/by when.
2. powersync/sync-rules.yaml: sync task_checkins; local schema and freezed models for the new table and columns.
3. Domain (pure Dart, fully unit tested with a fake clock):
   - CheckinRepository: record / change / clear a check-in for a task occurrence (works for single tasks and series occurrences).
   - Completion stats: for a date range return as planned / ran over / skipped / no check-in counts. A skipped task is no longer counted as completed in Charts; no check-in still counts as completed (decisions.md).
   - DurationHint: "usually takes" for a task title (case-insensitive) or series, from the last up to 10 occurrences with check-ins; only shown when there are at least 3 and the typical actual differs from the planned duration by 10 minutes or more. Return typical minutes (median, rounded to 5) and sample count.
   - SlackCalculator: available-but-unplanned time remaining today; flags "slack low" under 60 minutes (only when the day has planned tasks).
   - DayPhase: whether the last Fixed task of today has ended (wind-down).
   - FreshStart: true on the first open on a Monday (or the week_start day) and on the 1st of the month, once per period.
   - DumpFit: which waiting dump tasks fit into a given free block (uses the existing free-slot calculation; a dump task fits if its duration, when known, fits, untimed ones are listed but not counted).
   - Settings repository getters/setters for the new profile fields.
4. Record the new tables/columns in docs/build-log.md.

Out of scope: all UI. That's P12a-P14c.

Acceptance criteria:
- [ ] supabase db reset applies everything; pgTAP passes including cross-user tests for task_checkins.
- [ ] Check-ins sync offline-first through PowerSync like every other table (repository test against the local DB).
- [ ] Unit tests cover every domain service above, including midnight-crossing tasks, series occurrences, and a skipped task counting as not completed.
- [ ] No stored completed flag or stored totals anywhere.
- [ ] plan/runner/reports/P11.json is written and docs/build-log.md has a P11 entry.
~~~
