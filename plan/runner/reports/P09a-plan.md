# P09a · Charts — Implementation Plan

## Scope & Deferred Decisions
- **Goal:** Build the centre `/charts` tab with all MVP charts computed on-device from the local PowerSync SQLite database via P04's pure-Dart time & recurrence engine.
- **Approved Main Design Only:** Implements Figma Main design frames `Charts-Day` (`2175:70072`), `Charts-Week` (`2175:70312`), `Charts-Month` (`2176:70182`), `Charts-Labels` (`2176:70445`), `Charts-Patterns` (`2176:70608`), `Charts-Empty` (`2176:70822`), and `Dark-Charts-Day` (`2183:75165`).
- **Deferred (D08):** Revamp R6 (`2195:79069`: day radial, week intensity, weekly review) is explicitly excluded.

## Architecture

### 1. Dependencies & Data Layer
- Add `fl_chart` to `pubspec.yaml` and verify clean compilation on Android, iOS, and Web Wasm.
- Extend `DumpTaskRepository` (`lib/features/task_dump/data/dump_task_repository.dart`) with `watchClearedDumpTimestamps()` (watching non-deleted `dump_tasks` where `cleared_at IS NOT NULL`) so Charts can compute `"Dump tasks cleared"` counts for any week or month without ever counting dump tasks or todos as planned time.
- Reuse `TaskRepository.watchRange(from, addDays(to, 1))` so repeats are expanded, exceptions/cancellations applied, labels joined, and `countsTomorrow` midnight-crossing tasks are available for exact agreement with Home.

### 2. Pure-Dart Domain Layer (`lib/features/charts/domain/`)
Zero Flutter or `material_ui` imports; injectable `Clock` + `DayPolicy`:
- `charts_models.dart`:
  - `ChartsRangeKind` (`day`, `week`, `month`) and `ChartsSubView` (`overview`, `byLabel`, `patterns`).
  - `ChartsDateRange` (computes inclusive `[start, end]`, previous/next navigation, and Figma range header labels).
  - `LabelBreakdownEntry` (label id/name, `colourKey`, `minutes`, `taskCount`, `share`, `isNoLabel`).
  - `HourlyAvailabilityBin` (hour `0..23`, `busyMin`, `freeMin`, `busyFraction`).
  - `DayChartData` (`DayBudget`, `CompletionSummary`, `isPast`/`isToday`/`isFuture`, `labelBreakdown`, `hourlyBins`, `freeSlots`, `freeBlocksSummary`, `accessibilitySummary`).
  - `WeekDaySummary` (`date`, `weekday`, `budget`, `completion`, `isToday`, `isFuture`).
  - `WeekChartData` (totals `plannedMin`/`fixedMin`/`flexibleMin`/`availableMin`, `days[7]`, `totalCompletion`, `labelBreakdown`, `availableTrendInsight`, `patterns`, `clearedDumpCount`, `prevClearedDumpCount`).
  - `MonthWeekBucket` (`weekNumber`, `startDate`, `endDate`, `fixedMin`, `flexibleMin`, `availableMin`, `budgetMin`).
  - `MonthChartData` (`year`, `month`, `leadingEmptyCells`, `days`, `avgPlannedMin`, `avgFreeMin`, `fixedPercent`, `flexiblePercent`, `busiestDay`, `clearedDumpCount`, `prevClearedDumpCount`, `weeklyBuckets`, `labelBreakdown`, `patterns`).
  - `PatternCell` (`rowIndex` 0..5 for `6a, 9a, 12p, 3p, 6p, 9p`, `weekday` 1..7, `averageBusyFraction`, `sampleCount`), `PatternInsight` (`kind`, `title`, `subtitle`), `PatternsData` (`grid`, `insights`).
