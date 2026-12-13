# P05a · Home: the daily time console — Implementation Plan

## Goal
Replace the P01 `HomePlaceholderScreen` with the production **Home** tab matching the approved Figma Main design (`2157:49087`, `2157:49105`, `2157:49123`, `2157:49141`–`49195`, `2180:72134`, `2180:72619`, Dark `2183:73961`, and Molecules `2157:48049`), driven by live reactive data from P03 PowerSync repositories and P04 pure-Dart domain calculations.

## Deferred Decisions & Scope
- **D03 (R1 Home revamp)** is deferred: build only the approved main design (no countdown payoff, slack warning, wind-down, past-task check-in, or Monday fresh start).
- Out of scope: Create/Edit Task form (P05b) and Task Detail sheet (P06) — route placeholders (`/task/new` with pre-fill query params, `/task/:id` with optional `date` param) are wired so taps from Home work end-to-end.

## Architecture

### 1. Pure-Dart Domain Layer (`lib/features/home/domain/`)
Zero Flutter/`material_ui` imports; 100% unit-tested:
- `home_donut_selection.dart`:
  - `HomeDonutMode` (`planned`, `available`, `fixed`, `flexible`) with `next` cycling order.
  - Sealed `HomeDonutSelection`: `HomeDonutSummarySelection(mode)`, `HomeDonutTaskSelection(task)`, `HomeDonutFreeSlotSelection(slot)`.
  - `HomeDonutCenterData` (title, accent tone/label colour key, duration minutes, subtitle, optional unplaced label).
- `home_day_snapshot.dart`:
  - `HomeTimelineSegment` (startMinute, endMinute, labelColourKey, isCountsTomorrow, task, kind) for both the Mini 24h timeline bar and the Today donut.
  - Sealed `HomeListEntry`: `HomeTaskListEntry(DayTask)` and `HomeFreeSlotListEntry(FreeSlot)`.
  - `HomeDaySnapshot.build({date, tasks, activeDumpTaskCount, policy})` computed strictly from P04's `DayBudget.compute` and `FreeSlots.compute`:
    - Separates `timedTasks`, `untimedTasks`, `countsTomorrow`, `flexibleTasks`, `freeSlots`.
    - Builds interleaved chronological `timelineEntries` (`timedTasks` + `freeSlots`).
    - Builds `timelineSegments` (clamping `startMinute < 0` on today to `0..endMinute` and placing `countsTomorrow` at `1440 + startMinute .. 1440` faded; sorted so shorter overlapping Flexible segments draw on top and win hit-testing).
    - Resolves `donutCenterData(selection)` (including `"<N> Tasks"`, `"<dur> unplaced"`, `"<K> in Task Dump"`, label total + range on task arc tap, and slot length + range on free arc tap).
  - Pure-Dart date helpers (`formatHomeDate` -> `"28 December, 2024"`, `weekdayName` -> `"Wednesday"`).

### 2. Shared Widget Extensions (`lib/core/widgets/`)
- `PlanBTaskListItem`: add optional `bool isHighlightedFreeSlot = false` (Brand Blue `#002DFF` surface, white text/icon, white duration chip for the empty-day `"Add New Task · 24H · 12 AM – 12 AM"` CTA matching Figma `2157:49123`) and `bool isSubtleCard = false` / `bool isSecondaryTimeLabel = false` (for the `"Anytime today"` rows with `"No time set"` matching Figma `2180:72134`) so Home reuses `PlanBTaskListItem` everywhere.

### 3. Routing & Placeholder Sheets (`lib/core/router/app_router.dart`, `lib/features/tasks/presentation/`)
- Replace `HomePlaceholderScreen` at `/home` with `HomeScreen`.
- Add root-navigator routes:
  - `/task/new` (`CreateTaskPlaceholderScreen` reading `date`, `start`, `duration`, `title`, `fromDump` query params).
  - `/task/:id` (`TaskDetailPlaceholderScreen` reading `:id` and optional `date` query param).
- Wire `PlanBAppShell` tablet/desktop `+ New Task` buttons to `/task/new`.

### 4. Reactive Riverpod State (`lib/features/home/presentation/home_providers.dart`)
- `homeLiveTickerEnabledProvider` (`bool`, default `true`; overridable in tests).
- `homeNowProvider`: tracks current `(date, minuteOfDay)` in the profile's `DayPolicy`, updates on minute boundaries and immediately on midnight rollover (also triggerable from the countdown ticker when midnight passes).
- `homeTasksStreamProvider`: watches `taskRepositoryProvider.watchRange(today, addDays(today, 1))` so today's tasks and tomorrow's midnight-crossing `countsTomorrow` tasks update live.
- `activeDumpTaskCountProvider`: watches `dumpTaskRepositoryProvider.watchDumpTasks()` and emits the active count.
- `homeDaySnapshotProvider`: derives `AsyncValue<HomeDaySnapshot>`.
- `homeDonutSelectionProvider`: manages donut mode/arc selection and resets gracefully if a selected task/slot disappears on live update.

