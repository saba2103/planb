import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/data/speech_to_text_voice_service.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/voice_dump_models.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

class _FakeVoiceService implements VoiceDumpService {
  _FakeVoiceService({
    this.supported = true,
    this.knownPermission = false,
    this.initResult = const VoiceInitResult(VoiceInitStatus.granted),
  });

  bool supported;
  bool knownPermission;
  VoiceInitResult initResult;
  bool startResult = true;

  void Function(VoiceDumpErrorKind kind)? onError;
  void Function(String status)? onStatus;
  void Function(String words, {required bool isFinal})? onResult;
  void Function(double level)? onSoundLevel;

  int stopCalls = 0;
  int cancelCalls = 0;
  int initCalls = 0;

  @override
  bool get isPlatformSupported => supported;

  @override
  bool get hasKnownPermission => knownPermission;

  @override
  Future<VoiceInitResult> initializeAndRequestPermission({
    void Function(VoiceDumpErrorKind kind)? onError,
    void Function(String status)? onStatus,
  }) async {
    initCalls += 1;
    this.onError = onError;
    this.onStatus = onStatus;
    if (initResult.isGranted) {
      knownPermission = true;
    }
    return initResult;
  }

  @override
  Future<bool> startListening({
    required void Function(String words, {required bool isFinal}) onResult,
    void Function(double normalizedLevel)? onSoundLevelChange,
  }) async {
    this.onResult = onResult;
    onSoundLevel = onSoundLevelChange;
    return startResult;
  }

  @override
  Future<void> stopListening() async {
    stopCalls += 1;
  }

  @override
  Future<void> cancelListening() async {
    cancelCalls += 1;
  }
}

class _FakeSettingsOpener implements SystemSettingsOpener {
  bool result = true;
  int openCalls = 0;

  @override
  Future<bool> openAppSettings() async {
    openCalls += 1;
    return result;
  }
}

