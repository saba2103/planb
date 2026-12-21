# P13a · Todo revamp (R3) · plan

Figma: Progress `2197:78701`, When chips `2197:78708` (R3 section `2195:77991`).

## Domain (pure Dart)
- `lib/features/todo/domain/todo_progress.dart`: `TodoProgress` (done, total, remaining, `TodoProgressStage` justStarted / halfway / oneLeft / allDone, calm message per stage). Built only from todos dated today; overdue (past-dated) todos never count.
- `TodoWhenSlot`: add `sortRank` (morning 0, afternoon 1, evening 2, any 3, none 4) and chip label "Any time".
- `TodoListSnapshot`: within a date group sort unticked first (existing), then by when rank, then manual order (`sort_order`, `created_at`, `id`). Expose `todayProgress` (null when today has no todos).

## Presentation
- `TodoProgressCard`: "2 of 4 done · 2 to go today", green bar, stage message. Phone list top and wide todos card.
- `TodoWhenChips`: "When will you do it? Optional" + Morning / Afternoon / Evening / Any time (tap again to clear). Shown in `TodoInputBar` while the input is focused, has text, or a when is picked. Reset after add.
- `PlanBChipSm`: optional `selectedColor` so the chips use the Todo green.
- `TodoItemRow`: small when tag next to the title; inline editor gets the when chips so editing can change it.
- Controller: `addTodo(whenSlot:)`, `editTodo(todo, title, whenSlot)` using existing repo `updateTodoWhenSlot`.
- Todos still never touch Home / Available time (no change to those providers).

## Tests
- Unit: progress stages and counts, overdue excluded; when sorting.
- Widget (fake clock): progress counts across midnight; when sorting order on screen; add with a when chip; edit changes when.
- Goldens light/dark: progress just started / halfway / one left / all done, input with chips.
