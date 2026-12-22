import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 13, 6);
  final updatedAt = DateTime.utc(2026, 12, 13, 7, 30);

  group('JSON converters', () {
    test('DateOnlyConverter round-trips YYYY-MM-DD wall-clock dates', () {
      const converter = DateOnlyConverter();
      final parsed = converter.fromJson('2026-12-13');
      expect(parsed, DateTime.utc(2026, 12, 13));
      expect(converter.toJson(parsed), '2026-12-13');
      expect(
        converter.fromJson('2026-01-05T18:30:00Z'),
        DateTime.utc(2026, 1, 5),
      );
      expect(() => converter.fromJson('invalid'), throwsFormatException);
    });

    test('SqlBoolConverter reads Postgres bools and SQLite 0/1 ints', () {
      const converter = SqlBoolConverter();
      expect(converter.fromJson(true), isTrue);
      expect(converter.fromJson(false), isFalse);
      expect(converter.fromJson(1), isTrue);
      expect(converter.fromJson(0), isFalse);
      expect(converter.fromJson('t'), isTrue);
      expect(converter.fromJson('0'), isFalse);
      expect(converter.toJson(true), isTrue);
      expect(() => converter.fromJson('maybe'), throwsFormatException);
    });
  });

  group('ProfileModel', () {
    test('maps snake_case columns and SQLite integer booleans', () {
      final json = <String, Object?>{
        'id': '11111111-1111-4111-8111-111111111111',
        'user_id': '11111111-1111-4111-8111-111111111111',
        'display_name': 'Aarav',
        'time_zone': 'Asia/Kolkata',
        'onboarding_done': 1,
        'theme': 'dark',
        'notify_task_default_min': 15,
        'notify_morning_enabled': 1,
        'notify_morning_time': '07:30:00',
        'notify_evening_enabled': 0,
        'notify_evening_time': '21:00:00',
        'countdown_format': 'hm',
        'evening_dump_enabled': 0,
        'new_week_prompt_enabled': 1,
        'checkin_enabled': 0,
        'slack_note_enabled': 1,
        'week_start': 'sunday',
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'deleted_at': null,
      };

      final profile = ProfileModel.fromJson(json);
      expect(profile.id, '11111111-1111-4111-8111-111111111111');
      expect(profile.userId, profile.id);
      expect(profile.displayName, 'Aarav');
      expect(profile.timeZone, 'Asia/Kolkata');
      expect(profile.onboardingDone, isTrue);
      expect(profile.theme, ThemePreference.dark);
      expect(profile.notifyTaskDefaultMin, 15);
      expect(profile.notifyMorningEnabled, isTrue);
      expect(profile.notifyMorningTime, '07:30:00');
      expect(profile.notifyEveningEnabled, isFalse);
      expect(profile.notifyEveningTime, '21:00:00');
      expect(profile.countdownFormat, CountdownFormat.hm);
      expect(profile.eveningDumpEnabled, isFalse);
      expect(profile.newWeekPromptEnabled, isTrue);
      expect(profile.checkinEnabled, isFalse);
      expect(profile.slackNoteEnabled, isTrue);
      expect(profile.weekStart, WeekStart.sunday);
      expect(profile.isDeleted, isFalse);

      final roundTrip = profile.toJson();
      expect(roundTrip['user_id'], profile.userId);
      expect(roundTrip['display_name'], 'Aarav');
      expect(roundTrip['time_zone'], 'Asia/Kolkata');
      expect(roundTrip['onboarding_done'], true);
      expect(roundTrip['theme'], 'dark');
      expect(roundTrip['notify_task_default_min'], 15);
      expect(roundTrip['notify_morning_enabled'], true);
      expect(roundTrip['notify_morning_time'], '07:30:00');
      expect(roundTrip['notify_evening_enabled'], false);
      expect(roundTrip['notify_evening_time'], '21:00:00');
      expect(roundTrip['countdown_format'], 'hm');
      expect(roundTrip['evening_dump_enabled'], false);
      expect(roundTrip['new_week_prompt_enabled'], true);
      expect(roundTrip['checkin_enabled'], false);
      expect(roundTrip['slack_note_enabled'], true);
      expect(roundTrip['week_start'], 'sunday');
      expect(roundTrip['created_at'], createdAt.toIso8601String());
      expect(roundTrip['updated_at'], updatedAt.toIso8601String());
      expect(roundTrip['deleted_at'], isNull);
    });

    test('applies revamp defaults when new columns are null or absent', () {
      final profile = ProfileModel.fromJson(<String, Object?>{
        'id': '11111111-1111-4111-8111-111111111111',
        'user_id': '11111111-1111-4111-8111-111111111111',
        'notify_task_default_min': null,
        'countdown_format': null,
        'evening_dump_enabled': null,
        'new_week_prompt_enabled': null,
        'checkin_enabled': null,
        'slack_note_enabled': null,
        'week_start': null,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      });

      expect(profile.notifyTaskDefaultMin, isNull);
      expect(profile.countdownFormat, CountdownFormat.decimal);
      expect(profile.eveningDumpEnabled, isTrue);
      expect(profile.newWeekPromptEnabled, isTrue);
      expect(profile.checkinEnabled, isTrue);
      expect(profile.slackNoteEnabled, isTrue);
      expect(profile.weekStart, WeekStart.monday);
    });
  });

  group('LabelModel', () {
    test(
      'stores palette colour_key (never hex) and round-trips snake_case',
      () {
        final json = <String, Object?>{
          'id': '21111111-1111-4111-8111-111111111103',
          'user_id': '11111111-1111-4111-8111-111111111111',
          'name': 'Work',
          'colour_key': 'blue',
          'sort_order': 2,
          'created_at': createdAt.toIso8601String(),
          'updated_at': updatedAt.toIso8601String(),
          'deleted_at': null,
        };

        final label = LabelModel.fromJson(json);
        expect(label.colourKey, 'blue');
        expect(label.sortOrder, 2);
        expect(label.toJson(), equals(json));
        expect(label.toJson().containsKey('colour_hex'), isFalse);
      },
    );
  });

  group('TaskSeriesModel', () {
    test('supports midnight-crossing negative start_minute and RRULE', () {
      final json = <String, Object?>{
        'id': '31111111-1111-4111-8111-111111111101',
        'user_id': '11111111-1111-4111-8111-111111111111',
        'title': 'Sleep',
        'label_id': '21111111-1111-4111-8111-111111111101',
        'kind': 'fixed',
        'start_minute': -60,
        'duration_min': 480,
        'rrule': 'FREQ=DAILY',
        'starts_on': '2026-12-01',
        'ends_on': null,
        'remind_offset_min': null,
        'is_sleep': true,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'deleted_at': null,
      };

      final series = TaskSeriesModel.fromJson(json);
      expect(series.kind, TaskKind.fixed);
      expect(series.startMinute, -60);
      expect(series.durationMin, 480);
      expect(series.crossesMidnight, isTrue);
      expect(series.isUntimed, isFalse);
      expect(series.startsOn, DateTime.utc(2026, 12));
      expect(series.endsOn, isNull);
      expect(series.isSleep, isTrue);
      expect(series.toJson(), equals(json));
    });
  });

  group('TaskModel', () {
    test('round-trips untimed flexible task without calculated fields', () {
      final json = <String, Object?>{
        'id': '41111111-1111-4111-8111-111111111102',
        'user_id': '11111111-1111-4111-8111-111111111111',
        'title': 'Read 20 pages',
        'label_id': null,
        'kind': 'flexible',
        'date': '2026-12-13',
        'start_minute': null,
        'duration_min': 45,
        'remind_offset_min': null,
        'series_id': null,
        'occurrence_date': null,
        'is_cancelled': false,
        'is_sleep': false,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'deleted_at': null,
      };

      final task = TaskModel.fromJson(json);
      expect(task.isUntimed, isTrue);
      expect(task.isSeriesException, isFalse);
      expect(task.isCancelled, isFalse);
      expect(task.toJson(), equals(json));
      expect(task.toJson().containsKey('completed'), isFalse);
      expect(task.toJson().containsKey('available_min'), isFalse);
    });

    test('round-trips cancelled repeat exception row', () {
      final json = <String, Object?>{
        'id': '41111111-1111-4111-8111-111111111105',
        'user_id': '11111111-1111-4111-8111-111111111111',
        'title': 'Deep Work',
        'label_id': '21111111-1111-4111-8111-111111111103',
        'kind': 'fixed',
        'date': '2026-12-18',
        'start_minute': 570,
        'duration_min': 180,
        'remind_offset_min': 10,
        'series_id': '31111111-1111-4111-8111-111111111103',
        'occurrence_date': '2026-12-18',
        'is_cancelled': 1,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'deleted_at': null,
      };

      final task = TaskModel.fromJson(json);
      expect(task.isSeriesException, isTrue);
      expect(task.isCancelled, isTrue);
      expect(task.occurrenceDate, DateTime.utc(2026, 12, 18));
      expect(task.toJson()['is_cancelled'], true);
      // A missing or null `is_sleep` reads as false (P15).
      expect(task.isSleep, isFalse);
      expect(task.toJson()['occurrence_date'], '2026-12-18');
    });
  });

  group('TodoModel', () {
    test(
      'maps date, nullable done_at, and optional when_slot in snake_case',
      () {
        final doneAt = DateTime.utc(2026, 12, 13, 10, 15);
        final json = <String, Object?>{
          'id': '51111111-1111-4111-8111-111111111103',
          'user_id': '11111111-1111-4111-8111-111111111111',
          'title': 'Confirm dentist appointment',
          'date': '2026-12-13',
          'done_at': doneAt.toIso8601String(),
          'sort_order': 1,
          'when_slot': 'morning',
          'created_at': createdAt.toIso8601String(),
          'updated_at': updatedAt.toIso8601String(),
          'deleted_at': null,
        };

        final todo = TodoModel.fromJson(json);
        expect(todo.isDone, isTrue);
        expect(todo.doneAt, doneAt);
        expect(todo.whenSlot, TodoWhenSlot.morning);
        expect(todo.toJson(), equals(json));
      },
    );
  });

  group('DumpTaskModel', () {
    test(
      'maps source, when_slot, due_date, and cleared link in snake_case',
      () {
        final clearedAt = DateTime.utc(2026, 12, 13, 8);
        final json = <String, Object?>{
          'id': '61111111-1111-4111-8111-111111111103',
          'user_id': '11111111-1111-4111-8111-111111111111',
          'title': 'Review Q4 roadmap',
          'source': 'voice',
          'sort_order': 2,
          'when_slot': 'later',
          'due_date': '2026-12-20',
          'duration_min': 30,
          'cleared_at': clearedAt.toIso8601String(),
          'cleared_task_id': '41111111-1111-4111-8111-111111111103',
          'cleared_series_id': null,
          'created_at': createdAt.toIso8601String(),
          'updated_at': updatedAt.toIso8601String(),
          'deleted_at': null,
        };

        final dumpTask = DumpTaskModel.fromJson(json);
        expect(dumpTask.source, DumpTaskSource.voice);
        expect(dumpTask.whenSlot, DumpWhenSlot.later);
        expect(dumpTask.dueDate, DateTime.utc(2026, 12, 20));
        expect(dumpTask.isCleared, isTrue);
        expect(dumpTask.clearedTaskId, '41111111-1111-4111-8111-111111111103');
        expect(dumpTask.clearedSeriesId, isNull);
        expect(dumpTask.durationMin, 30);
        expect(dumpTask.toJson(), equals(json));
      },
    );
  });

  group('TaskCheckinModel', () {
    test('round-trips ran_over series check-in without stored completion', () {
      final json = <String, Object?>{
        'id': '71111111-1111-4111-8111-111111111102',
        'user_id': '11111111-1111-4111-8111-111111111111',
        'task_id': null,
        'series_id': '31111111-1111-4111-8111-111111111105',
        'occurrence_date': '2026-12-14',
        'outcome': 'ran_over',
        'actual_duration_min': 80,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'deleted_at': null,
      };

      final checkin = TaskCheckinModel.fromJson(json);
      expect(checkin.isSeriesCheckin, isTrue);
      expect(checkin.outcome, CheckinOutcome.ranOver);
      expect(checkin.actualDurationMin, 80);
      expect(checkin.countsAsCompleted, isTrue);
      expect(checkin.isSkipped, isFalse);
      expect(checkin.toJson(), equals(json));
      expect(checkin.toJson().containsKey('completed'), isFalse);
      expect(checkin.toJson().containsKey('is_completed'), isFalse);

      final virtualOccurrence = DayTask(
        id: DayTask.virtualOccurrenceId(
          '31111111-1111-4111-8111-111111111105',
          DateTime.utc(2026, 12, 14),
        ),
        title: 'Gym',
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 14),
        durationMin: 60,
        seriesId: '31111111-1111-4111-8111-111111111105',
        occurrenceDate: DateTime.utc(2026, 12, 14),
      );
      final exceptionOccurrence = virtualOccurrence.copyWith(
        id: '41111111-1111-4111-8111-111111111199',
        isException: true,
      );
      expect(
        TaskCheckinModel.targetKeyForDayTask(virtualOccurrence),
        checkin.targetKey,
      );
      expect(
        TaskCheckinModel.targetKeyForDayTask(exceptionOccurrence),
        checkin.targetKey,
      );
    });
  });

  group('WeekStart', () {
    test('computes startOfWeek and endOfWeek for Monday and Sunday weeks', () {
      // Wednesday 2026-12-16
      final wed = DateTime.utc(2026, 12, 16);
      expect(WeekStart.monday.startOfWeek(wed), DateTime.utc(2026, 12, 14));
      expect(WeekStart.monday.endOfWeek(wed), DateTime.utc(2026, 12, 20));
      expect(WeekStart.sunday.startOfWeek(wed), DateTime.utc(2026, 12, 13));
      expect(WeekStart.sunday.endOfWeek(wed), DateTime.utc(2026, 12, 19));

      // Boundary Sunday 2026-12-20
      final sun = DateTime.utc(2026, 12, 20);
      expect(WeekStart.monday.startOfWeek(sun), DateTime.utc(2026, 12, 14));
      expect(WeekStart.monday.endOfWeek(sun), DateTime.utc(2026, 12, 20));
      expect(WeekStart.sunday.startOfWeek(sun), DateTime.utc(2026, 12, 20));
      expect(WeekStart.sunday.endOfWeek(sun), DateTime.utc(2026, 12, 26));
    });
  });
}
