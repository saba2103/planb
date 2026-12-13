# P07b Implementation Plan · Task Dump and Voice Dump

**Branch:** `p07b-task-dump-voice`
**Scope:** Approved Main design only (`docs/figma-map.md`: Task Dump `2157:49366..2182:73289`, Voice Dump `2182:73409..2182:73971`, Dark Task Dump `2183:75025`). Revamp R4 (`2195:78392`) is explicitly excluded per deferred decision D06.

---

## 1. Architecture & Data Flow

### Pure-Dart Domain Layer (`lib/features/task_dump/domain/`)
Zero Flutter/`material_ui` imports; clock-injected for deterministic tests.
- **`dump_task_source.dart`** (existing): `DumpTaskSource.typed`, `DumpTaskSource.voice`.
- **`dump_list_snapshot.dart`** (new):
  - `ClearedDumpEntry`: pairs a cleared `DumpTaskModel` with its resolved linked `TaskModel?` or `TaskSeriesModel?` and computes a calm human summary of what it became:
    - Linked one-off task with time: `"Scheduled for Thu, 11 Dec · 4 PM"`
    - Linked one-off untimed task: `"Scheduled for Mon, 8 Dec"`
    - Linked repeating series: `"Scheduled · Daily · 9 AM"` / `"Scheduled · Every Mon, Wed · 10 AM"` (or without time if untimed)
    - Linked item later deleted: `"Cleared on 11 Dec"`
  - `DumpListSnapshot`: partitions non-deleted `DumpTaskModel` rows into:
    - `activeItems` (`cleared_at == null`, sorted by `sort_order ASC, created_at DESC`)
    - `clearedItems` (`cleared_at != null`, sorted by `cleared_at DESC`)
    - `clearedCount`, `isActiveEmpty`, `isCompletelyEmpty`.
  - Pure date/subtitle formatters:
    - `formatDumpAddedSubtitle(DumpTaskModel item, DateTime nowUtc, {required String timeZone})`: `"Added just now · by voice"` when `source == voice` and within 60s of `nowUtc`; otherwise `"Added on 12 Mar"` (plus `" · by voice"` for voice-sourced items).
    - `formatDumpClearedBannerDate(DateTime date)`: `"Thu, 11 Dec"`.
- **`voice_dump_models.dart`** (new):
  - `VoiceDumpPhase`: `idle`, `permission`, `listening`, `review`, `error`.
  - `VoiceDumpErrorKind`: `noSpeech`, `permissionDenied`, `networkRequired`, `unavailable`, `unknown`.
  - `VoiceDumpState`: immutable state (`phase`, `transcript`, `elapsed`, `soundLevel`, `errorKind`, `isStarting`).
  - `VoiceDumpService` abstract interface + `VoiceRecognitionError` + `VoicePermissionStatus` so Voice Dump state transitions and error handling are 100% unit- and widget-testable without real microphone hardware.

### Data Layer (`lib/features/task_dump/data/` & `lib/core/analytics/`)
- **`dump_task_repository.dart`** (extend existing):
  - Keep existing `watchDumpTasks`, `getDumpTask`, `createDumpTask`, `updateDumpTask`, `markCleared`, `softDeleteDumpTask`.
  - Add `watchAllDumpTasks()` (or use `watchDumpTasks(includeCleared: true)`) plus `watchClearedEntries()` / reactive provider joining active `tasks` and `task_series` so Cleared items always display up-to-date schedule details.
  - Add `createDumpTaskAtTop(...)`: inserts a new dump task with `sort_order = minActiveSortOrder - 1` (or `0` when empty) so new dumps appear at the top while preserving drag-to-reorder order.
  - Add `updateDumpTaskTitle(String id, String title)`: trims title and updates `updated_at`.
  - Add `reorderActiveDumpTasks(List<String> orderedIds)`: updates `sort_order` sequentially inside a single SQLite `writeTransaction`.
  - Add `restoreDumpTask(String id)`: clears `deleted_at` for Undo SnackBar support.
  - Add `countClearedDumpTasks()` (and `watchClearedDumpTaskCount()`): verifies cleared items are never deleted and remain counted for Charts/analytics.
- **`planb_analytics.dart`** (extend existing):
  - Add `PlanBDumpAnalytics` extension:
    - `trackDumpCreated({required DumpTaskSource source})` -> `dump_created` with `{'source': source.name}`
    - `trackDumpConverted({required bool isRepeating, required TaskKind kind})` -> `dump_converted` with `{'is_repeating': isRepeating, 'kind': kind.name}`
    - `trackDumpDeleted({required DumpTaskSource source, required bool wasCleared})` -> `dump_deleted` with `{'source': source.name, 'was_cleared': wasCleared}`
  - Wire `trackDumpConverted` in `TaskFormController.submit()` when `!state.isEdit && state.fromDumpId != null`.
  - Never include dump/task titles in any analytics call.
