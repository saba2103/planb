import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_policy.dart';

void main() {
  ({DateTime today, String wall}) at(String zone, DateTime utc) {
    final policy = DayPolicy(timeZone: DayPolicy.normalizeTimeZone(zone));
    final zoned = policy.toZoned(utc);
    final wall =
        '${zoned.hour.toString().padLeft(2, '0')}:'
        '${zoned.minute.toString().padLeft(2, '0')}';
    return (today: policy.today(FixedClock(utc)), wall: wall);
  }

  group('older and linked zone names that browsers report', () {
    test('India just after midnight is already the next day', () {
      final now = DateTime.utc(2026, 12, 22, 19, 35);
      for (final zone in ['Asia/Calcutta', 'Asia/Kolkata']) {
        final result = at(zone, now);
        expect(result.today, DateTime.utc(2026, 12, 23), reason: zone);
        expect(result.wall, '01:05', reason: zone);
      }
    });

    test('a zone behind UTC is still on the previous day', () {
      final result = at(
        'America/Buenos_Aires',
        DateTime.utc(2026, 12, 23, 1, 30),
      );
      expect(result.today, DateTime.utc(2026, 12, 22));
      expect(result.wall, '22:30');
    });

    test('a zone with summer time follows the clock change', () {
      expect(
        at('Europe/Stockholm', DateTime.utc(2026, 1, 10, 12)).wall,
        '13:00',
      );
      expect(
        at('Europe/Stockholm', DateTime.utc(2026, 7, 10, 12)).wall,
        '14:00',
      );
      expect(
        const DayPolicy(timeZone: 'Europe/Stockholm')
            .realDayLength(DateTime.utc(2026, 3, 29)),
        const Duration(hours: 23),
      );
    });

    test('other common names Chrome uses are recognised', () {
      for (final zone in [
        'Asia/Katmandu',
        'Asia/Saigon',
        'Asia/Rangoon',
        'Asia/Kuala_Lumpur',
        'Asia/Kuwait',
        'Europe/Kiev',
        'Europe/Amsterdam',
        'Europe/Oslo',
        'Africa/Addis_Ababa',
        'America/Indianapolis',
      ]) {
        expect(DayPolicy.normalizeTimeZone(zone), zone);
      }
    });
  });
}
