import 'dart:async';

import 'package:med_track/database/model/app_user.dart';
import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/database/model/nfc_tag.dart';
import 'package:med_track/database/service/service_contracts.dart';
import 'package:med_track/demo/demo_data.dart';
import 'package:med_track/demo/in_memory_state.dart';
import 'package:med_track/utils/nfc_tag_formatter.dart';

/// In-memory implementations of the app service contracts, used in demo
/// mode. They are registered in GetIt under the production service types
/// (see [DemoScope]) so pages resolve them unchanged.
class InMemoryAuthService implements AppAuth {
  final DemoSession _session;

  InMemoryAuthService(this._session);

  @override
  String? get userId => _session.state.signedInUserId;

  @override
  String? get uid => userId;

  @override
  String? get displayName => demoUser.name;

  @override
  Future<void> signIn({required String email, required String password}) async {
    // The demo user is always signed in; credentials are not verified
    // because nothing is stored.
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    throw UnsupportedError('Registration is not available in demo mode');
  }

  @override
  Future<void> updateDisplayName(String username) async {
    throw UnsupportedError('Profile rename is not available in demo mode');
  }

  @override
  Future<void> signOut() async {
    // Demo mode always stays signed in; there is no sign-in screen to
    // return to.
    throw UnsupportedError('Sign-out is not available in demo mode');
  }

  @override
  Future<void> resetPasswordFromCurrentPassword({
    required String currentPassword,
    required String newPassword,
    required String email,
  }) async {
    throw UnsupportedError('Password change is not available in demo mode');
  }

  @override
  Future<void> deleteUser({
    required String currentPassword,
    required String email,
  }) async {
    throw UnsupportedError('Account deletion is not available in demo mode');
  }
}

/// In-memory user store. The demo profile is mutable in-memory only; the
/// stream re-emits on every update so the profile page reacts live.
class InMemoryUserService implements AppUserService {
  final DemoSession _session;
  final _controller = StreamController<AppUser?>.broadcast();

  InMemoryUserService(this._session);

  AppUser get _user => AppUser(
    id: demoUser.id,
    email: demoUser.email,
    name: demoUser.name,
    notificationsEnabled: _session.state.notificationsEnabled,
    reminderMinutes: _session.state.reminderMinutes,
  );

  void _emit() {
    if (!_controller.isClosed) _controller.add(_user);
  }

  @override
  Stream<AppUser?> observe(String id) {
    // Emit the current state on subscription, like Firestore snapshots do.
    scheduleMicrotask(_emit);
    return _controller.stream;
  }

  @override
  Future<void> create(AppUser user) async {
    _emit();
  }

  @override
  Future<void> update(String id, AppUser user) async {
    _session.state.notificationsEnabled = user.notificationsEnabled;
    _session.state.reminderMinutes = user.reminderMinutes;
    _emit();
  }

  @override
  Future<AppUser?> findByEmail(String email) async => null;

  /// Settings accessors used by the demo profile entry point.
  bool get notificationsEnabled => _session.state.notificationsEnabled;
  int get reminderMinutes => _session.state.reminderMinutes;

  Future<void> setNotificationsEnabled(bool enabled) async {
    _session.state.notificationsEnabled = enabled;
    _emit();
  }

  Future<void> setReminderMinutes(int minutes) async {
    _session.state.reminderMinutes = minutes;
    _emit();
  }

  void dispose() => _controller.close();
}

/// In-memory medication store backed by [DemoState.medications].
class InMemoryMedicationService implements AppMedicationService {
  final DemoSession _session;
  InMemoryDoseEventService? _doseEvents;
  final void Function()? onMedicationChanged;

  InMemoryMedicationService(this._session, {this.onMedicationChanged});

  void attachDoseEvents(InMemoryDoseEventService doseEvents) {
    _doseEvents = doseEvents;
  }

  InMemoryDoseEventService get doseEvents {
    assert(_doseEvents != null, 'attachDoseEvents must be called first');
    return _doseEvents!;
  }

  @override
  Stream<List<Medication>> observeUserMedications(String userId) =>
      _session.state.medications.stream;

  @override
  Future<List<Medication>> getUserMedications(String userId) async =>
      _session.state.medications.all();

  @override
  Future<void> create(Medication medication) async {
    await _session.state.medications.create(medication.id, medication);
    await doseEvents.regenerateFutureEventsFor(medication);
    onMedicationChanged?.call();
  }

  @override
  Future<void> update(String id, Medication medication) async {
    await _session.state.medications.update(id, medication);
    await doseEvents.regenerateFutureEventsFor(medication);
    onMedicationChanged?.call();
  }

  @override
  Future<void> delete(String id) async {
    // Cascade delete of dose events, like the production service.
    final events = _session.state.doseEvents
        .all()
        .where((e) => e.medicationId == id)
        .toList();
    for (final event in events) {
      await _session.state.doseEvents.delete(event.id);
    }
    await _session.state.medications.delete(id);
    onMedicationChanged?.call();
  }
}

/// In-memory dose event store backed by [DemoState.doseEvents].
class InMemoryDoseEventService implements AppDoseEventService {
  final DemoSession _session;

  InMemoryDoseEventService(this._session);

