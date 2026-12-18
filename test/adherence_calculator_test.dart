import 'package:flutter_test/flutter_test.dart';
import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/utils/helpers/adherence_calculator.dart';

Medication _med({
  required String id,
  required DateTime startDate,
  DateTime? endDate,
  List<int> days = const [1, 2, 3, 4, 5, 6, 7],
  List<String> times = const ['08:00'],
}) {
  return Medication(
    id: id,
    userId: 'u1',
    name: 'Med $id',
    dosage: '1 tablet',
    startDate: startDate,
    endDate: endDate,
    isActive: true,
    scheduleDays: days,
    scheduleTimes: times,
  );
}

DoseEvent _taken(String medId, DateTime scheduledAt, DateTime takenAt) {
  return DoseEvent(
    id: 'e-$medId-${scheduledAt.millisecondsSinceEpoch}',
    userId: 'u1',
    medicationId: medId,
    scheduledAt: scheduledAt,
    takenAt: takenAt,
  );
}

void main() {
  // Fixed "now" so expectations are deterministic. The calculator derives
  // its window from DateTime.now(); the tests use relative day offsets and
  // only rely on the last `days` days, which contain the generated events.
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  group('calculateAdherence', () {
    test('returns 100.0 when every scheduled dose was taken', () {
      final med = _med(
        id: 'm1',
        // start early enough to cover the whole 7-day window
        startDate: today.subtract(const Duration(days: 10)),
      );
      final events = <DoseEvent>[];
      for (var i = 0; i < 7; i++) {
        final scheduled = today
            .subtract(Duration(days: i))
            .add(const Duration(hours: 8));
        events.add(_taken('m1', scheduled, scheduled));
      }
      final rate = calculateAdherence(events, 7, [med]);
      expect(rate, 100.0);
    });

    test('counts only taken events matching scheduled times', () {
      final med = _med(
        id: 'm2',
        startDate: today.subtract(const Duration(days: 10)),
      );
      final events = <DoseEvent>[];
      for (var i = 1; i <= 7; i++) {
        final scheduled = today
            .subtract(Duration(days: i))
            .add(const Duration(hours: 8));
        final taken = i.isEven; // 3 of 7 taken
        events.add(
          taken
              ? _taken('m2', scheduled, scheduled)
              : DoseEvent(
                  id: 'e-missed-$i',
                  userId: 'u1',
                  medicationId: 'm2',
                  scheduledAt: scheduled,
                ),
        );
      }
      final rate = calculateAdherence(events, 7, [med]);
      // 3 taken of 7 expected
      expect(rate, closeTo(3 / 7 * 100, 0.01));
    });

    test('returns 100.0 when there is nothing scheduled yet', () {
      final med = _med(id: 'm3', startDate: today.add(const Duration(days: 2)));
      final rate = calculateAdherence(const [], 7, [med]);
      expect(rate, 100.0);
    });
  });

  group('formatAdherence', () {
    test('formats as percent with taken/expected counts', () {
      final med = _med(
        id: 'm4',
        startDate: today.subtract(const Duration(days: 10)),
      );
      final scheduled = today
          .subtract(const Duration(days: 1))
          .add(const Duration(hours: 8));
      final events = [_taken('m4', scheduled, scheduled)];
      final text = formatAdherence(events, 7, [med]);
      // Over 7 days there are 7 expected doses, 1 taken.
      expect(text, '14% (1/7 doses)');
    });
  });

  group('calculateStreak', () {
    test('counts consecutive fully-taken days back from today', () {
      final med = _med(
        id: 'm5',
        startDate: today.subtract(const Duration(days: 10)),
      );
      final events = <DoseEvent>[];
      // yesterday and the day before fully taken
      for (var i = 1; i <= 2; i++) {
        final scheduled = today
            .subtract(Duration(days: i))
            .add(const Duration(hours: 8));
        events.add(_taken('m5', scheduled, scheduled));
      }
      final streak = calculateStreak(events, [med]);
      expect(streak, 2);
    });

    test('stops at the first day with a missed dose', () {
      final med = _med(
        id: 'm6',
        startDate: today.subtract(const Duration(days: 10)),
      );
      // Only yesterday taken; two days ago missed.
      final scheduled = today
          .subtract(const Duration(days: 1))
          .add(const Duration(hours: 8));
      final events = [_taken('m6', scheduled, scheduled)];
      final streak = calculateStreak(events, [med]);
      expect(streak, 1);
    });

    test('returns 0 when no active medications exist', () {
      final med = _med(
        id: 'm7',
        startDate: today.subtract(const Duration(days: 10)),
      );
      // Deactivate by editing through copyWith.
      final inactive = med.copyWith(isActive: false);
      expect(calculateStreak(const [], [inactive]), 0);
    });
  });
}
