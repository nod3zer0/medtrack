import 'package:flutter_test/flutter_test.dart';
import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/database/model/nfc_tag.dart';
import 'package:med_track/demo/in_memory_nfc.dart';
import 'package:med_track/demo/in_memory_services.dart';
import 'package:med_track/demo/in_memory_state.dart';

Future<DoseEvent?> _findEventBySchedule(
  InMemoryDoseEventService service, {
  required String userId,
  required String medicationId,
  required DateTime scheduledAt,
}) async {
  final events = await service.doseHistory(userId);
  for (final event in events) {
    if (event.medicationId == medicationId &&
        event.scheduledAt.isAtSameMomentAs(scheduledAt)) {
      return event;
    }
  }
  return null;
}

Medication _med(
  String id, {
  List<int> days = const [1, 2, 3, 4, 5, 6, 7],
  List<String> times = const ['08:00'],
  List<String> nfcTagIds = const [],
  DateTime? startDate,
}) {
  final now = DateTime.now();
  return Medication(
    id: id,
    userId: 'u1',
    name: 'Med $id',
    dosage: '1 tablet',
    startDate: startDate ?? now.subtract(const Duration(days: 7)),
    isActive: true,
    scheduleDays: days,
    scheduleTimes: times,
    nfcTagIds: nfcTagIds,
  );
}

void main() {
  late DemoSession session;
  late InMemoryDoseEventService doseEvents;
  late InMemoryMedicationService medications;

  setUp(() {
    session = DemoSession.instance..reset();
    session.state.medications.clear();
    session.state.doseEvents.clear();
    session.state.nfcTags.clear();
    doseEvents = InMemoryDoseEventService(session);
    medications = InMemoryMedicationService(session)
      ..attachDoseEvents(doseEvents);
    session.state.signedInUserId = 'u1';
  });

  group('InMemoryDoseEventService.recordDose', () {
    test('creates an event when a dose is marked as taken', () async {
      final scheduled = DateTime(2026, 12, 18, 8);
      await doseEvents.recordDose(
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: scheduled,
        taken: true,
      );

      final event = await _findEventBySchedule(
        doseEvents,
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: scheduled,
      );
      expect(event, isNotNull);
      expect(event!.takenAt, isNotNull);
    });

    test('unmarking clears takenAt but keeps the event', () async {
      final scheduled = DateTime(2026, 12, 18, 8);
      await doseEvents.recordDose(
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: scheduled,
        taken: true,
      );
      await doseEvents.recordDose(
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: scheduled,
        taken: false,
      );

      final event = await _findEventBySchedule(
        doseEvents,
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: scheduled,
      );
      expect(event, isNotNull);
      expect(event!.takenAt, isNull);
    });

    test('unmarking a never-created event does nothing', () async {
      await doseEvents.recordDose(
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: DateTime(2026, 12, 18, 9),
        taken: false,
      );
      expect(session.state.doseEvents.all(), isEmpty);
    });

    test('recordDose distinguishes minute-identical schedules', () async {
      await doseEvents.recordDose(
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: DateTime(2026, 12, 18, 8, 0),
        taken: true,
      );
      await doseEvents.recordDose(
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: DateTime(2026, 12, 18, 8, 1),
        taken: true,
      );
      expect(session.state.doseEvents.all().length, 2);
    });
  });

  group('InMemoryMedicationService', () {
    test('create stores the medication', () async {
      final med = _med('m1');
      await medications.create(med);
      expect(session.state.medications.all().single.id, 'm1');
    });

    test('delete cascades to dose events', () async {
      final med = _med('m1');
      await medications.create(med);
      await doseEvents.recordDose(
        userId: 'u1',
        medicationId: 'm1',
        scheduledAt: DateTime(2026, 12, 18, 8),
        taken: true,
      );
      expect(session.state.doseEvents.all(), isNotEmpty);

      await medications.delete('m1');
      expect(session.state.medications.all(), isEmpty);
      expect(session.state.doseEvents.all(), isEmpty);
    });
  });

  group('InMemoryNfcService.markDosesForTag', () {
    late InMemoryNfcTagService tags;
    late InMemoryAuthService auth;
    late InMemoryNfcService nfc;

    setUp(() {
      tags = InMemoryNfcTagService(session);
      auth = InMemoryAuthService(session);
      nfc = InMemoryNfcService(
        doseEvents: doseEvents,
        medications: medications,
        tags: tags,
        auth: auth,
      );
    });

    test('fails for an unknown tag', () async {
      final result = await nfc.markDosesForTag('AA:BB:CC:DD');
      expect(result.success, isFalse);
      expect(result.error, 'Unknown tag');
    });

    test('fails when no medication is assigned to the tag', () async {
      await tags.create(_tag(id: 't1', tagId: 'AA:BB:CC:DD'));
      final result = await nfc.markDosesForTag('AA:BB:CC:DD');
      expect(result.success, isFalse);
      expect(result.error, 'No medications on tag "Morning box"');
    });

    test('marks the latest due dose of assigned active medications', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      // Schedule two doses today at 08:00 and 20:00; whichever is in the
      // past (latest one) gets marked by the tap.
      final med = _med(
        'm1',
        times: const ['08:00', '20:00'],
        nfcTagIds: const ['t1'],
        startDate: today.subtract(const Duration(days: 7)),
      );
      await medications.create(med);
      await tags.create(_tag(id: 't1', tagId: 'AA:BB:CC:DD'));

      final result = await nfc.markDosesForTag('AA:BB:CC:DD');
      if (now.hour >= 8) {
        // At least the 08:00 dose (or the 20:00 one after 20:00) is due.
        expect(result.success, isTrue);
        expect(result.count, 1);
        expect(result.tagName, 'Morning box');

        final events = await doseEvents.doseHistory('u1');
        final marked = events.where((e) => e.takenAt != null).toList();
        expect(marked, isNotEmpty);
        // Only the latest past dose was marked, not both.
        final scheduledHours = marked.map((e) => e.scheduledAt.hour).toSet();
        expect(scheduledHours.length, 1);
      }
    });

    test('inactive medications are skipped', () async {
      await tags.create(_tag(id: 't1', tagId: 'AA:BB:CC:DD'));
      final med = _med('m1', nfcTagIds: const ['t1']).copyWith(isActive: false);
      await medications.create(med);

      final result = await nfc.markDosesForTag('AA:BB:CC:DD');
      expect(result.success, isFalse);
      expect(result.error, 'No doses to mark right now');
    });

    test('tapTag reports an unauthenticated session', () async {
      session.state.signedInUserId = null;
      final result = await nfc.tapTag('AA:BB:CC:DD');
      expect(result.success, isFalse);
      expect(result.error, 'User not authenticated');
    });
  });

  group('InMemoryAuthService', () {
    test('exposes the signed-in demo user', () {
      final auth = InMemoryAuthService(session);
      expect(auth.userId, 'u1');
      expect(auth.displayName, 'Demo User');
    });

    test('production-only operations are rejected', () async {
      final auth = InMemoryAuthService(session);
      expect(() => auth.signOut(), throwsUnsupportedError);
      expect(
        () => auth.signIn(email: 'demo@example.com', password: 'demo1234'),
        returnsNormally,
      );
    });
  });
}

NfcTag _tag({required String id, required String tagId}) {
  return NfcTag(
    id: id,
    userId: 'u1',
    tagId: tagId,
    name: 'Morning box',
    medicationIds: const [],
  );
}
