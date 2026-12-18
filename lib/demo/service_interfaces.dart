import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/database/model/nfc_tag.dart';

/// Minimal synchronous contracts implemented by both the Firebase-backed
/// services and the in-memory demo services.
///
/// They intentionally cover only the operations the UI exercises. Methods
/// outside these interfaces (pagination, password reset, ...) are not
/// available in demo mode and the demo service implementations throw
/// [UnsupportedError] for them.
abstract class BasicAuth {
  String? get currentUserId;
  String? get displayName;
  Future<void> signIn({required String email, required String password});
  Future<void> signOut();
}

abstract class BasicUserStore {
  bool get notificationsEnabled;
  int get reminderMinutes;
  Future<void> setNotificationsEnabled(bool enabled);
  Future<void> setReminderMinutes(int minutes);
}

abstract class BasicMedicationStore {
  Stream<List<Medication>> observeUserMedications(String userId);
  Future<List<Medication>> getUserMedications(String userId);
  Future<void> create(Medication medication);
  Future<void> update(String id, Medication medication);
  Future<void> delete(String id);
}

abstract class BasicDoseEventStore {
  Stream<List<DoseEvent>> observeTodayEvents(String userId);
  Stream<List<DoseEvent>> observeUserDoseEvents(String userId);
  Stream<List<DoseEvent>> observeMedicationEventsTodayAndEarlier(
    String medicationId,
  );
  Future<void> recordDose({
    required String userId,
    required String medicationId,
    required DateTime scheduledAt,
    required bool taken,
  });
  Future<DoseEvent?> findEventBySchedule({
    required String userId,
    required String medicationId,
    required DateTime scheduledAt,
  });
  Future<List<DoseEvent>> getMedicationEvents(String medicationId);
}

abstract class BasicNfcTagStore {
  Future<List<NfcTag>> getUserTags(String userId);
  Stream<List<NfcTag>> observeUserTags(String userId);
  Future<NfcTag?> findByTagId(String userId, String tagId);
}
