# P12a-fix plan · Slack suggestions open the edit screen

1. **Typed prefill**: add `TaskEditPrefill` (durationMin?, date?) in `task_form_controller.dart` with `toQueryParameters()` / `fromQueryParameters()` (keys `prefillDuration`, `prefillDate`). `TaskFormLaunchArgs.edit` takes an optional `prefill`; `/task/:id/edit` parses it from the query, so it survives a web refresh. No titles in the URL.
2. **Controller**: after `_loadEditTarget` loads the task, apply the prefill (duration clamped, date) on top of the saved values. Nothing is written until `submit()`; repeating tasks still get the normal scope choice.
3. **Home**: slack chip tap → analytics (no title) → push `/task/<id>/edit?date=<occ>&prefillDuration=…` or `&prefillDate=<tomorrow>`. Remove `shortenFlexibleTask`, `moveFlexibleTaskToTomorrow`, `_mutateFlexibleTask`, the unused `HomeActionOutcome.editedTask*` fields, and the slack Undo SnackBar. Check-in Undo stays.
4. **Q29**: `shouldShowPayoff` already hides the card when the countdown is off or during wind-down. Add widget tests for both; drop the Q29 PRODUCT-QUESTION comment (no Q30 comment exists).
5. **Tests**: widget tests for both suggestions (right value filled in), cancel writes nothing, save writes the change, a repeating task asks for scope; router parsing; goldens light/dark of the edit screen opened from a suggestion. Existing Home goldens must stay unchanged.
6. Format, analyze, test, then builds for web/iOS/Android, then report and build-log entry.
