# P07a · Todo — Implementation Plan

## Scope & Decisions
- Build the production **Todo** tab (`/todo`) following the approved Figma **Main design** (`2157:49763` Todo, `2157:49788` Row menu, `2157:49816` Input, `2157:49841` Input filled, `2157:49899` Empty, `2157:49913` Header collapsed, `2180:73073` Overdue, `2183:74853` Dark Todo) and `docs/decisions.md`.
- **Deferred (D05):** Do **not** build Revamp R3 Todo (progress bar, "when" chips).
- **Non-negotiable invariants:**
  - Todos never appear on Home or Calendar and never change Fixed/Flexible/Available time.
  - Overdue is calculated from `date < today && done_at == null && deleted_at == null` via `lib/core/time/todo_rules.dart` using the injected `Clock` and `DayPolicy` (never stored).
  - Standalone `package:material_ui` only, zero `package:flutter/material.dart` imports.
  - Pure-Dart domain layer under `lib/features/todo/domain/`.
  - Privacy-safe analytics only (never log todo titles).
  - All tap targets `>= 44 px`, semantic labels on icon buttons, 200% text scale overflow-free.

## Architecture & Files

### 1. Data & Analytics
- `lib/features/todo/data/todo_repository.dart`:
  - Add `restoreTodo(String id)` (`SET deleted_at = NULL, updated_at = ?`) for Delete Undo.
  - Add `moveTodoToDate(String id, DateTime targetDate)` (normalizes date, assigns next `sort_order` in target date group, updates `date` and `updated_at`).
  - Add `updateTodoTitle(String id, String title)` for inline editing.
- `lib/core/analytics/planb_analytics.dart`:
  - Add privacy-safe `PlanBTodoAnalytics` helpers (`trackTodoCreated`, `trackTodoToggled`, `trackTodoEdited`, `trackTodoDeleted`, `trackTodoMoved`) logging only non-PII metadata (e.g., `date_bucket`: `today`/`tomorrow`/`future`/`past`, `is_done`, `was_overdue`) and never titles.

### 2. Domain (Pure Dart, no Flutter imports)
- `lib/features/todo/domain/todo_list_snapshot.dart`:
  - `TodoDateGroup`: immutable value object for one calendar date (`date`, `todos`, `overdueCount`, `isToday`, `isTomorrow`, `isOverdue`, `isPast`, `allDone`).
    - Ordering inside a group: unticked first, then ticked (or keep `sortOrder`/`createdAt` order — wait: Figma shows unticked rows first then ticked rows; let's sort by `isDone` false-first, then `sortOrder ASC`, then `createdAt ASC`, `id ASC` so ticking moves/groups cleanly, or keep `sortOrder ASC, createdAt ASC`? Let's keep `isDone` false-first, then `sortOrder`, `createdAt`, `id` so open items stay at the top of a date group just like Figma `Todo`!).
  - `TodoListSnapshot`: built from `(Iterable<TodoModel> todos, DateTime today)`:
    - Excludes soft-deleted todos.
    - Groups todos by normalized `dateOnly(todo.date)` in descending chronological order (`date DESC`: Future -> Tomorrow -> Today -> Past/Overdue newest-to-oldest).
    - Computes `overdueCount` via `overdueTodoCount(todos, today)` and `oldestOverdueDate` (the earliest date among overdue groups) using P04's `todo_rules.dart`.
    - `isEmpty`: true when zero active todos exist.
  - `formatTodoGroupHeading(DateTime date, DateTime today, {bool isOverdue})`:
    - Today -> `'Today · Tue, 15 Dec'`
    - Tomorrow -> `'Tomorrow · Wed, 16 Dec'`
    - Overdue past date -> `'Mon, 14 Dec · Overdue'`
    - Other same-year date -> `'Mon, 14 Dec'`
    - Other different-year date -> `'Mon, 14 Dec 2025'`
  - `formatTodoShortDate(DateTime date, DateTime today)`:
    - `'Mon, 8 Dec'` (or with year if different year) used in the `"from Mon, 8 Dec"` overdue banner and custom picked date chip.

### 3. Presentation & State (Riverpod 3 + `material_ui`)
- `lib/features/todo/presentation/todo_providers.dart` (+ `.g.dart`):
  - `todoStreamProvider`: watches `todoRepositoryProvider.watchTodos()`.
  - `todoListSnapshotProvider`: combines `todoStreamProvider` and `homeClockProvider.select((s) => s.date)` into `AsyncValue<TodoListSnapshot>` (automatically updates across midnight when clock ticks!).
  - `TodoUiController` / local state or notifier for collapsed date keys (`Set<String>` ISO dates), currently editing todo ID (`String?`), and CRUD action helpers (`addTodo`, `toggleTodo`, `editTodoTitle`, `deleteTodo`, `restoreTodo`, `moveTodoToDate`) with privacy-safe analytics + mobile light haptics on tick.
- `lib/features/todo/presentation/todo_header_sliver.dart`:
  - `SliverPersistentHeader` green collapsible header (`colors.sectionTodo`):
    - Always-pinned top row (`Todo` bold white title, optional compact tappable `"N overdue"` pill when collapsed & overdue > 0, and `PlanBAvatar` with sync status dot).
    - Smoothly collapsing hero section beneath: `"All Your Simple Todos\nIn One Place"` (`PlanBTypography.h5`, white) + `"Quick checklists to lighten your day!"` (`PlanBTypography.bodyMedium`, light white).
    - Collapses cleanly on scroll into the compact green bar matching Figma `Todo-HeaderCollapse` (`2157:49913`).
