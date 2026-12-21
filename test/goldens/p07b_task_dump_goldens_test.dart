@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/voice_dump_models.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/task_dump/presentation/task_dump_screen.dart';
import 'package:planb/features/task_dump/presentation/voice_dump_sheet.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

const _userId = '11111111-1111-4111-8111-111111111111';
final _anchorNow = DateTime.utc(2026, 3, 19, 10);

final _profile = ProfileModel(
  id: _userId,
  userId: _userId,
  displayName: 'Saba',
  onboardingDone: true,
  createdAt: _anchorNow,
  updatedAt: _anchorNow,
);

List<DumpTaskModel> _sampleActiveItems() => [
  DumpTaskModel(
    id: 'd1',
    userId: _userId,
    title: 'Meet the tech founder',
    createdAt: DateTime.utc(2026, 3, 12, 9),
    updatedAt: DateTime.utc(2026, 3, 12, 9),
  ),
  DumpTaskModel(
    id: 'd2',
    userId: _userId,
    title: 'Follow up with the client',
    sortOrder: 1,
    createdAt: DateTime.utc(2026, 3, 17, 10),
    updatedAt: DateTime.utc(2026, 3, 17, 10),
  ),
  DumpTaskModel(
    id: 'd3',
    userId: _userId,
    title: 'Discussion with team',
    sortOrder: 2,
    createdAt: DateTime.utc(2026, 3, 19, 8),
    updatedAt: DateTime.utc(2026, 3, 19, 8),
  ),
  DumpTaskModel(
    id: 'd4',
    userId: _userId,
    title: 'Meet the VP',
    sortOrder: 3,
    createdAt: DateTime.utc(2026, 3, 19, 9),
    updatedAt: DateTime.utc(2026, 3, 19, 9),
  ),
];

DumpListSnapshot _sampleListSnapshot() =>
    DumpListSnapshot.fromModels(dumpTasks: _sampleActiveItems());

DumpListSnapshot _sampleClearedSnapshot() {
  final dentistTask = TaskModel(
    id: 't1',
    userId: _userId,
    title: 'Book dentist appointment',
    kind: TaskKind.flexible,
    date: DateTime.utc(2026, 12, 11),
    startMinute: 16 * 60,
    durationMin: 30,
    createdAt: _anchorNow,
    updatedAt: _anchorNow,
  );
  final insuranceTask = TaskModel(
    id: 't2',
    userId: _userId,
    title: 'Renew car insurance',
    kind: TaskKind.flexible,
    date: DateTime.utc(2026, 12, 8),
    durationMin: 30,
    createdAt: _anchorNow,
    updatedAt: _anchorNow,
  );
  return DumpListSnapshot.fromModels(
    dumpTasks: [
      ..._sampleActiveItems(),
      DumpTaskModel(
        id: 'c1',
        userId: _userId,
        title: 'Book dentist appointment',
        clearedAt: DateTime.utc(2026, 12, 11, 12),
        clearedTaskId: dentistTask.id,
        createdAt: DateTime.utc(2026, 3, 12, 9),
        updatedAt: DateTime.utc(2026, 12, 11, 12),
      ),
      DumpTaskModel(
        id: 'c2',
        userId: _userId,
        title: 'Renew car insurance',
        clearedAt: DateTime.utc(2026, 12, 8, 12),
        clearedTaskId: insuranceTask.id,
        createdAt: DateTime.utc(2026, 3, 10, 9),
        updatedAt: DateTime.utc(2026, 12, 8, 12),
      ),
    ],
    tasksById: {dentistTask.id: dentistTask, insuranceTask.id: insuranceTask},
  );
}

DumpListSnapshot _sampleVoiceSavedSnapshot() {
  return DumpListSnapshot.fromModels(
    dumpTasks: [
      DumpTaskModel(
        id: 'v1',
        userId: _userId,
        title: 'Call the plumber about the kitchen sink',
        source: DumpTaskSource.voice,
        sortOrder: -1,
        createdAt: _anchorNow.subtract(const Duration(seconds: 5)),
        updatedAt: _anchorNow.subtract(const Duration(seconds: 5)),
      ),
      ..._sampleActiveItems(),
    ],
  );
}

