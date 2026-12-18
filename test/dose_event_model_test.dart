import 'package:flutter_test/flutter_test.dart';
import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/utils/constants.dart';

DoseEvent _event({DateTime? takenAt, DateTime? scheduledAt}) {
  final now = DateTime.now();
  return DoseEvent(
    id: 'e1',
    userId: 'u1',
    medicationId: 'm1',
    scheduledAt: scheduledAt ?? now.subtract(const Duration(hours: 2)),
    takenAt: takenAt,
  );
}

void main() {
  group('dose status classification', () {
    test('a dose with takenAt set is taken regardless of timing', () {
      final scheduled = DateTime.now().subtract(const Duration(hours: 5));
      final event = _event(
        takenAt: scheduled.add(const Duration(minutes: 30)),
        scheduledAt: scheduled,
      );
      expect(isTaken(event), isTrue);
      expect(isMissed(event), isFalse);
      expect(isUpcoming(event), isFalse);
    });

    test('an untaken dose past the late threshold is missed', () {
      final scheduled = DateTime.now().subtract(
        const Duration(
          minutes: MedicationConstants.doseLateThresholdMinutes + 10,
        ),
      );
      final event = _event(scheduledAt: scheduled);
      expect(isTaken(event), isFalse);
      expect(isMissed(event), isTrue);
      expect(isUpcoming(event), isFalse);
    });

    test('an untaken dose within the grace window is still upcoming', () {
      final scheduled = DateTime.now().subtract(
        const Duration(
          minutes: MedicationConstants.doseLateThresholdMinutes - 5,
        ),
      );
      final event = _event(scheduledAt: scheduled);
      expect(isMissed(event), isFalse);
      expect(isUpcoming(event), isTrue);
    });

    test('a future untaken dose is upcoming', () {
      final scheduled = DateTime.now().add(const Duration(hours: 3));
      final event = _event(scheduledAt: scheduled);
      expect(isUpcoming(event), isTrue);
      expect(isMissed(event), isFalse);
    });

    test(
      'the threshold boundary itself is still upcoming, one second past is missed',
      () {
        final now = DateTime.now();
        final atThreshold = now.subtract(
          const Duration(minutes: MedicationConstants.doseLateThresholdMinutes),
        );
        expect(isMissed(_event(scheduledAt: atThreshold), now), isFalse);

        final pastThreshold = now.subtract(
          const Duration(
            minutes: MedicationConstants.doseLateThresholdMinutes,
            seconds: 1,
          ),
        );
        expect(isMissed(_event(scheduledAt: pastThreshold), now), isTrue);
      },
    );
  });

  group('DoseEvent model', () {
    test('copyWith toggles takenAt and bumps updatedAt only when asked', () {
      final scheduled = DateTime(2026, 12, 18, 8);
      final created = DateTime(2026, 12, 18, 7);
      final event = DoseEvent(
        id: 'e2',
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: scheduled,
        createdAt: created,
        updatedAt: created,
      );

      final taken = event.copyWith(
        takenAt: scheduled.add(const Duration(minutes: 5)),
      );
      expect(taken.takenAt, scheduled.add(const Duration(minutes: 5)));
      expect(taken.createdAt, created); // preserved
      expect(taken.updatedAt, created); // copyWith keeps unspecified values

      final cleared = taken.copyWith(takenAt: null);
      expect(cleared.takenAt, isNull);
      expect(cleared.id, 'e2');
      expect(cleared.scheduledAt, scheduled);
    });

    test('auto-generates ids and timestamps when omitted', () {
      final event = DoseEvent(
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: DateTime(2026, 12, 18, 8),
      );
      expect(event.id, isNotEmpty);
      expect(event.createdAt, isNotNull);
      expect(event.updatedAt, isNotNull);
    });
  });
}
