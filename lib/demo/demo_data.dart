import 'package:med_track/database/model/app_user.dart';
import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/database/model/nfc_tag.dart';

/// Demo user shown in demo mode. Not a real account; the profile page
/// features that would touch Firebase Auth (password change, account
/// deletion, real sign-out) are disabled in this mode.
const AppUser demoUser = AppUser(
  id: 'demo-user',
  email: 'demo@example.com',
  name: 'Demo User',
  notificationsEnabled: false,
  reminderMinutes: 15,
);

final List<Medication> demoMedications = [
  Medication(
    id: 'demo-med-1',
    userId: demoUser.id!,
    name: 'Vitamin D3',
    description: 'Take with a meal.',
    dosage: '1000 IU',
    startDate: DateTime(2026, 12, 1),
    isActive: true,
    scheduleDays: [1, 2, 3, 4, 5, 6, 7],
    scheduleTimes: ['08:00'],
  ),
  Medication(
    id: 'demo-med-2',
    userId: demoUser.id!,
    name: 'Iron supplement',
    dosage: '1 tablet',
    startDate: DateTime(2026, 12, 1),
    isActive: true,
    scheduleDays: [1, 3, 5],
    scheduleTimes: ['08:00', '20:00'],
  ),
  Medication(
    id: 'demo-med-3',
    userId: demoUser.id!,
    name: 'Magnesium',
    dosage: '200 mg',
    startDate: DateTime(2026, 12, 1),
    isActive: true,
    scheduleDays: [1, 2, 3, 4, 5, 6, 7],
    scheduleTimes: ['22:00'],
  ),
  Medication(
    id: 'demo-med-4',
    userId: demoUser.id!,
    name: 'Omega-3',
    dosage: '2 capsules',
    startDate: DateTime(2026, 12, 1),
    isActive: false,
    scheduleDays: [1, 2, 3, 4, 5, 6, 7],
    scheduleTimes: ['08:00'],
  ),
];

final NfcTag demoTag = NfcTag(
  id: 'demo-tag-1',
  userId: demoUser.id!,
  tagId: '04:1A:2B:3C',
  name: 'Morning box',
  medicationIds: ['demo-med-1', 'demo-med-2'],
);

List<DoseEvent> buildDemoDoseEvents({
  required List<Medication> medications,
  required DateTime now,
}) {
  final events = <DoseEvent>[];

  for (final med in medications.where((m) => m.isActive)) {
    // Two weeks of history up to (but not including) today.
    final startDateOnly = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 14));
    for (
      var day = startDateOnly;
      day.isBefore(DateTime(now.year, now.month, now.day));
      day = day.add(const Duration(days: 1))
    ) {
      if (!med.scheduleDays.contains(day.weekday)) continue;
      for (final timeStr in med.scheduleTimes) {
        final parts = timeStr.split(':');
        final scheduledAt = DateTime(
          day.year,
          day.month,
          day.day,
          int.parse(parts[0]),
          int.parse(parts[1]),
        );
        // Deterministic pseudo-history: mostly taken, some missed.
        final taken =
            (scheduledAt.day * 7 + scheduledAt.month + med.name.length) % 5 !=
            0;
        events.add(
          DoseEvent(
            id: 'demo-${med.id}-${scheduledAt.millisecondsSinceEpoch}',
            userId: med.userId,
            medicationId: med.id,
            scheduledAt: scheduledAt,
            takenAt: taken
                ? scheduledAt.add(const Duration(minutes: 20))
                : null,
            createdAt: scheduledAt.subtract(const Duration(hours: 1)),
            updatedAt: scheduledAt.add(const Duration(minutes: 20)),
          ),
        );
      }
    }
  }

  // Today's doses: earlier doses already handled deterministically above,
  // later ones pending. The upcoming dose(s) stay unmarked so the demo
  // user can tick them off (or "tap" the demo NFC tag).
  final today = DateTime(now.year, now.month, now.day);
  for (final med in medications.where((m) => m.isActive)) {
    if (!med.scheduleDays.contains(today.weekday)) continue;
    for (final timeStr in med.scheduleTimes) {
      final parts = timeStr.split(':');
      final scheduledAt = DateTime(
        today.year,
        today.month,
        today.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      if (!scheduledAt.isBefore(now)) continue; // future doses: pending
      final taken = scheduledAt.hour < 12;
      events.add(
        DoseEvent(
          id: 'demo-${med.id}-${scheduledAt.millisecondsSinceEpoch}',
          userId: med.userId,
          medicationId: med.id,
          scheduledAt: scheduledAt,
          takenAt: taken ? scheduledAt.add(const Duration(minutes: 10)) : null,
          createdAt: scheduledAt.subtract(const Duration(hours: 1)),
          updatedAt: scheduledAt.add(const Duration(minutes: 10)),
        ),
      );
    }
  }

  return events;
}

/// Identifier of the virtual NFC tag shipped with the demo data.
const String demoTagId = '04:1A:2B:3C';