- **Voice Speech Engine & Platform Services (`lib/features/task_dump/data/`)**:
  - Add `speech_to_text` (`^7.3.0`) to `pubspec.yaml`.
  - `web_speech_support.dart` / `web_speech_support_stub.dart` / `web_speech_support_web.dart`: Wasm-safe `dart:js_interop` check for Web Speech API support (`SpeechRecognition` / `webkitSpeechRecognition` present AND not Brave/Firefox). Always returns `true` on iOS/Android, `false` on unsupported web browsers (Firefox, Brave).
  - `speech_to_text_voice_service.dart`: production `VoiceDumpService` backed by `speech_to_text`, mapping plugin errors (`error_permission`, `not-allowed`, `error_network`, `error_network_timeout`, `error_no_match`, `error_speech_timeout`, `error_not_available`, etc.) to `VoiceDumpErrorKind`. Never records or stores audio.
  - `system_settings_opener.dart`: lightweight `MethodChannel('app.planb/system_settings')` wired in `ios/Runner/AppDelegate.swift` (`UIApplication.openSettingsURLString`) and `android/.../MainActivity.kt` (`Settings.ACTION_APPLICATION_DETAILS_SETTINGS`), with safe web fallback (`false`, prompting browser address-bar guidance).

### Platform Configuration
- `ios/Runner/Info.plist`: add `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription`.
- `android/app/src/main/AndroidManifest.xml`: add `RECORD_AUDIO` permission and `<queries>` intent for `android.speech.RecognitionService`.

---

## 2. Presentation Layer

### Task Dump Screen (`lib/features/task_dump/presentation/`)
- **`task_dump_providers.dart`**:
  - `allDumpTasksStreamProvider` (active + cleared)
  - `dumpListSnapshotProvider` (combines `dump_tasks`, `tasks`, `task_series` into `DumpListSnapshot`)
  - `voiceDumpServiceProvider` & `voiceAvailableProvider` (hides mic when unavailable)
  - `systemSettingsOpenerProvider`
  - `TaskDumpActionsController`: `addDumpTask`, `editDumpTaskTitle`, `deleteDumpTask`, `restoreDumpTask`, `reorderActiveDumpTasks`.
  - `VoiceDumpController`: state machine managing `permission -> listening -> review -> saved / error`, elapsed timer (stopped cleanly on cancel/stop/dispose), live transcript updates, and sound-level reactivity.
- **`task_dump_screen.dart`**:
  - Orange pinned top bar (`colors.sectionTaskDump` `#FB8B28`, white `"Task Dump"` title + `PlanBAvatar` with sync dot) and collapsing orange hero banner (`"A Safehouse for\nyour Unplanned Tasks"` / `"Save it now. Plan it later!"`).
  - Active list (`cleared_at IS NULL`) with drag-to-reorder (`SliverReorderableList` / `ReorderableListView` using `ReorderableDelayedDragStartListener` on mobile & drag handle/press for smooth web/mobile reorder).
  - `DumpItemRow`: calendar-add leading button (48 px tap target -> opens Add to Calendar), title, `"Added on 12 Mar"` (or `"Added just now · by voice"`), optional subtle orange highlight card when just saved via voice, inline editing mode (Enter/Save/Escape/Cancel), and `⋮` `PlanBOptionsMenu` (`Add to Calendar`, `Edit`, `Delete`).
  - `ClearedDumpSection` (matching `2182:73289`): collapsible `"Cleared · <N>"` header + muted strikethrough cards with green check badge, `"Scheduled for <date> · <time>"` subtitle, and calendar icon linking to `/task/:id` (if still active).
  - Empty state (`PlanBEmptyState`: `"Nothing logged yet"` / `"Dump a task"` CTA focusing the input bar) and `PlanBFooter(tagline: PlanBFooter.taskDumpTagline)` (`"Your brain's second pocket!"`).
  - Calm loading and error states with Retry.
  - Bottom-pinned `DumpInputBar`: `"Dump a task"` title-only field, orange circular mic button (`>= 44x44`, hidden when `!voiceAvailable`), `"Add"` ghost button.
  - Toast/SnackBar confirmations:
    - After voice save: dark toast `"Saved to Task Dump"` with orange `"Undo"` (matching `2182:73846`).
    - After Add to Calendar conversion: dark toast `"Added to <date> · moved to Cleared"` with orange `"View"` (matching `2182:73289`), which expands and scrolls to Cleared.
    - After delete: `"Dump task deleted"` with `"Undo"`.