void main() {
  const userId = '11111111-1111-4111-8111-111111111111';

  group('DumpListSnapshot & formatters', () {
    test('partitions active vs cleared, omits deleted, and sorts '
        'deterministically', () {
      final t1 = DateTime.utc(2026, 3, 12, 9);
      final t2 = DateTime.utc(2026, 3, 17, 10);
      final t3 = DateTime.utc(2026, 3, 19, 11);

      final activeSecond = DumpTaskModel(
        id: 'd2',
        userId: userId,
        title: 'Follow up with the client',
        sortOrder: 1,
        createdAt: t2,
        updatedAt: t2,
      );
      final activeFirst = DumpTaskModel(
        id: 'd1',
        userId: userId,
        title: 'Meet the tech founder',
        createdAt: t1,
        updatedAt: t1,
      );
      final clearedOlder = DumpTaskModel(
        id: 'd3',
        userId: userId,
        title: 'Renew car insurance',
        clearedAt: DateTime.utc(2026, 12, 8, 10),
        clearedTaskId: 'task-2',
        createdAt: t1,
        updatedAt: DateTime.utc(2026, 12, 8, 10),
      );
      final clearedNewer = DumpTaskModel(
        id: 'd4',
        userId: userId,
        title: 'Book dentist appointment',
        clearedAt: DateTime.utc(2026, 12, 11, 14),
        clearedTaskId: 'task-1',
        createdAt: t2,
        updatedAt: DateTime.utc(2026, 12, 11, 14),
      );
      final deleted = DumpTaskModel(
        id: 'd5',
        userId: userId,
        title: 'Deleted thought',
        createdAt: t3,
        updatedAt: t3,
        deletedAt: t3,
      );

      final linkedTimed = TaskModel(
        id: 'task-1',
        userId: userId,
        title: 'Book dentist appointment',
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 11),
        startMinute: 16 * 60, // 4 PM
        durationMin: 30,
        createdAt: t2,
        updatedAt: t2,
      );
      final linkedUntimed = TaskModel(
        id: 'task-2',
        userId: userId,
        title: 'Renew car insurance',
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 8),
        durationMin: 30,
        createdAt: t1,
        updatedAt: t1,
      );

      final snapshot = DumpListSnapshot.fromModels(
        dumpTasks: [
          activeSecond,
          deleted,
          clearedOlder,
          activeFirst,
          clearedNewer,
        ],
        tasksById: {'task-1': linkedTimed, 'task-2': linkedUntimed},
      );

      expect(snapshot.activeItems.map((e) => e.id).toList(), ['d1', 'd2']);
      expect(snapshot.clearedItems.map((e) => e.dumpTask.id).toList(), [
        'd4',
        'd3',
      ]);
      expect(snapshot.activeCount, 2);
      expect(snapshot.clearedCount, 2);

      expect(
        snapshot.clearedItems[0].scheduleSummary(),
        'Scheduled for Fri, 11 Dec · 4 PM',
      );
      expect(
        snapshot.clearedItems[1].scheduleSummary(),
        'Scheduled for Tue, 8 Dec',
      );
    });

    test('ClearedDumpEntry formats repeating series and deleted fallback', () {
      const engine = RruleRecurrenceEngine();
      final now = DateTime.utc(2026, 12, 11, 9);

      final seriesDump = DumpTaskModel(
        id: 'ds1',
        userId: userId,
        title: 'Stretch for 15 minutes',
        clearedAt: now,
        clearedSeriesId: 'ser-1',
        createdAt: now,
        updatedAt: now,
      );
      final series = TaskSeriesModel(
        id: 'ser-1',
        userId: userId,
        title: 'Stretch for 15 minutes',
        kind: TaskKind.flexible,
        startMinute: 9 * 60,
        durationMin: 15,
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12, 11),
        createdAt: now,
        updatedAt: now,
      );

      final seriesEntry = ClearedDumpEntry(
        dumpTask: seriesDump,
        linkedSeries: series,
      );
      expect(
        seriesEntry.scheduleSummary(recurrenceEngine: engine),
        'Scheduled · Daily · 9 AM',
      );
      expect(seriesEntry.linkedTargetId, 'ser-1');

      final orphanedEntry = ClearedDumpEntry(dumpTask: seriesDump);
      expect(orphanedEntry.hasLiveLink, isFalse);
      expect(orphanedEntry.scheduleSummary(), 'Cleared on 11 Dec');
    });

    test('formatDumpAddedSubtitle handles typed, voice, and timezone', () {
      final created = DateTime.utc(2026, 3, 12, 20, 30); // 13 Mar 02:00 IST
      final typed = DumpTaskModel(
        id: 'd1',
        userId: userId,
        title: 'Meet founder',
        createdAt: created,
        updatedAt: created,
      );
      expect(
        formatDumpAddedSubtitle(typed, nowUtc: created),
        'Added on 12 Mar',
      );
      expect(
        formatDumpAddedSubtitle(
          typed,
          nowUtc: created,
          timeZone: 'Asia/Kolkata',
        ),
        'Added on 13 Mar',
      );

      final voice = typed.copyWith(source: DumpTaskSource.voice);
      expect(
        formatDumpAddedSubtitle(
          voice,
          nowUtc: created.add(const Duration(seconds: 20)),
        ),
        'Added just now · by voice',
      );
      expect(
        formatDumpAddedSubtitle(
          voice,
          nowUtc: created.add(const Duration(minutes: 5)),
        ),
        'Added on 12 Mar · by voice',
      );
    });
  });

  group('Speech error classification & sound normalization', () {
    test('maps speech_to_text error messages to VoiceDumpErrorKind', () {
      expect(
        classifySpeechErrorMessage('error_permission'),
        VoiceDumpErrorKind.permissionDenied,
      );
      expect(
        classifySpeechErrorMessage('not-allowed'),
        VoiceDumpErrorKind.permissionDenied,
      );
      expect(
        classifySpeechErrorMessage('error_network_timeout'),
        VoiceDumpErrorKind.networkRequired,
      );
      expect(
        classifySpeechErrorMessage('error_no_match'),
        VoiceDumpErrorKind.noSpeech,
      );
      expect(
        classifySpeechErrorMessage('no-speech'),
        VoiceDumpErrorKind.noSpeech,
      );
      expect(
        classifySpeechErrorMessage('error_not_available'),
        VoiceDumpErrorKind.unavailable,
      );
      expect(
        classifySpeechErrorMessage('unexpected'),
        VoiceDumpErrorKind.unknown,
      );
    });

    test('normalizes sound level into [0.0, 1.0]', () {
      expect(normalizeSoundLevel(-2), 0.0);
      expect(normalizeSoundLevel(10), 1.0);
      expect(normalizeSoundLevel(4), closeTo(0.5, 0.001));
      expect(normalizeSoundLevel(double.nan), 0.0);
    });
  });

  group('VoiceDumpController state machine', () {
    test(
      'permission -> listening -> live transcript -> stop -> review -> edit',
      () async {
        final voice = _FakeVoiceService();
        final container = ProviderContainer(
          overrides: [voiceDumpServiceProvider.overrideWithValue(voice)],
        );
        addTearDown(container.dispose);

        final sub = container.listen(voiceDumpControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final ctrl = container.read(voiceDumpControllerProvider.notifier);

        await ctrl.openFlow();
        expect(
          container.read(voiceDumpControllerProvider).phase,
          VoiceDumpPhase.permission,
        );

        await ctrl.requestPermissionAndListen();
        expect(
          container.read(voiceDumpControllerProvider).phase,
          VoiceDumpPhase.listening,
        );

        voice.onSoundLevel?.call(0.75);
        voice.onResult?.call('Call the plumber', isFinal: false);
        expect(
          container.read(voiceDumpControllerProvider).transcript,
          'Call the plumber',
        );
        expect(container.read(voiceDumpControllerProvider).soundLevel, 0.75);

        await ctrl.stopAndReview();
        expect(voice.stopCalls, 1);
        expect(
          container.read(voiceDumpControllerProvider).phase,
          VoiceDumpPhase.review,
        );

        ctrl.updateTranscript('Call the plumber about kitchen sink');
        expect(
          container.read(voiceDumpControllerProvider).transcript,
          'Call the plumber about kitchen sink',
        );
      },
    );

    test('skips permission explainer once permission is known', () async {
      final voice = _FakeVoiceService(knownPermission: true);
      final container = ProviderContainer(
        overrides: [voiceDumpServiceProvider.overrideWithValue(voice)],
      );
      addTearDown(container.dispose);

      final sub = container.listen(voiceDumpControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ctrl = container.read(voiceDumpControllerProvider.notifier);

      await ctrl.openFlow();
      expect(
        container.read(voiceDumpControllerProvider).phase,
        VoiceDumpPhase.listening,
      );
    });

    test(
      'stopping with empty transcript transitions to noSpeech error',
      () async {
        final voice = _FakeVoiceService(knownPermission: true);
        final container = ProviderContainer(
          overrides: [voiceDumpServiceProvider.overrideWithValue(voice)],
        );
        addTearDown(container.dispose);

        final sub = container.listen(voiceDumpControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final ctrl = container.read(voiceDumpControllerProvider.notifier);

        await ctrl.openFlow();
        await ctrl.stopAndReview();

        final state = container.read(voiceDumpControllerProvider);
        expect(state.phase, VoiceDumpPhase.error);
        expect(state.errorKind, VoiceDumpErrorKind.noSpeech);
      },
    );

    test(
      'permissionDenied error supports openSystemSettings and network error',
      () async {
        final voice = _FakeVoiceService(
          initResult: const VoiceInitResult(VoiceInitStatus.permissionDenied),
        );
        final settings = _FakeSettingsOpener();
        final container = ProviderContainer(
          overrides: [
            voiceDumpServiceProvider.overrideWithValue(voice),
            systemSettingsOpenerProvider.overrideWithValue(settings),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(voiceDumpControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final ctrl = container.read(voiceDumpControllerProvider.notifier);

        await ctrl.openFlow();
        await ctrl.requestPermissionAndListen();

        expect(
          container.read(voiceDumpControllerProvider).phase,
          VoiceDumpPhase.error,
        );
        expect(
          container.read(voiceDumpControllerProvider).errorKind,
          VoiceDumpErrorKind.permissionDenied,
        );

        final opened = await ctrl.openSystemSettings();
        expect(opened, isTrue);
        expect(settings.openCalls, 1);

        // Network required error when offline.
        voice.initResult = const VoiceInitResult(
          VoiceInitStatus.networkRequired,
        );
        await ctrl.recordAgain();
        expect(
          container.read(voiceDumpControllerProvider).errorKind,
          VoiceDumpErrorKind.networkRequired,
        );
      },
    );

    test(
      'preserves partial transcript in review if noSpeech fires after words',
      () async {
        final voice = _FakeVoiceService(knownPermission: true);
        final container = ProviderContainer(
          overrides: [voiceDumpServiceProvider.overrideWithValue(voice)],
        );
        addTearDown(container.dispose);

        final sub = container.listen(voiceDumpControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final ctrl = container.read(voiceDumpControllerProvider.notifier);

        await ctrl.openFlow();
        voice.onResult?.call('Buy milk', isFinal: false);
        voice.onError?.call(VoiceDumpErrorKind.noSpeech);

        final state = container.read(voiceDumpControllerProvider);
        expect(state.phase, VoiceDumpPhase.review);
        expect(state.transcript, 'Buy milk');
      },
    );

    test(
      'transitions immediately to unavailable when platform unsupported',
      () async {
        final voice = _FakeVoiceService(supported: false);
        final container = ProviderContainer(
          overrides: [voiceDumpServiceProvider.overrideWithValue(voice)],
        );
        addTearDown(container.dispose);

        final sub = container.listen(voiceDumpControllerProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(voiceDumpControllerProvider.notifier).openFlow();

        final state = container.read(voiceDumpControllerProvider);
        expect(state.phase, VoiceDumpPhase.error);
        expect(state.errorKind, VoiceDumpErrorKind.unavailable);
      },
    );
  });
}