- `charts_service.dart`:
  - Pure-Dart `ChartsService` computing `computeDay`, `computeWeek`, `computeMonth`, `computeLabelBreakdown`, and `computePatterns` from resolved `DayTask`s, cleared dump timestamps, `now`, and `DayPolicy`.
  - Uses `DayBudget.compute`, `FreeSlots.compute`, and `computeCompletionSummary` directly so Day totals are mathematically identical to `HomeDaySnapshot`.
  - Enforces completion rule: `end time passed = completed`, untimed = end of day, future days = `completed = 0` (planned only).
  - Single-pass O(N) bucketing by date for fast Month computation (<1ms domain math, <16ms/frame UI render).

### 3. State & Providers (`lib/features/charts/presentation/charts_providers.dart`)
- `ChartsFilterState` + `ChartsFilterController` (Riverpod 3 `@riverpod`): tracks `rangeKind` (`day` / `week` / `month`), `subView` (`overview` / `byLabel` / `patterns`), and `anchorDate` (defaults to `homeClockProvider.date`). Includes `setRangeKind`, `setSubView`, `goPrevious`, `goNext`, `goToDate`, `goToToday`.
- `chartsRangeTasksProvider`: streams `TaskRepository.watchRange(range.start, addDays(range.end, 1))`.
- `chartsClearedDumpTimestampsProvider`: streams `DumpTaskRepository.watchClearedDumpTimestamps()`.
- `chartsViewSnapshotProvider`: derives memoized `DayChartData` / `WeekChartData` / `MonthChartData` using `ChartsService`, `homeClockProvider`, and `homeDayPolicyProvider`.

### 4. Presentation (`lib/features/charts/presentation/`)
All widgets import `package:material_ui/material_ui.dart`, use `tokens.dart` / `PlanBTheme` / `LabelColour` (no hardcoded colours/sizes/radii), enforce `>= 44 px` tap targets, handle 200% text scale cleanly, and include screen-reader summaries + tappable legends:
- `charts_screen.dart`: `PlanBTitleBar.brand` + `ListView` (`PageStorageKey('charts_tab_scroll')`, max width `640` centered) with header, `Day | Week | Month` segmented switcher, date navigation bar (`< label >` + quick jump to today), `Overview | By label | Patterns` chips (`PlanBChipSm`) on Week & Month, loading/error/empty states, active chart cards, and `PlanBFooter(tagline: PlanBFooter.chartsTagline)`.
- `widgets/charts_card.dart`: shared card container (`surfaceDefault` light / `surfaceTertiaryLight` `#1A1A1A` dark with `borderDefault` stroke, rounded 16px, title + subtitle header, and `Semantics` wrapper).
- `widgets/charts_segmented_control.dart` & `widgets/charts_date_navigator.dart`: accessible 44px-tall controls.
- `widgets/charts_empty_card.dart`: 140×140 empty ring (`0h planned`), `"No tasks planned yet"`, `"Add a few tasks and your charts will start to fill in."`, `+ New Task` CTA -> `/task/new`.
- `widgets/day_fixed_flexible_card.dart`: 28px rounded stacked allocation bar (Fixed / Flexible / Available + over-budget indicator) with tappable legend highlighting segments.
- `widgets/day_planned_completed_card.dart`: `fl_chart` `PieChart` 110×110 donut (`8/12 completed`, `67%`, future-day planned-only copy) with tappable legend & slice feedback.
- `widgets/day_by_label_card.dart`: sorted horizontal label progress bars (label colours + `"No label"` grey) with tappable rows showing share & task count.
- `widgets/day_hourly_availability_card.dart`: 24-hour busyness/availability bar strip (`CustomPainter` inside `RepaintBoundary` with tap hit-testing), `12 AM .. 12 AM` ticks, tappable `Busy`/`Free` legend, and `"Free blocks: ..."` summary.
- `widgets/week_kpi_row.dart`: 4 responsive KPI cards (`Planned`, `Fixed`, `Flexible`, `Free`).
- `widgets/week_time_allocation_card.dart`: `fl_chart` `BarChart` 7 stacked daily rods (`Fixed`/`Flexible`/`Available`) with bold-blue today label, touch readout, and tappable legend.
- `widgets/week_planned_completed_card.dart`: `fl_chart` `BarChart` 7 grouped rod pairs (`planned` light blue vs `completed` brand blue; future days planned-only) with tappable legend.
- `widgets/week_available_trend_card.dart`: `fl_chart` `BarChart` 7 green free-hours bars with hour labels above bars, tappable readout, and insight line.
- `widgets/month_heatmap_card.dart`: single `RepaintBoundary` + `CustomPainter` calendar heatmap (Monday-first grid, intensity-shaded Brand Blue cells, today border, tap-to-inspect day summary + `"View day"` shortcut) engineered for <4ms/frame rendering even for busy users.
- `widgets/month_summary_card.dart`: `"This month"` key-value card (`Avg planned per day`, `Avg free per day`, `Fixed vs Flexible`, `Busiest day`, `Dump tasks cleared`).
- `widgets/month_weekly_breakdown_card.dart`: `"Fixed vs Flexible by week"` horizontal stacked bars for Week 1..4/5 with tappable legend.
- `widgets/by_label_donut_card.dart`: `fl_chart` `PieChart` 200×200 donut (`131h planned`) + tappable label rows (colour swatch, name, duration, %) + `"Label colours come from Settings › Labels. Tasks without a label show in grey."` caption.
- `widgets/patterns_heatmap_card.dart` & `widgets/patterns_insights_card.dart`: 6×7 hour×weekday heatmap `CustomPainter` (with tap inspection + tappable legend) and deterministic `Insights` card (midweek Flexible insight, best free window, dump tasks cleared + period delta).
- Replace `ChartsPlaceholderScreen` in `lib/core/router/app_router.dart` and remove the placeholder file.