- `lib/features/todo/presentation/todo_overdue_banner.dart`:
  - Matches Figma `Todo-Overdue` (`2180:73073`) banner: soft error surface (`colors.colorsErrorLight`), warning icon, `"N overdue"`, `"from <oldest date>"`, `"Show"` action. Tapping expands the oldest overdue group (if collapsed) and smoothly scrolls it into view.
- `lib/features/todo/presentation/todo_date_section.dart`:
  - Collapsible date group wrapped in a `DragTarget<TodoModel>` so dropping a todo from another date updates its date and highlights the drop target while hovering.
  - Header row: formatted date title (`colors.textError` when `isOverdue`, `colors.textDefault` otherwise) + animated expand/collapse chevron (`>= 44 px` tap target).
- `lib/features/todo/presentation/todo_item_row.dart`:
  - Matches Figma `TodoTaskItem`:
    - `LongPressDraggable<TodoModel>` for drag-between-dates (works on mobile and desktop/web without fighting vertical scroll).
    - Custom crisp 20x20 rounded-square checkbox inside a `48x48` tap target (error border + subtle overdue badge when overdue; green/default checked square when ticked; triggers `HapticFeedback.lightImpact()` on mobile when ticking).
    - Title text (`PlanBTypography.bodyRegular`, muted + strikethrough when ticked; swaps inline to an auto-focused `TextField` + Save/Cancel icon buttons when editing).
    - `PlanBOptionsMenu` (`⋮`, `48x48` tap target) with `Edit` and destructive `Delete`.
- `lib/features/todo/presentation/todo_input_bar.dart`:
  - Pinned at the bottom of `TodoScreen` (directly above the bottom nav bar or keyboard).
  - Top row: borderless `TextField` with hint `"Add a todo"`, Enter submits (`onSubmitted`, works on web and mobile).
  - Bottom row: `PlanBChipSm('Today')`, `PlanBChipSm('Tomorrow')`, optional custom date `PlanBChipSm` when a third date is picked, calendar picker icon button (`>= 44 px`, opens `showDatePicker`), and `PlanBButton('Add', variant: PlanBButtonVariant.ghost)`.
  - Uses `colors.surfaceTertiaryLight2` in light mode and `colors.surfaceTertiaryDark` in dark mode with top hairline divider.
- `lib/features/todo/presentation/todo_screen.dart`:
  - Replaces `TodoPlaceholderScreen` in `lib/core/router/app_router.dart` (remove `todo_placeholder_screen.dart`).
  - `Column` containing `Expanded(child: CustomScrollView(...))` + pinned `TodoInputBar`.
  - Shows loading spinner, calm error + Retry, empty state (`PlanBEmptyState('Nothing logged yet', actionLabel: 'Add a Todo', onAction: _focusInput)`), or overdue banner + date sections + `PlanBFooter(tagline: PlanBFooter.todoTagline)`.
  - Shows Undo `SnackBar` on delete (`"Todo deleted"` + `"Undo"`).
  - Shows subtle `"Today"` / `"Tomorrow"` quick drop targets while dragging a todo so users can also move a todo onto Today/Tomorrow even if that date currently has no group.
  - Observes `AppLifecycleState.resumed` to sync `homeClockProvider` across overnight backgrounding.

## Verification & Testing Plan
1. **Unit tests** (`test/features/todo/domain/todo_list_snapshot_test.dart`):
   - Grouping, chronological descending order, intra-group ordering, date heading formatting (Today, Tomorrow, Overdue, same year, other year), overdue counts & oldest overdue date across midnight boundaries, soft-deleted exclusion.
2. **Offline SQLite repository tests** (`test/features/todo/data/todo_repository_crud_test.dart`):
   - Create, toggle done/undone (`done_at` set/cleared), inline title update, move to another date, soft delete + restore (Undo), PowerSync `ps_crud` offline queue verification, and proof that creating/editing/ticking todos has zero effect on `TaskRepository.watchDay` / `DayBudget` / Available time.
3. **Widget tests** (`test/features/todo/presentation/todo_screen_test.dart`):
   - Empty state (`Nothing logged yet` + `Add a Todo` focuses input), normal state, error/retry state.
   - Add via Today / Tomorrow / picked date and via Enter key.
   - Tick/untick checkbox persists `done_at`.
   - Inline edit + save/cancel; delete + Undo SnackBar restores row.
   - Collapsible date headers and collapsible green header on scroll.
   - Overdue banner `"N overdue"` scrolls to & expands oldest overdue group.
   - Midnight rollover with a fake clock (`FakeClock` at `23:59` -> advance past `00:00` -> `syncWithClock()` -> today's unticked todo becomes overdue, overdue count increments, header flips to Overdue, ticked todo does NOT become overdue).
   - Drag todo to another date group updates its date.
   - Todos never appear on Home or Calendar and never change Available time.
   - 200% text scale without overflow; tap targets `>= 44 px`; privacy-safe analytics verification (no titles logged).
4. **Golden tests** (`test/goldens/p07a_todo_goldens_test.dart` + update `test/goldens/p01/todo_*.png`):
   - Light & Dark goldens for: `normal`, `empty`, `overdue`, `input_open` (focused/filled), and `collapsed_header` (10 new P07a goldens + 6 updated P01 Todo shell goldens).
5. **Checks & Platforms:**
   - `dart format --output=none --set-exit-if-changed .`
   - `fvm flutter analyze` (zero warnings)
   - `fvm flutter test --timeout 120s`
   - Run/verify on Chrome (`--wasm`), iOS Simulator, and Android build (`apk --debug` or emulator if available).