  /// Drops untaken future events for the medication and recreates events
  /// for the next 7 days from its schedule, mirroring the production
  /// creation service. Taken history is preserved so adherence statistics
  /// survive edits.
  Future<void> regenerateFutureEventsFor(Medication medication) async {
    final now = DateTime.now();
    final all = _session.state.doseEvents.all();
    for (final event in all) {
      if (event.medicationId == medication.id && event.takenAt == null) {
        await _session.state.doseEvents.delete(event.id);
      }
    }

    final start = DateTime(now.year, now.month, now.day);
    for (var i = 0; i < 7; i++) {
      final date = start.add(Duration(days: i));
      if (!medication.scheduleDays.contains(date.weekday)) continue;
      for (final timeStr in medication.scheduleTimes) {
        final parts = timeStr.split(':');
        final scheduledAt = DateTime(
          date.year,
          date.month,
          date.day,
          int.parse(parts[0]),
          int.parse(parts[1]),
        );
        if (!scheduledAt.isAfter(now)) continue;
        final id =
            'demo-${medication.id}-${scheduledAt.millisecondsSinceEpoch}';
        if (_session.state.doseEvents.get(id) != null) continue;
        await _session.state.doseEvents.create(
          id,
          DoseEvent(
            id: id,
            userId: medication.userId,
            medicationId: medication.id,
            scheduledAt: scheduledAt,
          ),
        );
      }
    }
  }

  @override
  Stream<List<DoseEvent>> observeUserDoseEvents(String userId) => _session
      .state
      .doseEvents
      .stream
      .map((events) => events.where((e) => e.userId == userId).toList());

  @override
  Stream<List<DoseEvent>> observeTodayEvents(String userId) {
    final startOfDay = _startOfToday();
    final endOfDay = _endOfToday();
    return _session.state.doseEvents.stream.map((events) {
      return events
          .where(
            (e) =>
                e.userId == userId &&
                !e.scheduledAt.isBefore(startOfDay) &&
                !e.scheduledAt.isAfter(endOfDay),
          )
          .toList();
    });
  }

  @override
  Stream<List<DoseEvent>> observeMedicationEventsTodayAndEarlier(
    String medicationId, {
    int? limit,
  }) {
    final endOfToday = _endOfToday();
    return _session.state.doseEvents.stream.map((events) {
      final filtered = events
          .where(
            (e) =>
                e.medicationId == medicationId &&
                !e.scheduledAt.isAfter(endOfToday),
          )
          .toList();
      filtered.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
      if (limit != null && filtered.length > limit) {
        return filtered.sublist(0, limit);
      }
      return filtered;
    });
  }

  @override
  Future<void> recordDose({
    required String userId,
    required String medicationId,
    required DateTime scheduledAt,
    required bool taken,
  }) async {
    final existing = await _findEventBySchedule(
      userId: userId,
      medicationId: medicationId,
      scheduledAt: scheduledAt,
    );

    if (existing != null) {
      await _session.state.doseEvents.update(
        existing.id,
        existing.copyWith(
          takenAt: taken ? DateTime.now() : null,
          updatedAt: DateTime.now(),
        ),
      );
    } else if (taken) {
      final id = 'demo-$medicationId-${scheduledAt.millisecondsSinceEpoch}';
      await _session.state.doseEvents.create(
        id,
        DoseEvent(
          id: id,
          userId: userId,
          medicationId: medicationId,
          scheduledAt: scheduledAt,
          takenAt: DateTime.now(),
        ),
      );
    }
  }

  Future<DoseEvent?> _findEventBySchedule({
    required String userId,
    required String medicationId,
    required DateTime scheduledAt,
  }) async {
    final matches = _session.state.doseEvents.all().where(
      (event) =>
          event.medicationId == medicationId &&
          event.scheduledAt.year == scheduledAt.year &&
          event.scheduledAt.month == scheduledAt.month &&
          event.scheduledAt.day == scheduledAt.day &&
          event.scheduledAt.hour == scheduledAt.hour &&
          event.scheduledAt.minute == scheduledAt.minute,
    );
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Future<List<DoseEvent>> doseHistory(String userId) async {
    final events = _session.state.doseEvents
        .all()
        .where((e) => e.userId == userId)
        .toList();
    events.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    return events;
  }

  DateTime _startOfToday() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _endOfToday() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }
}

/// In-memory NFC tag store backed by [DemoState.nfcTags].
class InMemoryNfcTagService implements AppNfcTagService {
  final DemoSession _session;

  InMemoryNfcTagService(this._session);

  @override
  Future<List<NfcTag>> getUserTags(String userId) async =>
      _session.state.nfcTags.all();

  @override
  Stream<List<NfcTag>> observeUserTags(String userId) =>
      _session.state.nfcTags.stream;

  @override
  Future<NfcTag?> findByTagId(String userId, String tagId) async {
    final matches = _session.state.nfcTags
        .all()
        .where((t) => t.tagId == tagId)
        .toList();
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Future<NfcTag?> findTagWithFallback(String userId, String identifier) async {
    var tag = await findByTagId(userId, identifier);
    if (tag == null && identifier.contains(':')) {
      tag = await findByTagId(
        userId,
        NfcTagFormatter.normalizeTagId(identifier),
      );
    }
    return tag;
  }

  @override
  Future<void> create(NfcTag tag) => _session.state.nfcTags.create(tag.id, tag);

  @override
  Future<void> update(String id, NfcTag tag) =>
      _session.state.nfcTags.update(id, tag);

  @override
  Future<void> delete(String id) => _session.state.nfcTags.delete(id);
}
