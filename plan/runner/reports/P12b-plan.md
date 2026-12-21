# P12b plan · Create Task and Task Detail revamp (R2)

Decision: D04. Figma: `2195:77359` (Fixed time nudge + usually takes), `2195:77479` (Leisure = Anytime), `2195:77599` (Task Detail: How did it go).

## Domain (pure Dart)
- `lib/features/tasks/domain/leisure_labels.dart`: `isLeisureLabel(LabelModel?)`. Labels have no leisure flag, so it matches the default names `Chill` and `Hobbies` (case-insensitive). PRODUCT-QUESTION: add a leisure flag to labels?
- `TaskFormState`: add `durationHint` (`DurationHint?`), `isLeisure` and `startTimeSetByUser`.

## Create / Edit Task (`task_form_controller.dart`, `create_edit_task_sheet.dart`)
1. **Fixed time nudge:** a Fixed task without a time shows "Boosts follow-through" next to the Time label, with the existing highlighted Start time box. It replaces the old "Fixed tasks work best with a time" line. Saving still works without a time.
2. **Usually takes:** on create, the controller loads past check-ins and their tasks from the local DB once (`CheckinRepository.getAllActiveCheckins` + `TaskRepository.getRange`) and builds `DurationHintSample`s. The hint is recomputed with `DurationHintCalculator.compute` (title or series id, current duration), debounced 400 ms while typing and immediately on duration change. The card shows "Your <title> tasks usually run 1h 20m", "Based on your last N · from “ran over” check-ins" (or "Based on your last N check-ins" when none ran over), and "Use 1h 20m", which sets the duration.
3. **Leisure = Anytime:** a Flexible task with a leisure label clears a start time that the user didn't pick in this form (a time pre-filled from launch args is treated as a default). The Time row shows "Leisure = Anytime" and the info line reads "Free time doesn’t need a timestamp. You can still add one." The user can still pick a time. Edit mode never auto-clears.
4. **Remind me helper:** Fixed shows "Default for timed Fixed tasks. Change it per task."; Flexible shows "Off by default for Flexible tasks." Behaviour is unchanged (picker sheet).
5. **Fits your day footer:** shown whenever a budget is computed (also for untimed tasks). Untimed Flexible tasks also show the Anytime or leisure info line. It's live because `_refreshScheduleFeedback` already runs on every edit.

## Task Detail check-in
- `taskDetailCheckinProvider(DayTask)` watches `CheckinRepository.watchCheckinForTask`.
- `TaskDetailActions.recordCheckin` and `clearCheckin` go through `CheckinRepository`, keyed by `(series_id, occurrence_date)` for repeats, so they never edit the series.
- `TaskDetailCheckinBlock` widget: "How did it go?" + "Optional", helper copy, and the chips ✓ As planned / Skipped / Ran over…. Ran over opens `TaskDurationPickerSheet` for the actual duration. The current answer is selected, and "Clear answer" removes it.
- Shown only when kind is Flexible, `hasTaskEnded` (zoned now), and `checkin_enabled` is on.

## Tests
- Widget tests: hint only with ≥3 samples; leisure default; check-in visible only for past Flexible tasks (hidden for Fixed, future, and setting off); change and clear a check-in (real in-memory PowerSync DB).
- Goldens `test/goldens/p12b/` for the three frames, light and dark. Regenerate affected p05b/p10a goldens.
- Completion rules unchanged (no check-in = completed); covered by existing P11 tests.

## Verify
`dart format`, `fvm flutter analyze`, `fvm flutter test --timeout 120s`; builds for web wasm, iOS simulator, Android APK.