- **`voice_dump_sheet.dart`**:
  - Adaptive bottom sheet (phone) / centered dialog (tablet/desktop) rendering all 4 Voice Dump interactive states matching Figma (`2182:73496`, `73599`, `73739`, `73971`) in Light & Dark mode:
    - Permission explainer (`"Let Plan B use your microphone?"`, `"Allow microphone"`, `"Not now"`).
    - Listening (`"Listening…"` + red indicator + `0:04` timer, animated orange waveform bars, live transcript box, Cancel / Stop / Done buttons, `"Tap stop when you're done. Only text is kept."`).
    - Review (`"Review your dump task"`, editable outlined text box with edit icon, `"Edit anything we misheard before saving."`, `"Record again"`, `"Save to Dump"`).
    - Error (`"We didn't catch that"` / `"Microphone access is off"` / `"Voice needs a connection"` / `"Voice input isn't available"`, with `"Type instead"` + `"Try again"` or `"Open Settings"`).
- **Add to Calendar enhancement (`lib/features/tasks/presentation/create_edit_task_sheet.dart`)**:
  - When `launchArgs.fromDumpId != null`, display Figma `2182:73140` adaptations:
    - Header `"Schedule Dump Task"`,
    - Soft orange banner `"From Task Dump · added <date>"`,
    - Info strip `"Once scheduled, this dump task moves to Cleared and stays linked to the calendar task."`,
    - Primary button `"Add to Calendar"`,
    - Return scheduled `DateTime` via `router.pop(scheduledDate)` on save so Task Dump can show `"Added to <date> · moved to Cleared"` + `"View"`.
- **Router (`lib/core/router/app_router.dart`)**:
  - Replace `TaskDumpPlaceholderScreen` with `TaskDumpScreen` on `/dump` and delete `task_dump_placeholder_screen.dart`.

---

## 3. Verification & Testing Plan

1. **Unit tests (`test/features/task_dump/domain/`)**:
   - `dump_list_snapshot_test.dart`: active vs cleared partitioning, sort order, cleared summary formatting (timed task, untimed task, repeating series, deleted link), added subtitle (`Added on 12 Mar`, `Added just now · by voice`).
   - `voice_dump_controller_test.dart`: full state machine (permission explainer -> listening -> live partial transcript -> review -> edit -> save with `source='voice'`), error states (no speech, permission denied, network/offline, unavailable), cancel/dispose timer cleanup.
2. **Repository tests (`test/features/task_dump/data/dump_task_repository_test.dart`)**:
   - Real in-memory PowerSync SQLite (`:memory:`): create typed & voice dump tasks, reorder (`sort_order` persisted), edit title, soft delete + restore Undo, offline `ps_crud` queueing.
   - **Critical acceptance test:** converting a dump task to a one-off task and to a repeating series via `TaskRepository.createTaskAndClearDump` / `createSeriesAndClearDump` NEVER deletes it: `deleted_at IS NULL`, `cleared_at IS NOT NULL`, `cleared_task_id` / `cleared_series_id` linked, removed from active stream, present in cleared stream, and counted in `countClearedDumpTasks()`.
3. **Widget tests (`test/features/task_dump/presentation/task_dump_screen_test.dart`)**:
   - Empty state + focus input, normal list + add + inline edit + delete/Undo + drag-to-reorder, error state + retry.
   - Add to Calendar flow opening `CreateEditTaskSheet` with `fromDump`, saving -> item moves to Cleared with `"Added to ... · moved to Cleared"` toast and `"View"` expanding Cleared.
   - Voice Dump full flow: mic hidden when unavailable (Firefox/Brave), mic tap -> permission explainer -> listening -> live transcript -> review edit -> save (`source='voice'`) -> saved highlight & Undo toast.
   - Denied mic permission -> error state with `"Open Settings"` calling settings opener, and `"Type instead"` focusing typing input so typing still works.
   - Offline voice error message (`"Voice needs a connection"`) while offline typing still saves.
   - Analytics privacy test: `dump_created`, `dump_converted`, `dump_deleted` fire with zero titles.
   - 200% text scale overflow & `>= 44 px` tap targets check.
4. **Golden tests (`test/goldens/p07b_task_dump_goldens_test.dart` + updated `test/goldens/p01/dump_*.png`)**:
   - Light & Dark goldens for: active list, empty, cleared expanded, and each voice state (idle with mic, permission, listening, review, saved, error no-speech, error permission-denied).
5. **Checks & Platform Builds**:
   - `dart format --output=none --set-exit-if-changed .`
   - `fvm flutter analyze` (zero warnings)
   - `fvm flutter test --timeout 120s`
   - Web Wasm (`fvm flutter build web --wasm` + Chrome check), iOS Simulator (`fvm flutter build ios --simulator --no-codesign` + launch check), Android (`fvm flutter build apk --debug`).
