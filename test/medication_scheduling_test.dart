import 'package:flutter_test/flutter_test.dart';
import 'package:med_track/utils/helpers/medication_scheduling.dart';

void main() {
  group('parseHm', () {
    test('parses valid 24h times', () {
      expect(parseHm('08:00'), (8, 0));
      expect(parseHm('00:59'), (0, 59));
      expect(parseHm('23:59'), (23, 59));
    });

    test('rejects malformed, out-of-range, and non-numeric times', () {
      expect(parseHm(''), isNull);
      expect(parseHm('8'), isNull);
      expect(parseHm('8:00'), (8, 0));
      expect(parseHm('24:00'), isNull);
      expect(parseHm('12:60'), isNull);
      expect(parseHm('-1:00'), isNull);
      expect(parseHm('aa:bb'), isNull);
      expect(parseHm('12:30:45'), isNull);
    });
  });

  group('weekdayNameShort', () {
    test('maps ISO weekdays 1..7 and falls back for invalid values', () {
      expect(weekdayNameShort(1), 'Mon');
      expect(weekdayNameShort(4), 'Thu');
      expect(weekdayNameShort(7), 'Sun');
      expect(weekdayNameShort(0), '—');
      expect(weekdayNameShort(9), '—');
    });
  });

  group('formatDateDdMmYyyy / formatTimeHm', () {
    test('zero-pads day, month, hour and minute', () {
      expect(formatDateDdMmYyyy(DateTime(2026, 1, 2)), '02.01.2026');
      expect(formatDateDdMmYyyy(DateTime(2026, 12, 31)), '31.12.2026');
      expect(formatTimeHm(DateTime(2026, 12, 18, 8, 5)), '08:05');
      expect(formatTimeHm(DateTime(2026, 12, 18, 22, 30)), '22:30');
    });
  });

  group('formatSchedule', () {
    test('sorts days and times and joins them', () {
      expect(
        formatSchedule([3, 1, 2], ['20:00', '08:00']),
        'Mon, Tue, Wed • 08:00, 20:00',
      );
      expect(formatSchedule([], ['08:00']), '08:00');
      expect(formatSchedule([1], []), 'Mon');
      expect(formatSchedule([], []), '');
    });
  });

  group('relativeDayLabel', () {
    test('labels today, yesterday, tomorrow and weekdays', () {
      DateTime at(int dayOffset) => DateTime(2026, 12, 18 + dayOffset, 8);
      expect(relativeDayLabel(at(0)), 'Today');
      expect(relativeDayLabel(at(-1)), 'Yesterday');
      expect(relativeDayLabel(at(1)), 'Tomorrow');
      // 2026-12-21 is a Monday
      expect(relativeDayLabel(at(3)), 'Mon');
    });
  });

  group('computeNextScheduled', () {
    test('returns the later dose today when one is still upcoming', () {
      final now = DateTime(2026, 12, 18, 10);
      final next = computeNextScheduled(
        now: now,
        scheduleDays: [now.weekday],
        scheduleTimes: const ['08:00', '20:00'],
        endDate: null,
        isActive: true,
      );
      expect(next, DateTime(2026, 12, 18, 20));
    });

    test('rolls over to the next scheduled day', () {
      // 2026-12-18 is a Friday (weekday 5); next Monday is 2026-12-21.
      final now = DateTime(2026, 12, 18, 21);
      final next = computeNextScheduled(
        now: now,
        scheduleDays: [1],
        scheduleTimes: const ['08:00'],
        endDate: null,
        isActive: true,
      );
      expect(next, DateTime(2026, 12, 21, 8));
    });

    test('includes the end date in the schedule', () {
      final now = DateTime(2026, 12, 18, 10);
      final next = computeNextScheduled(
        now: now,
        scheduleDays: [5],
        scheduleTimes: const ['20:00'],
        endDate: DateTime(2026, 12, 18),
        isActive: true,
      );
      expect(next, DateTime(2026, 12, 18, 20));
    });

    test('returns null for inactive medications or empty schedules', () {
      final now = DateTime(2026, 12, 18, 10);
      expect(
        computeNextScheduled(
          now: now,
          scheduleDays: const [5],
          scheduleTimes: const ['20:00'],
          endDate: null,
          isActive: false,
        ),
        isNull,
      );
      expect(
        computeNextScheduled(
          now: now,
          scheduleDays: const [],
          scheduleTimes: const ['20:00'],
          endDate: null,
          isActive: true,
        ),
        isNull,
      );
    });
  });
}
