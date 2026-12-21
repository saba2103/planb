import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/presentation/create_edit_task_sheet.dart';
import 'package:planb/features/tasks/presentation/task_detail_sheet.dart';
import 'package:planb/features/todo/data/todo_repository.dart';

import 'test_harness.dart';

/// End-to-end integration suite covering all 7 release-gate flows from P10b:
/// 1. Sign in (test account)
/// 2. Onboarding (8 steps -> Home with pre-filled Sleep + Routine tasks)
/// 3. Create a timed Fixed task
/// 4. Create a repeating task and edit "This and following tasks"
/// 5. Add and tick a todo
/// 6. Dump a task and convert it to a scheduled task
/// 7. Offline create then sync (SQLite `ps_crud` -> remote upload flush)
/// + Privacy assertion: PostHog analytics events fire across flows with zero
///   user-authored titles in any property.
void main() {
  // Home stays mounted behind the task sheet and shows the same words
  // ("Fixed", "Flexible"), so form finders must be limited to the sheet.
  Finder inTaskSheet(Finder matching) =>
      find.descendant(of: find.byType(CreateEditTaskSheet), matching: matching);

  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('PlanB end-to-end release flows (all 7 journeys + privacy)', (
    tester,
  ) async {
    const fixedTaskTitle = 'Doctor Visit Secret';
    const repeatingOriginalTitle = 'Evening Walk Series';
    const repeatingUpdatedTitle = 'Evening Jog Updated';
    const todoTitle = 'Buy Oat Milk Secret';
    const dumpTitle = 'Call Dentist Secret';
    const offlineTaskTitle = 'Offline Strategy Block';

    // Device tests use the real keyboard by default. It isn't told about text
    // the test injects, so on a slow device it can put the old text back.
    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);

    final harness = await E2eTestHarness.create();
    addTearDown(harness.dispose);

    final container = ProviderContainer(overrides: harness.buildOverrides());
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const PlanBApp()),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // -----------------------------------------------------------------------
    // Flow 1: Sign in (test account)
    // -----------------------------------------------------------------------
    await pumpUntilFound(tester, find.byKey(const Key('auth_google_button')));
    // Usage sharing starts OFF by default (deferred D10).
    expect(harness.analytics.isEnabled, isFalse);
    expect(harness.analytics.events, isEmpty);

    await tapVisible(tester, find.byKey(const Key('auth_google_button')));

    // -----------------------------------------------------------------------
    // Flow 2: Onboarding (8 steps -> Home with Sleep & Routine pre-filled)
    // -----------------------------------------------------------------------
    await pumpUntilFound(
      tester,
      find.byKey(const Key('onboarding_name_input')),
    );

    // Enable analytics after sign-in consent check so we verify onboarding_step
    // and downstream events contain zero titles.
    harness.analytics
      ..setEnabled(enabled: true)
      ..identify(kE2eTestUser.id);

    await enterTextInField(
      tester,
      find.byKey(const Key('onboarding_name_input')),
      'Saba',
    );

    // Step 1 (Name) -> ... -> Step 7 (Routine) -> Step 8 (Summary) -> Home.
    for (var step = 0; step < 8; step++) {
      await tapVisible(tester, find.byKey(const Key('onboarding_primary_cta')));
      await tester.pump(const Duration(milliseconds: 250));
      // Dismiss notification explainer after Routine step if shown.
      final notNow = find.text('Not now');
      if (notNow.evaluate().isNotEmpty) {
        await tapVisible(tester, notNow);
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    // Should land on Home with pre-filled Sleep + Work routine tasks.
    await pumpUntilFound(tester, find.text('Sleep'));
    final router = container.read(appRouterProvider);
    final taskRepo = container.read(taskRepositoryProvider);
    final today = DateTime.utc(2026, 12, 14);
    final initialDayTasks = await taskRepo.getDay(today);
    expect(
      initialDayTasks.any((t) => t.title == 'Sleep'),
      isTrue,
      reason: 'Onboarding must pre-fill repeating Sleep task on Home',
    );

    // -----------------------------------------------------------------------
    // Flow 3: Create a timed Fixed task
    // -----------------------------------------------------------------------
    // Pre-fill 7:00 PM (1140 min) for 1h outside default 9 AM-6 PM Work &
    // 11 PM-7 AM Sleep.
    unawaited(router.push('/task/new?date=2026-12-14&start=1140&duration=60'));
    await pumpUntilFound(tester, find.text('Create a New Task'));

    await enterTextInField(
      tester,
      inTaskSheet(find.byType(TextField)).first,
      fixedTaskTitle,
    );
    await tapVisible(tester, inTaskSheet(find.text('Fixed')));
    await tapVisible(tester, find.text('Add Task'));
    await pumpUntilGone(tester, find.byType(CreateEditTaskSheet));

    await pumpUntilCondition(tester, () async {
      final tasks = await taskRepo.getDay(today);
      return tasks.any(
        (t) => t.title == fixedTaskTitle && t.startMinute == 1140,
      );
    });

    // -----------------------------------------------------------------------
    // Flow 4: Create a repeating task and edit "This and following tasks"
    // -----------------------------------------------------------------------
    // Create a daily Flexible repeating task at 8:00 PM (1200 min) for 30 min.
    unawaited(
      router.push(
        '/task/new?date=2026-12-14&start=1200&duration=30&repeat=daily',
      ),
    );
    await pumpUntilFound(tester, find.text('Create a New Task'));

    await enterTextInField(
      tester,
      inTaskSheet(find.byType(TextField)).first,
      repeatingOriginalTitle,
    );
    await tapVisible(tester, inTaskSheet(find.text('Flexible')));
    await tapVisible(tester, find.text('Add Task'));
    await pumpUntilGone(tester, find.byType(CreateEditTaskSheet));

    final tomorrow = addDays(today, 1);
    final dayAfter = addDays(today, 2);
    await pumpUntilCondition(tester, () async {
      final tomorrowTasks = await taskRepo.getDay(tomorrow);
      return tomorrowTasks.any((t) => t.title == repeatingOriginalTitle);
    });

    final tomorrowOccurrence = (await taskRepo.getDay(tomorrow))
        .firstWhere((t) => t.title == repeatingOriginalTitle);
    expect(tomorrowOccurrence.seriesId, isNotNull);

    // Open Task Detail for tomorrow's occurrence -> tap Edit -> update title ->
    // Save Changes -> choose "This and following tasks" -> Continue.
    unawaited(
      router.push(
        '/task/${Uri.encodeComponent(tomorrowOccurrence.id)}?date=2026-12-15',
      ),
    );
    await pumpUntilFound(
      tester,
      find.byKey(const Key('task_detail_edit_button')),
    );
    await tapVisible(tester, find.byKey(const Key('task_detail_edit_button')));

    await pumpUntilFound(tester, find.text('Save Changes'));
    await enterTextInField(
      tester,
      inTaskSheet(find.byType(TextField)).first,
      repeatingUpdatedTitle,
    );
    expect(
      inTaskSheet(find.text(repeatingUpdatedTitle)),
      findsOneWidget,
      reason: 'The new title must still be in the field when saving',
    );
    await tapVisible(tester, find.text('Save Changes'));

    await pumpUntilFound(tester, find.text('This and following tasks'));
    await tapVisible(tester, find.text('This and following tasks'));
    await tapVisible(tester, find.text('Continue'));

    await pumpUntilCondition(tester, () async {
      final dec14 = await taskRepo.getDay(today);
      final dec15 = await taskRepo.getDay(tomorrow);
      final dec16 = await taskRepo.getDay(dayAfter);
      return dec14.any((t) => t.title == repeatingOriginalTitle) &&
          dec15.any((t) => t.title == repeatingUpdatedTitle) &&
          dec16.any((t) => t.title == repeatingUpdatedTitle);
    });

    // The split gives the task a new id, so Task Detail closes rather than
    // showing some other task.
    await pumpUntilGone(tester, find.byType(TaskDetailSheet));

    // -----------------------------------------------------------------------
    // Flow 5: Add and tick a todo
    // -----------------------------------------------------------------------
    router.go('/todo');
    await pumpUntilFound(tester, find.byKey(const Key('todo_input_field')));
    await enterTextInField(
      tester,
      find.byKey(const Key('todo_input_field')),
      todoTitle,
    );
    await tapVisible(tester, find.byKey(const Key('todo_add_button')));

    final todoRepo = container.read(todoRepositoryProvider);
    await pumpUntilCondition(tester, () async {
      final todos = await todoRepo.getActiveTodos();
      return todos.any((t) => t.title == todoTitle && !t.isDone);
    });
    final addedTodo = (await todoRepo.getActiveTodos()).firstWhere(
      (t) => t.title == todoTitle,
    );

    await tapVisible(tester, find.byKey(Key('todo_checkbox_${addedTodo.id}')));
    await pumpUntilCondition(tester, () async {
      final todos = await todoRepo.getActiveTodos();
      return todos.any((t) => t.id == addedTodo.id && t.isDone);
    });

    // -----------------------------------------------------------------------
    // Flow 6: Dump a task and convert it to a scheduled task
    // -----------------------------------------------------------------------
    router.go('/dump');
    await pumpUntilFound(tester, find.byKey(const Key('dump_input_field')));
    await enterTextInField(
      tester,
      find.byKey(const Key('dump_input_field')),
      dumpTitle,
    );
    // Wide layouts have no Add button; the field submits on Enter instead.
    final dumpAddButton = find.byKey(const Key('dump_add_button'));
    if (dumpAddButton.evaluate().isNotEmpty) {
      await tapVisible(tester, dumpAddButton);
    } else {
      await tester.testTextInput.receiveAction(TextInputAction.done);
    }
    await pumpUntilFound(tester, find.text(dumpTitle));

    final dumpRepo = container.read(dumpTaskRepositoryProvider);
    await pumpUntilCondition(tester, () async {
      final snapshot = await dumpRepo.getDumpListSnapshot();
      return snapshot.activeItems.any((d) => d.title == dumpTitle);
    });
    final addedDump = (await dumpRepo.getDumpListSnapshot()).activeItems
        .firstWhere((d) => d.title == dumpTitle);

    // Phones show a calendar icon on each row; wide layouts a Schedule button.
    final phoneAction = find.byKey(Key('dump_calendar_action_${addedDump.id}'));
    await tapVisible(
      tester,
      phoneAction.evaluate().isNotEmpty
          ? phoneAction
          : find.byKey(Key('dump_schedule_${addedDump.id}')),
    );
    await pumpUntilFound(tester, find.text('Schedule Dump Task'));
    await tapVisible(tester, inTaskSheet(find.text('Flexible')));
    await tapVisible(tester, find.text('Add to Calendar'));

    await pumpUntilCondition(tester, () async {
      final tasks = await taskRepo.getDay(today);
      final dumpSnapshot = await dumpRepo.getDumpListSnapshot();
      return tasks.any((t) => t.title == dumpTitle) &&
          dumpSnapshot.activeItems.every((d) => d.title != dumpTitle) &&
          dumpSnapshot.clearedItems.any((c) => c.dumpTask.title == dumpTitle);
    });

    // -----------------------------------------------------------------------
    // Visit Charts & Settings to exercise chart_viewed & settings_changed
    // -----------------------------------------------------------------------
    router.go('/charts');
    await pumpUntilFound(tester, find.text('Charts'));
    await tester.pump(const Duration(milliseconds: 250));

    unawaited(router.push('/settings'));
    await pumpUntilFound(tester, find.text('Profile & Settings'));
    final shareToggle = find.byKey(
      const Key('settings_toggle_share_usage_data'),
    );
    await tester.scrollUntilVisible(
      shareToggle,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tapVisible(tester, shareToggle);
    await tester.pump(const Duration(milliseconds: 200));

    // -----------------------------------------------------------------------
    // Flow 7: Offline create then sync (local SQLite ps_crud -> upload)
    // -----------------------------------------------------------------------
    await harness.flushOfflineQueueToRemote();
    harness.remoteTransport.uploadedOps.clear();
    expect(await harness.databaseManager.pendingUploadCount(), 0);

    unawaited(router.push('/task/new?date=2026-12-14&start=1260&duration=45'));
    await pumpUntilFound(tester, find.text('Create a New Task'));
    await enterTextInField(
      tester,
      inTaskSheet(find.byType(TextField)).first,
      offlineTaskTitle,
    );
    await tapVisible(tester, inTaskSheet(find.text('Flexible')));
    await tapVisible(tester, find.text('Add Task'));
    await pumpUntilGone(tester, find.byType(CreateEditTaskSheet));

    await pumpUntilCondition(tester, () async {
      final tasks = await taskRepo.getDay(today);
      final pending = await harness.databaseManager.pendingUploadCount();
      return tasks.any((t) => t.title == offlineTaskTitle) && pending > 0;
    });

    final flushedCount = await harness.flushOfflineQueueToRemote();
    expect(flushedCount, greaterThan(0));
    expect(await harness.databaseManager.pendingUploadCount(), 0);
    expect(
      harness.remoteTransport.uploadedOps.any(
        (op) => op.table == 'tasks' && op.data['title'] == offlineTaskTitle,
      ),
      isTrue,
      reason: 'Offline task must upload cleanly to Supabase when back online',
    );

    // -----------------------------------------------------------------------
    // Analytics & Privacy spot-check across all flows
    // -----------------------------------------------------------------------
    final recordedNames = harness.analytics.events.map((e) => e.event).toSet();
    expect(
      recordedNames,
      containsAll(<String>[
        'onboarding_step',
        'onboarding_completed',
        'task_created',
        'task_edited',
        'todo_created',
        'todo_toggled',
        'dump_created',
        'dump_converted',
        'chart_viewed',
        'settings_changed',
      ]),
    );
    expect(harness.analytics.identifiedUserIds, contains(kE2eTestUser.id));

    const forbiddenStrings = <String>[
      fixedTaskTitle,
      repeatingOriginalTitle,
      repeatingUpdatedTitle,
      todoTitle,
      dumpTitle,
      offlineTaskTitle,
      'Saba',
      'e2e@planb.app',
    ];
    for (final event in harness.analytics.events) {
      final serialized = event.properties.toString();
      for (final secret in forbiddenStrings) {
        expect(
          serialized.contains(secret),
          isFalse,
          reason:
              'Analytics event "${event.event}" leaked "$secret": '
              '${event.properties}',
        );
      }
    }
  });
}
