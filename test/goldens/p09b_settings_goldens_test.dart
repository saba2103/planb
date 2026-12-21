@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/presentation/appearance_settings_screen.dart';
import 'package:planb/features/settings/presentation/delete_account_screen.dart';
import 'package:planb/features/settings/presentation/labels_settings_screen.dart';
import 'package:planb/features/settings/presentation/routine_settings_screen.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/settings_screen.dart';
import 'package:planb/features/settings/presentation/widgets/label_editor_sheet.dart';
import 'package:planb/features/settings/presentation/widgets/sign_out_sheet.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

import '../features/notifications/fake_notification_adapter.dart';

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12);
  return LabelModel(
    id: id,
    userId: 'u1',
    name: name,
    colourKey: colourKey,
    createdAt: ts,
    updatedAt: ts,
  );
}

TaskSeriesModel _series({
  required String id,
  required String title,
  required String labelId,
  required int startMinute,
  required int durationMin,
  required String rrule,
}) {
  final ts = DateTime.utc(2026, 12);
  return TaskSeriesModel(
    id: id,
    userId: 'u1',
    title: title,
    labelId: labelId,
    kind: TaskKind.fixed,
    startMinute: startMinute,
    durationMin: durationMin,
    rrule: rrule,
    startsOn: DateTime.utc(2026, 12),
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  final ts = DateTime.utc(2026, 12);
  const user = AuthUser(
    id: 'u1',
    email: 'saba@planb.app',
    displayName: 'Saba',
    provider: 'google',
  );
  final profile = ProfileModel(
    id: 'u1',
    userId: 'u1',
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: ts,
    updatedAt: ts,
  );
  final labels = <LabelModel>[
    _label('l-work', 'Work', 'blue'),
    _label('l-sleep', 'Sleep', 'green'),
    _label('l-health', 'Health', 'pink'),
    _label('l-ess', 'Essentials', 'yellow'),
    _label('l-meals', 'Meals', 'orange'),
    _label('l-travel', 'Travel', 'red'),
  ];
  final usageCounts = <String, int>{
    'l-work': 14,
    'l-sleep': 7,
    'l-health': 5,
    'l-ess': 9,
    'l-meals': 12,
    'l-travel': 6,
  };
  final routineSeries = <TaskSeriesModel>[
    _series(
      id: 's-sleep',
      title: 'Sleep',
      labelId: 'l-sleep',
      startMinute: -60,
      durationMin: 480,
      rrule: 'FREQ=DAILY',
    ),
    _series(
      id: 's-ready',
      title: 'Getting Ready',
      labelId: 'l-ess',
      startMinute: 450,
      durationMin: 60,
      rrule: 'FREQ=DAILY',
    ),
    _series(
      id: 's-commute',
      title: 'Commute',
      labelId: 'l-travel',
      startMinute: 510,
      durationMin: 30,
      rrule: 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
    ),
    _series(
      id: 's-work',
      title: 'Work',
      labelId: 'l-work',
      startMinute: 540,
      durationMin: 540,
      rrule: 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
    ),
    _series(
      id: 's-lunch',
      title: 'Lunch',
      labelId: 'l-meals',
      startMinute: 780,
      durationMin: 60,
      rrule: 'FREQ=DAILY',
    ),
    _series(
      id: 's-dinner',
      title: 'Dinner',
      labelId: 'l-meals',
      startMinute: 1200,
      durationMin: 60,
      rrule: 'FREQ=DAILY',
    ),
  ];

  Future<void> pumpGolden(
    WidgetTester tester, {
    required Brightness brightness,
    required Widget child,
    required String goldenName,
    Size size = const Size(390, 850),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeNotifications = FakeNotificationPlatformAdapter(
      initialPermission: const NotificationPermissionSnapshot(
        status: NotificationPermissionStatus.granted,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(
          FakeClock(DateTime.utc(2026, 12, 13, 10)),
        ),
        authUserStreamProvider.overrideWith(
          (ref) => Stream<AuthUser?>.value(user),
        ),
        currentProfileProvider.overrideWith(
          (ref) => Stream<ProfileModel?>.value(profile),
        ),
        labelsStreamProvider.overrideWith(
          (ref) => Stream<List<LabelModel>>.value(labels),
        ),
        labelUsageCountsProvider.overrideWith(
          (ref) => Stream<Map<String, int>>.value(usageCounts),
        ),
        taskSeriesStreamProvider.overrideWith(
          (ref) => Stream<List<TaskSeriesModel>>.value(routineSeries),
        ),
        notificationPlatformAdapterProvider.overrideWithValue(
          fakeNotifications,
        ),
      ],
    );
    addTearDown(container.dispose);

    container
        .read(themeModeControllerProvider.notifier)
        .setThemeMode(
          brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPlanBThemeData(brightness),
          home: child,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('p09b/$goldenName.png'),
    );
  }

  for (final brightness in Brightness.values) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    testWidgets('P09b Settings screen ($mode)', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        size: const Size(390, 1920),
        goldenName: 'settings_$mode',
        child: const SettingsScreen(),
      );
    });

    testWidgets('P09b Labels screen ($mode)', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        goldenName: 'labels_$mode',
        child: const LabelsSettingsScreen(),
      );
    });

    testWidgets('P09b Label Editor sheet ($mode)', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        size: const Size(390, 520),
        goldenName: 'label_editor_$mode',
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: LabelEditorSheet(
              initialName: 'Study',
              initialColour: LabelColour.blue,
              onSave: ({required name, required colour}) async => null,
            ),
          ),
        ),
      );
    });

    testWidgets('P09b Routine screen ($mode)', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        size: const Size(390, 960),
        goldenName: 'routine_$mode',
        child: const RoutineSettingsScreen(),
      );
    });

    testWidgets('P09b Appearance screen ($mode)', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        goldenName: 'appearance_$mode',
        child: const AppearanceSettingsScreen(),
      );
    });

    testWidgets('P09b Sign Out sheet ($mode)', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        size: const Size(390, 440),
        goldenName: 'sign_out_$mode',
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SignOutConfirmSheet(onConfirm: () {}, onCancel: () {}),
          ),
        ),
      );
    });

    testWidgets('P09b Delete Account screen ($mode)', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        goldenName: 'delete_account_$mode',
        child: const DeleteAccountScreen(initialConfirmationText: 'DELETE'),
      );
    });
  }
}