Widget _buildDumpFrame({
  required Brightness brightness,
  required DumpListSnapshot snapshot,
  bool initialClearedExpanded = false,
  String? highlightedVoiceId,
  VoiceDumpState? overlayVoiceState,
}) {
  return ProviderScope(
    overrides: [
      clockProvider.overrideWithValue(FixedClock(_anchorNow)),
      voiceAvailableProvider.overrideWithValue(true),
      currentProfileProvider.overrideWith(
        (ref) => Stream<ProfileModel?>.value(_profile),
      ),
      dumpListSnapshotProvider.overrideWith(
        (ref) => Stream<DumpListSnapshot>.value(snapshot),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPlanBThemeData(brightness),
      home: Scaffold(
        body: Stack(
          children: [
            TaskDumpScreen(
              initialClearedExpanded: initialClearedExpanded,
              initialHighlightedVoiceDumpId: highlightedVoiceId,
            ),
            if (overlayVoiceState != null) ...[
              const Positioned.fill(
                child: ColoredBox(color: Color(0x73000000)),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Builder(
                  builder: (context) {
                    final colors = context.planBColors;
                    return Material(
                      color: colors.surfaceDefault,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: VoiceDumpSheetContent(
                        state: overlayVoiceState,
                        onAllowMicrophone: () {},
                        onNotNow: () {},
                        onCancelListening: () {},
                        onStopListening: () {},
                        onReviewChanged: (_) {},
                        onRecordAgain: () {},
                        onSaveToDump: () {},
                        onTypeInstead: () {},
                        onTryAgain: () {},
                        onOpenSettings: () {},
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

void main() {
  for (final brightness in const [Brightness.light, Brightness.dark]) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    testWidgets('golden task dump list ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: _sampleListSnapshot(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/dump_list_$mode.png'),
      );
    });

    testWidgets('golden task dump empty ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: DumpListSnapshot.empty,
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/dump_empty_$mode.png'),
      );
    });

    testWidgets('golden task dump cleared ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: _sampleClearedSnapshot(),
          initialClearedExpanded: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/dump_cleared_$mode.png'),
      );
    });

    testWidgets('golden voice permission ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: _sampleListSnapshot(),
          overlayVoiceState: const VoiceDumpState(
            phase: VoiceDumpPhase.permission,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/voice_permission_$mode.png'),
      );
    });

    testWidgets('golden voice listening ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: _sampleListSnapshot(),
          overlayVoiceState: const VoiceDumpState(
            phase: VoiceDumpPhase.listening,
            transcript: 'Call the plumber about the kitchen sink',
            elapsed: Duration(seconds: 4),
            soundLevel: 0.65,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/voice_listening_$mode.png'),
      );
    });

    testWidgets('golden voice review ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: _sampleListSnapshot(),
          overlayVoiceState: const VoiceDumpState(
            phase: VoiceDumpPhase.review,
            transcript: 'Call the plumber about the kitchen sink',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/voice_review_$mode.png'),
      );
    });

    testWidgets('golden voice saved ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: _sampleVoiceSavedSnapshot(),
          highlightedVoiceId: 'v1',
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/voice_saved_$mode.png'),
      );
    });

    testWidgets('golden voice error no speech ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: _sampleListSnapshot(),
          overlayVoiceState: const VoiceDumpState(
            phase: VoiceDumpPhase.error,
            errorKind: VoiceDumpErrorKind.noSpeech,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/voice_error_nospeech_$mode.png'),
      );
    });

    testWidgets('golden voice error denied ($mode)', (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildDumpFrame(
          brightness: brightness,
          snapshot: _sampleListSnapshot(),
          overlayVoiceState: const VoiceDumpState(
            phase: VoiceDumpPhase.error,
            errorKind: VoiceDumpErrorKind.permissionDenied,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p07b/voice_error_denied_$mode.png'),
      );
    });
  }
}
