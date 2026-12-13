# P10a Implementation Plan · Tablet and Desktop/Web Layouts

## Goal
Make PlanB feel native on tablets (`600..1024 px`) and desktop/web (`> 1024 px`) across all 5 tabs (`Home`, `Calendar`, `Charts`, `Todo`, `Task Dump`), `Settings`, and task sheets, matching Figma Responsive (`Tablet 2184:75128` & `Desktop 2185:75142`), while keeping phones (`< 600 px`), phone landscape, and iPad/Android tablet split-screen solid, adding web keyboard shortcuts/accessibility/PWA polish, and preserving state & scroll position across breakpoint resizes.

## Architecture & Concrete Steps

### 1. Responsive Layout Primitives, Breakpoints & State-Preserving Shell
- Add `lib/core/widgets/responsive_layout.dart` defining `PlanBWindowClass` (`phone` `< 600`, `tablet` `600..1024`, `desktop` `> 1024`), `PlanBWindowClass.of(context)`, `PlanBResponsiveCard`, `PlanBPageTopBar`, and `PlanBMaxContentWidth` constants so text lines stay readable (`<= 680 px` for single-column prose/lists, `<= 1240 px` for two-pane dashboards).
- Refactor `PlanBAppShell` (`lib/core/widgets/app_shell.dart`) into a `ConsumerStatefulWidget` that holds a `GlobalKey` around `navigationShell` inside a single consistent `Scaffold(body: Row(children: [if (!isPhone) navChrome, Expanded(child: KeyedSubtree(key: _shellKey, child: navigationShell))]), bottomNavigationBar: isPhone ? PlanBBottomNavBar(...) : null)`. This guarantees resizing across `< 600` and `> 1024` never unmounts `navigationShell` or loses tab state / scroll position.
- Upgrade `PlanBNavRail` & `PlanBSideNav` (`lib/core/widgets/planb_nav_bar.dart`):
  - Keep canonical 5-tab order from `docs/decisions.md` (`Home`, `Calendar`, `Charts`, `Todo`, `Task Dump`) and add a `Settings` nav item below them (matching Figma Responsive frames; highlights when on `/settings`).
  - Wire live `Todo` overdue badge (`N overdue` when `> 0`) and `Task Dump` active count badge (`N` when `> 0`) on `PlanBSideNav`.
  - Wire live `HomeCountdownClock` into the dark `"Hours left today"` card on `PlanBSideNav` (replacing the P01 static `'24.00000'` placeholder; hides gracefully when viewport height is very short such as landscape/split-screen to prevent overflow).
  - Add short-height landscape/split-screen protection to `PlanBNavRail` so `667×375` and `844×390` never overflow.
  - Ensure visible hover states & keyboard focus rings on all rail/side-nav/bottom-nav items.

