import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/domain/settings_models.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

LabelModel _label(
  String id,
  String name,
  String colourKey, {
  DateTime? deletedAt,
}) {
  final ts = DateTime.utc(2026, 12, 13);
  return LabelModel(
    id: id,
    userId: 'user-1',
    name: name,
    colourKey: colourKey,
    createdAt: ts,
    updatedAt: ts,
    deletedAt: deletedAt,
  );
}

TaskSeriesModel _series({
  required String id,
  required String title,
  required TaskKind kind,
  required int durationMin,
  required String rrule,
  required DateTime startsOn,
  int? startMinute,
  String? labelId,
  DateTime? endsOn,
  DateTime? deletedAt,
}) {
  final ts = DateTime.utc(2026, 12, 13);
  return TaskSeriesModel(
    id: id,
    userId: 'user-1',
    title: title,
    labelId: labelId,
    kind: kind,
    startMinute: startMinute,
    durationMin: durationMin,
    rrule: rrule,
    startsOn: startsOn,
    endsOn: endsOn,
    createdAt: ts,
    updatedAt: ts,
    deletedAt: deletedAt,
  );
}

void main() {
  group('SettingsProfileSummary', () {
    test('prefers profile displayName and formats provider labels', () {
      final ts = DateTime.utc(2026, 12, 13);
      final profile = ProfileModel(
        id: 'u1',
        userId: 'u1',
        displayName: 'Saba',
        createdAt: ts,
        updatedAt: ts,
      );
      const googleUser = AuthUser(
        id: 'u1',
        email: 'saba@planb.app',
        displayName: 'Auth Name',
        provider: 'google',
      );
      final summary = SettingsProfileSummary.fromSources(
        profile: profile,
        authUser: googleUser,
      );
      expect(summary.displayName, 'Saba');
      expect(summary.email, 'saba@planb.app');
      expect(summary.providerLabel, 'Signed in with Google');
      expect(summary.initial, 'S');

      const appleUser = AuthUser(
        id: 'u2',
        email: 'alex@icloud.com',
        provider: 'apple',
      );
      final appleSummary = SettingsProfileSummary.fromSources(
        profile: null,
        authUser: appleUser,
      );
      expect(appleSummary.displayName, 'alex');
      expect(appleSummary.providerLabel, 'Signed in with Apple');
      expect(appleSummary.initial, 'A');
    });
  });

  group('validateLabelName and LabelWithCount', () {
    final existing = <LabelModel>[
      _label('l1', 'Work', 'blue'),
      _label('l2', 'Sleep', 'green'),
      _label('l3', 'Archived', 'grey', deletedAt: DateTime.utc(2026, 12, 12)),
    ];

    test('rejects blank and case-insensitive duplicates', () {
      expect(validateLabelName('   ', existing), isNotNull);
      expect(validateLabelName('work', existing), isNotNull);
      expect(validateLabelName(' WORK ', existing), isNotNull);
      expect(validateLabelName('Study', existing), isNull);
      // Soft-deleted names may be reused.
      expect(validateLabelName('Archived', existing), isNull);
    });

    test('allows keeping own name when editing an existing label', () {
      expect(validateLabelName('Work', existing, excludeLabelId: 'l1'), isNull);
      expect(
        validateLabelName('sleep', existing, excludeLabelId: 'l1'),
        isNotNull,
      );
    });

    test('formats singular and plural usage subtitles', () {
      expect(
        LabelWithCount(label: existing.first, taskCount: 0).usageSubtitle,
        '0 tasks',
      );
      expect(
        LabelWithCount(label: existing.first, taskCount: 1).usageSubtitle,
        '1 task',
      );
      expect(
        LabelWithCount(label: existing.first, taskCount: 14).usageSubtitle,
        '14 tasks',
      );
    });
  });

  group('buildRoutineOverviewSnapshot', () {
    const engine = RruleRecurrenceEngine();
    final today = DateTime.utc(2026, 12, 13); // Sunday -> next weekday Mon 14

    test('filters to active Fixed series, sorts sleep first, sums weekday', () {
      final labels = <LabelModel>[
        _label('l-sleep', 'Sleep', 'green'),
        _label('l-work', 'Work', 'blue'),
        _label('l-meals', 'Meals', 'orange'),
      ];
      final seriesList = <TaskSeriesModel>[
        _series(
          id: 's-work',
          title: 'Work',
          labelId: 'l-work',
          kind: TaskKind.fixed,
          startMinute: 540,
          durationMin: 480,
          rrule: 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
          startsOn: DateTime.utc(2026, 12),
        ),
        _series(
          id: 's-sleep',
          title: 'Sleep',
          labelId: 'l-sleep',
          kind: TaskKind.fixed,
          startMinute: -60,
          durationMin: 480,
          rrule: 'FREQ=DAILY',
          startsOn: DateTime.utc(2026, 12),
        ),
        _series(
          id: 's-dinner',
          title: 'Dinner',
          labelId: 'l-meals',
          kind: TaskKind.fixed,
          startMinute: 1200,
          durationMin: 60,
          rrule: 'FREQ=DAILY',
          startsOn: DateTime.utc(2026, 12),
        ),
        // Flexible repeating series must NOT appear in Fixed routine.
        _series(
          id: 's-flex',
          title: 'Reading',
          kind: TaskKind.flexible,
          startMinute: 1260,
          durationMin: 45,
          rrule: 'FREQ=DAILY',
          startsOn: DateTime.utc(2026, 12),
        ),
        // Ended series must NOT appear.
        _series(
          id: 's-ended',
          title: 'Old Class',
          kind: TaskKind.fixed,
          startMinute: 600,
          durationMin: 60,
          rrule: 'FREQ=DAILY',
          startsOn: DateTime.utc(2026, 11),
          endsOn: DateTime.utc(2026, 12, 10),
        ),
      ];

      final snapshot = buildRoutineOverviewSnapshot(
        seriesList: seriesList,
        labels: labels,
        today: today,
        recurrenceEngine: engine,
      );

      expect(snapshot.items.map((i) => i.series.title).toList(), <String>[
        'Sleep',
        'Work',
        'Dinner',
      ]);
      expect(snapshot.items.first.crossesMidnight, isTrue);
      expect(snapshot.items.first.timeAndRepeatSubtitle, contains('11 PM'));
      expect(snapshot.items.first.timeAndRepeatSubtitle, contains('Daily'));
      // 8h Sleep + 8h Work + 1h Dinner = 17h (1020 min) Fixed on Monday.
      expect(snapshot.weekdayFixedMin, 1020);
      expect(snapshot.formattedWeekdayFixed, '17h Fixed');
      expect(snapshot.settingsSubtitle, 'Sleep, Work, Dinner');
    });
  });

  group('ThemePreference <-> ThemeMode mapping', () {
    test('round-trips all three modes', () {
      for (final pref in ThemePreference.values) {
        final mode = themePreferenceToThemeMode(pref);
        expect(themeModeToThemePreference(mode), pref);
      }
      expect(
        themePreferenceToThemeMode(ThemePreference.light),
        ThemeMode.light,
      );
      expect(themePreferenceToThemeMode(ThemePreference.dark), ThemeMode.dark);
      expect(
        themePreferenceToThemeMode(ThemePreference.system),
        ThemeMode.system,
      );
    });
  });
}
