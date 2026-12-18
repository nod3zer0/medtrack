import 'dart:async';

import 'package:med_track/database/model/app_user.dart';
import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/database/model/nfc_tag.dart';
import 'package:med_track/database/service/nfc/nfc_service.dart'
    show DoseResult;

/// Abstract contracts for the app's backend services.
///
/// The Firebase-backed service classes and the demo-mode in-memory
/// implementations both satisfy these interfaces. Pages depend on the
/// concrete service classes via GetIt; in demo mode compatible in-memory
/// implementations are registered under the same types, so the UI code is
/// completely unaware of which backend is active.
///
/// The contracts cover exactly the operations the UI exercises; anything
/// else (password reset, account deletion, pagination, ...) is production
/// functionality that the in-memory implementations intentionally do not
/// model.
abstract class AppAuth {
  /// Uid of the signed-in user, or null when signed out.
  String? get userId;

  /// Uid accessor used by dialogs written against the original
  /// `authService.user?.uid` shape.
  String? get uid => userId;

  /// Display name shown on the home page.
  String? get displayName;

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({required String email, required String password});

  Future<void> signOut();

  /// Updates the display name of the signed-in user (registration).
  Future<void> updateDisplayName(String username);

  /// Re-authenticates and changes the password (production only).
  Future<void> resetPasswordFromCurrentPassword({
    required String currentPassword,
    required String newPassword,
    required String email,
  });

  /// Re-authenticates and deletes the account (production only).
  Future<void> deleteUser({
    required String currentPassword,
    required String email,
  });
}

abstract class AppUserService {
  /// Live stream of the user's profile document.
  Stream<AppUser?> observe(String id);

  Future<void> create(AppUser user);

  Future<void> update(String id, AppUser user);

  /// Looks a user up by email (used during registration checks).
  Future<AppUser?> findByEmail(String email);
}

abstract class AppMedicationService {
  Stream<List<Medication>> observeUserMedications(String userId);

  Future<List<Medication>> getUserMedications(String userId);

  /// Creates the medication and generates its dose events.
  Future<void> create(Medication medication);

  /// Updates the medication and regenerates future dose events.
  Future<void> update(String id, Medication medication);

  /// Deletes the medication, its dose events, and reschedules reminders.
  Future<void> delete(String id);
}

abstract class AppDoseEventService {
  /// Live stream of the user's dose events (all days, newest last).
  Stream<List<DoseEvent>> observeUserDoseEvents(String userId);

  /// Live stream of the user's dose events scheduled for today.
  Stream<List<DoseEvent>> observeTodayEvents(String userId);

  /// Live stream of a medication's events up to and including today.
  Stream<List<DoseEvent>> observeMedicationEventsTodayAndEarlier(
    String medicationId, {
    int? limit,
  });

  /// Marks or unmarks a dose. Creates the event when it does not exist.
  Future<void> recordDose({
    required String userId,
    required String medicationId,
    required DateTime scheduledAt,
    required bool taken,
  });

  /// Dose history for the user, newest first. The production service
  /// pages through Firestore; the demo service returns everything.
  Future<List<DoseEvent>> doseHistory(String userId);
}

abstract class AppNfcTagService {
  Future<List<NfcTag>> getUserTags(String userId);

  Stream<List<NfcTag>> observeUserTags(String userId);

  Future<NfcTag?> findByTagId(String userId, String tagId);

  Future<NfcTag?> findTagWithFallback(String userId, String identifier);

  Future<void> create(NfcTag tag);

  Future<void> update(String id, NfcTag tag);

  Future<void> delete(String id);
}

/// NFC hardware facade. The production implementation wraps nfc_manager
/// (its tag objects are nfc_manager's NfcTag); the demo implementation
/// simulates tag taps in memory.
abstract class AppNfcReader {
  Future<bool> isNfcAvailable();

  Future<void> startListening({
    required void Function(String tagName, int count) onDoseMarked,
    required void Function(String error) onError,
  });

  Future<void> stopListening();

  void pauseScanning();

  void resumeScanning();

  Future<void> scanAndWriteTag({
    required void Function(dynamic tag, String tagId) onSuccess,
    required void Function(String error) onError,
  });

  /// Marks doses for a tag; shared logic for foreground and background taps.
  Future<DoseResult> markDosesForTag(String tagId);
}