### 2. Web Polish: Focus Rings, Button Hover States, Keyboard Shortcuts, Page Titles & PWA Assets
- **Button hover & focus rings**: Upgrade `PlanBButton` (`lib/core/widgets/planb_button.dart`) to use `FocusableActionDetector` with `ActivateIntent`, keeping Figma Button atom hover/pressed/disabled states and adding a clear keyboard focus ring; set `focusColor` and `hoverColor` in `buildPlanBThemeData` (`lib/core/theme/planb_theme.dart`) so all `InkWell`s/chips/cards show crisp hover & focus feedback. Ensure right-click (`BrowserContextMenu`) is never disabled.
- **Keyboard shortcuts**: Add `lib/core/widgets/keyboard_shortcuts_host.dart` + lightweight Riverpod focus/navigation triggers (`lib/core/router/app_shortcuts_provider.dart`):
  - `N`: push `/task/new` (pre-filling Calendar's selected date when on Calendar).
  - `T`: go to `/todo` and request focus on the Todo input bar.
  - `D`: go to `/dump` and request focus on the Task Dump input bar.
  - `ArrowLeft` / `ArrowRight`: move selected day `-1` / `+1` day when on Calendar.
  - `Esc`: dismiss active modal sheet/dialog via `Navigator.maybePop()`.
  - Strictly suppressed whenever focus is inside any `EditableText` (except `Esc` which closes dialogs/sheets).
- **Per-route page titles**: Add `PlanBRouteTitle` (`Title` widget) on every route in `lib/core/router/app_router.dart` (`Home · PlanB`, `Calendar · PlanB`, `Charts · PlanB`, `Todo · PlanB`, `Task Dump · PlanB`, `New Task · PlanB`, `Edit Task · PlanB`, `Task Detail · PlanB`, `Settings · PlanB`, etc.).
- **Favicon & PWA manifest**:
  - Generate crisp PlanB Brand icons (`web/favicon.svg`, `web/favicon.png`, `web/icons/Icon-192.png`, `web/icons/Icon-512.png`, `web/icons/Icon-maskable-192.png`, `web/icons/Icon-maskable-512.png`) styled from Figma Brand (`2157:48494`, Montserrat Bold `P/B` mark on Brand Blue `#002DFF`).
  - Update `web/manifest.json` (`name: "PlanB"`, `short_name: "PlanB"`, `theme_color: "#002DFF"`, `background_color: "#002DFF"`, `orientation: "any"`, `display: "standalone"`, `id: "/"`) and `web/index.html` (`<html lang="en">`, responsive `<meta name="viewport">`, `<meta name="theme-color" content="#002DFF">`, SVG+PNG favicons, Apple touch icon).

### 3. Responsive Multi-Pane Screens (Matching Figma Tablet 834 & Desktop 1440)
Every screen keeps its `ScrollController` and local UI state (`State` fields / Riverpod controllers) in a single widget `State` across phone/tablet/desktop so resizing never resets scroll offset or state.
- **Home (`lib/features/home/presentation/home_screen.dart` + `home_responsive_views.dart`)**:
  - Phone (`< 600`): unchanged P05a mobile console.
  - Tablet (`600..1024`, `PlanB/Tablet-Home`): Top bar (`Today` + date + `+ New Task` + bell->Settings), Countdown hero card (Hello + ticking decimal hours + 24h Fixed/Flexible/Available bar + OverBudget banner if over 24h), 2-column mid row (`Planned today` interactive donut + label breakdown | `Up next` upcoming tasks & free slots), bottom embedded day timeline (`CalendarHourGrid` + Anytime + Counts Tomorrow + `PlanBFooter`).
  - Desktop (`> 1024`, `PlanB/Desktop-Home`): Top bar (time-of-day greeting + date + `+ New Task` + bell), 2-pane dashboard (Left ~62%: Countdown hero card + today's interactive Calendar day grid with Anytime & Counts Tomorrow; Right ~38%: `Planned today` donut & legend card + live `Todos` quick card with overdue/today ticks & inline quick add).
- **Calendar (`lib/features/calendar/presentation/calendar_screen.dart` + `calendar_week_grid.dart` + `calendar_day_agenda_card.dart`)**:
  - Phone (`< 600`): unchanged P06 mobile calendar.
  - Tablet (`600..1024`, `PlanB/Tablet-Calendar`): Top bar + full-width 7-day Mon–Sun week strip with coloured label dots + 2-column split (Left: 24h `CalendarHourGrid` + Anytime strip; Right: Selected day agenda list with coloured left bar, Completed/Fixed/Flexible pills, and midnight-crossing note).
  - Desktop (`> 1024`, `PlanB/Desktop-CalendarWeek`): Top bar + `Day | Week | Month` segmented view switcher + `Today` / `<` / `>` buttons. `Week` renders a 7-column Mon–Sun 24h grid powered by `calendarWeekSnapshotProvider` (`taskRepositoryProvider.watchRange(monday, nextMonday)`), `Day` renders the 2-column grid + agenda split, and `Month` renders an interactive 7-column calendar month grid jumping to any tapped day. Keyboard Left/Right arrows move days.
- **Todo (`lib/features/todo/presentation/todo_screen.dart`)**:
  - Phone (`< 600`): unchanged P07a mobile Todo.
  - Tablet (`600..1024`, `PlanB/Tablet-TodoDump`): `"Todo & Task Dump"` side-by-side 2-column workspace (Left: interactive Todos card with overdue/today/tomorrow sections & inline `TodoInputBar`; Right: live companion Task Dump card with quick capture, conditional voice mic, `Schedule` buttons, and Cleared section).
  - Desktop (`> 1024`, `PlanB/Desktop-Todo`): Top bar (`Todo`, summary subtitle, `+ Add Todo`, bell) + 2-pane layout (Left ~65%: `All todos` grouped-by-date card with inline `TodoInputBar`; Right ~35%: interactive `Filter` chips card `All / Today / Overdue / Upcoming / Done`, `This week` Done/Open/Overdue counts card, and calm `Todos vs tasks` explainer card).
- **Task Dump (`lib/features/task_dump/presentation/task_dump_screen.dart`)**:
  - Phone (`< 600`): unchanged P07b mobile Task Dump.
  - Tablet (`600..1024`, `PlanB/Tablet-TodoDump`): `"Todo & Task Dump"` side-by-side 2-column workspace (Left: interactive Task Dump card; Right: live companion Todos card).
  - Desktop (`> 1024`, `PlanB/Desktop-TaskDump`): Top bar (`Task Dump` + subtitle + bell) + 2-pane layout (Left ~56%: `Waiting · N` card with orange quick capture + mic, selectable active rows with `Schedule` buttons & orange active highlight, and collapsible `CLEARED · M`; Right ~44%: inline `Schedule dump task` panel embedding `CreateEditTaskSheet` pre-filled for the selected dump task!).
- **Charts (`lib/features/charts/presentation/charts_screen.dart`)**:
  - Phone (`< 600`): unchanged P09a mobile Charts.
  - Tablet (`600..1024`, `PlanB/Tablet-Charts`) & Desktop (`> 1024`, `PlanB/Desktop-Charts`): Clean top bar + `Day | Week | Month` segmented control + `< date >` navigator + multi-card responsive grid composing all P09a chart cards (Planned vs Completed, Fixed vs Flexible, Time by label, Busiest hours heatmap + insights, Time allocation, Available trend, Month heatmap & weekly breakdown) with zero invented data.
- **Settings (`lib/features/settings/presentation/settings_screen.dart` + `settings_responsive_shell.dart`)**:
  - Phone (`< 600`): unchanged P09b mobile Settings.
  - Tablet (`600..1024`, `PlanB/Tablet-Settings`) & Desktop (`> 1024`, `PlanB/Desktop-Settings`): Hosted beside `PlanBNavRail` / `PlanBSideNav` (with `Settings` highlighted) in a master-detail two-pane layout (Left: Profile + Planning + App + About + Account master list with selected tint; Right: inline live detail panel for `Labels`, `Daily routine`, `Appearance` with Light/Dark preview cards, or `Notifications`).
- **Task Sheets (`lib/features/tasks/presentation/task_sheet_page.dart`)**:
  - Add `PlanBDesktopSheetPresentation` (`dialog` for Create/Edit Task matching Figma `2186:75834` `maxWidth: 560`; `sidePanel` for Task Detail `width: 480`).
  - Wire `Esc` key to close sheets/dialogs reliably.
  - Support `embeddedInPanel: true` on `CreateEditTaskSheet` for Desktop Task Dump's inline `"Schedule dump task"` right pane.

### 4. Verification, Tests, Goldens & Lighthouse
1. Run `dart run build_runner build --delete-conflicting-outputs` for any new Riverpod providers.
2. Unit tests for pure-Dart responsive domain helpers (`CalendarWeekSnapshot`, `TodoFilterKind` / weekly stats, route title mapper).
3. Widget tests (`test/core/widgets/responsive_and_web_polish_test.dart`):
   - Resizing across `390 -> 834 -> 1440 -> 834 -> 390` on Home, Calendar, Charts, Todo, Task Dump preserves scroll offset & screen state (e.g., selected calendar date, typed todo/dump draft).
   - Keyboard shortcuts: `N`, `T`, `D`, `ArrowLeft`/`ArrowRight` on Calendar, `Esc` closes sheets, and shortcuts do NOT fire while typing in a `TextField`.
   - Button hover & keyboard focus ring states.
   - Route `Title` updates per tab/route.
   - Zero overflow on phone landscape (`667×375`, `844×390`), tablet split-screen (`410×1024`, `600×1024`, `768×1024`), tablet portrait/landscape (`834×1194`, `1194×834`), and desktop (`1025×768`, `1440×1024`).
4. Golden tests:
   - `test/goldens/p10a_responsive_goldens_test.dart`: rich-data goldens for every tab (`Home`, `Calendar`, `Charts`, `Todo`, `Task Dump`) + `Settings` + `Create Task` dialog at `834×1194` and `1440×1024` in Light and Dark.
   - Update `test/goldens/p01/*_834w.png` and `*_1440w.png` where responsive tab layouts changed.
5. Quality gates:
   - `dart format --output=none --set-exit-if-changed .`
   - `fvm flutter analyze` (zero warnings)
   - `fvm flutter test --timeout 120s` (all tests green)
6. Cross-platform builds & Lighthouse:
   - `fvm flutter build web --wasm` -> serve locally & run Lighthouse (`npx lighthouse`) checking PWA and Accessibility scores `>= 90`!
   - Verify live on Chrome (`flutter run -d chrome --wasm`, ended cleanly), iOS Simulator (`iPhone 18 Pro`), and Android debug APK (`flutter build apk --debug`).
7. Write `plan/runner/reports/P10a.json`, append P10a entry to `docs/build-log.md`, and make final commit.
