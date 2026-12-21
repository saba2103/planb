# P14b plan · Charts revamp (R6, D08)

Figma read: R6 section `2195:79069`, Day radial `2195:79079`, Week intensity `2195:79284`, Weekly review `2195:79498`, research notes `2199:78991`, `2199:78996`, `2199:79001`.

## Domain (pure Dart, fake clock)
New `lib/features/charts/domain/charts_revamp.dart`:
- `DayRadialData` / `RadialSlice`: timed tasks of the day clamped to 0..1440, plus the evening part of tomorrow's midnight-crossing tasks. Also the untimed count and minutes, time passed today (`nowMinute`, today only), and "still ahead" (the rest of the day for today, otherwise planned time).
- `WeekIntensityData`: 8 rows of 3-hour blocks (midnight at the top) × 7 days, with Fixed, Flexible and Free fractions from merged intervals. Includes the evening spill of crossing tasks. Plus one insight line for each layer.
- `PlanRealismData`: % of checked tasks that ran as planned (as planned / (as planned + ran over + skipped)), and the most over-running repeat. That is the series with the most `ran_over` check-ins this week, with "ran over R of N" (N = checked-in occurrences). The typical duration comes from `DurationHintCalculator` over 12 weeks of history and only shows when it runs longer.
- `WeeklyReviewData` (the previous week): planned minutes, dump tasks placed (cleared count), % as planned, "Repeats you kept" (Flexible series only: kept = ended and not skipped, skipped = Skipped check-in, plus a dot list), and insights (reuses `computePatterns`).
- Wired into `ChartsService`: `DayChartData.radial`, plus `WeekChartData.intensity / realism / weeklyReview`. For the Week range, the fetch window starts 84 days before the week (`ChartsDateRange.fetchStartDate`) so history and last week are available. Week aggregates still use in-range days only.

## Presentation
- Day: `DayRadialCard` (CustomPainter, tap a slice → readout, legend by label + Free, inner ring for today), `CompletionSplitCard` (as planned / ran over / skipped / no check-in bar + copy), then the existing By label and Available time by hour cards. The Fixed/Flexible donut card leaves Day (not in the R6 frame).
- Week Overview: weekly review section (when the week is the current week and today is Monday, or opened via `/charts?review=week`), then the KPI row, `WeekIntensityCard` (CustomPainter, one filter chip at a time, Flexible default), time allocation, `WeekRealismCard` ("Plan 1h 20m" → confirm dialog → the series duration updates from today on via `SeriesEditor` thisAndFollowing), and the available trend. The Week planned-vs-completed bar card is replaced by the realism card.
- Weekly review: hero card (three numbers, "Plan this week" → `/dump/review?scope=week`, "N dump tasks waiting" → `/dump`), "Repeats you kept" ("Phase 4 preview" label, forgiving copy, no streak storage), and the Insights card (extracted shared `ChartsInsightsCard`).
- Month: P09a layout plus `CompletionSplitCard` with month check-in stats.
- Home fresh-start card: add a "Last week" pill → `/charts?review=week`.
- Tablet/desktop: the same cards in the existing pair rows.
- Every card has a `semanticsSummary`.

## Tests
- Unit: radial (midnight crossing, overlap, untimed), intensity (layers, crossing, free), realism (skipped vs no check-in, series occurrences, typical), weekly review (kept/skipped, previous week, dump placed), 90-day perf (< 300 ms compute).
- Widget: day/week/review/month states, dialog confirm updates the series (in-memory PowerSync), 200% text.
- Goldens: day, week, weekly review × light/dark × phone/tablet/desktop. Regenerate the affected P09a/P10a/P12a goldens.