### 5. Home Presentation Components (`lib/features/home/presentation/`)
All styling from `tokens.dart` and `context.planBColors` (zero hard-coded colours, font sizes, radii, or spacing); `package:material_ui` only:
- `home_countdown_clock.dart`: isolated `Ticker`-driven `StatefulWidget` wrapped in a `RepaintBoundary`, with `WidgetsBindingObserver` pause/resume on app lifecycle changes, computing `formatHoursLeftToday(clock.now(), policy: policy)` directly from the real `Clock`, only updating its `ValueNotifier<String>` when the 5-decimal string changes, and invoking `onMidnightCrossed` when the calendar date advances.
- `home_greetings_bar.dart`: `"Hello,\n<display_name>!"` + `HomeCountdownClock` + `"hours left today"`, stacking cleanly at `>= 1.5x` text scale.
- `home_duration_strip.dart`: formatted date header + 36px 24h budget bar (red Fixed, yellow Flexible, `HatchedFill` Available; handles Over-24h cleanly) + legend (`<dur> Fixed · <dur> Flexible · <dur> Available`, using `"Flexible"` everywhere).
- `home_mini_timeline.dart`: 8px mini 24h timeline bar (`CustomPainter`) coloured by timed tasks' label colours, faded `countsTomorrow` blocks, and 16px vertical `now` marker.
- `home_over_budget_banner.dart`: `"Over by <dur>"` error-tinted card matching Figma `2180:72619`, listing Flexible task chips that open Task Detail on tap.
- `home_donut_chart.dart`: `"TODAY"` divider + custom-painted 240px donut (`HatchedFillPainter.paintHatchedPath` for empty time, label-coloured arcs, faded `countsTomorrow` arcs, selection dimming, real-clock `now` needle + positioned time pill chip, tap hit-testing on centre vs task arcs vs free arcs, fitted centre `PieData` showing mode/label, split-size duration, task/dump count or range, and optional `"<dur> unplaced"` line).
- `home_screen.dart`: top-to-bottom composition with `PlanBTitleBar.brand`, scrollable `ListView(key: PageStorageKey('home_tab_scroll'))`, Today's timed list + `"Add New Task"` free slots, `"ANYTIME TODAY"` group, `"TONIGHT · COUNTS TOMORROW"` faded dashed card with weekday caption, `PlanBFooter(tagline: PlanBFooter.homeTagline)`, calm error/loading states, and comfortable max-width centering on tablet/desktop.

## Verification & Testing Plan
1. **Unit tests (`test/features/home/domain/home_day_snapshot_test.dart`)**:
   - Empty day, normal day, seed-data day, untimed tasks, midnight-crossing sleep (wake-up day vs evening-before `countsTomorrow`), overlapping Flexible tasks, over-24h budget, and every donut selection mode/cycle/hit-test state.
2. **Widget tests (`test/features/home/presentation/home_screen_test.dart`)**:
   - Full seed-data agreement test (using an in-memory PowerSync SQLite DB populated with `supabase/seed.sql` data) verifying `DayBudget`, duration strip legend, mini timeline, donut centre & arc taps, and task/free-slot list all match identically.
   - Donut cycling (`Planned -> Available -> Fixed -> Flexible -> Planned`), task arc tap, free arc tap, Available dump count (`"N in Task Dump"`).
   - Free slot tap -> navigates to `/task/new` with pre-filled `date`, `start`, `duration`; task tap -> navigates to `/task/:id`.
   - Countdown ticker isolation test: verifies `RepaintBoundary` isolates repaints and ticking does not rebuild `HomeScreen` or repaint `HomeDonutChart`; verifies lifecycle pause/resume; verifies midnight rollover updates date and re-queries tasks.
   - Midnight-crossing sleep on wake-up day vs evening before (faded + excluded from minutes).
   - Loading, error (with retry), empty, normal, untimed, and over-24h states.
   - 200% text scale (`TextScaler.linear(2.0)`) overflow test across states.
3. **Golden tests (`test/goldens/p05a_home_goldens_test.dart`)**:
   - Light and dark goldens for `empty`, `normal`, `untimed` (with `countsTomorrow`), and `over24h` states (8 goldens in `test/goldens/p05a/`).
   - Update `test/goldens/p01_goldens_test.dart` (deterministic clock + disabled live ticker for `/home` snapshots) and `test/app_test.dart` / `test/core/router/app_shell_test.dart`.
4. **Static checks & Platforms**:
   - `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test`.
   - Run on iOS Simulator (including profile-mode / frame-time check & repaint rainbow check), Chrome (`flutter run -d chrome --wasm` + `flutter build web --wasm`), and Android (emulator if available, else `flutter build apk --debug`).
5. **Reporting**:
   - Write `plan/runner/reports/P05a.json` and append P05a entry to `docs/build-log.md`.