## Testing & Verification Plan
1. **Domain Unit Tests (`test/features/charts/domain/charts_service_test.dart`)**:
   - Known seed week hand-calculated numbers (daily & weekly Fixed/Flexible/Planned/Available, edited occurrence, cancelled occurrence, midnight-crossing sleep, untimed task, todos & dump tasks excluded from time, cleared dump counts).
   - Explicit Day chart == `HomeDaySnapshot` equality test.
   - Future day / future week planned-only completion test; past day 100% completion; untimed completion at end of day.
   - Month heatmap, weekly buckets, busiest day, and Patterns matrix & insights.
2. **Data & Widget Tests (`test/features/charts/presentation/charts_screen_test.dart`)**:
   - Real `:memory:` PowerSync SQLite agreement test verifying Home & Charts Day show identical totals and reactive updates on DB changes.
   - Switcher (`Day` / `Week` / `Month`), sub-view chips (`Overview` / `By label` / `Patterns`), date navigation `<` / `>`, empty state `+ New Task`, loading/error states, tappable legends, screen-reader `Semantics` summaries, and 200% text-scale overflow check.
   - Busy-user Month performance benchmark test (31 days × 10 tasks/day = 310 tasks, verifying build + paint frame timing well under 16 ms).
3. **Golden Tests (`test/goldens/p09a_charts_goldens_test.dart` + update `p01/charts_*.png`)**:
   - Light & Dark goldens for: Day, Week Overview, Month Overview, By label, Patterns, and Empty (12 new goldens) plus updated 6 `p01/charts_*.png` shell goldens.
4. **Cross-platform & Definition of Done**:
   - `dart format --output=none --set-exit-if-changed .`
   - `fvm flutter analyze` (zero warnings)
   - `fvm flutter test --timeout 120s`
   - Run/build verification across iOS Simulator, Chrome (`--wasm`), and Android (`apk --debug` / profile check).
   - Write `plan/runner/reports/P09a.json` and append P09a entry to `docs/build-log.md`.
