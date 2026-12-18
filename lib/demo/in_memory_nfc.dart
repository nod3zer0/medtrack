import 'dart:async';

import 'package:med_track/database/model/medication.dart';
import 'package:med_track/database/model/nfc_tag.dart';
import 'package:med_track/database/service/nfc/nfc_service.dart'
    show DoseResult;
import 'package:med_track/database/service/service_contracts.dart';
import 'package:med_track/demo/in_memory_services.dart';

/// In-memory NFC facade for demo mode.
///
/// Implements the same surface as the production [NfcService] but instead
/// of talking to nfc_manager it exposes a [tapTag] hook that simulates a
/// physical tag scan, driving the identical dose-marking pipeline
/// (find tag -> find assigned active medications -> mark latest due dose).
class InMemoryNfcService implements AppNfcReader {
  final InMemoryDoseEventService _doseEvents;
  final InMemoryMedicationService _medications;
  final InMemoryNfcTagService _tags;
  final AppAuth _auth;

  InMemoryNfcService({
    required InMemoryDoseEventService doseEvents,
    required InMemoryMedicationService medications,
    required InMemoryNfcTagService tags,
    required AppAuth auth,
  }) : _doseEvents = doseEvents,
       _medications = medications,
       _tags = tags,
       _auth = auth;

  bool _isSessionActive = false;
  bool _isPaused = false;
  void Function(String tagName, int count)? _onDoseMarked;
  void Function(String error)? _onError;

  @override
  Future<bool> isNfcAvailable() async => true;

  @override
  Future<void> startListening({
    required void Function(String tagName, int count) onDoseMarked,
    required void Function(String error) onError,
  }) async {
    _isSessionActive = true;
    _isPaused = false;
    _onDoseMarked = onDoseMarked;
    _onError = onError;
  }

  @override
  Future<void> stopListening() async {
    _isSessionActive = false;
    _onDoseMarked = null;
    _onError = null;
  }

  @override
  Future<void> pauseScanning() async => _isPaused = true;

  @override
  Future<void> resumeScanning() async => _isPaused = false;

  @override
  Future<void> scanAndWriteTag({
    required void Function(NfcTag tag, String tagId) onSuccess,
    required void Function(String error) onError,
  }) async {
    // Demo mode cannot write to hardware; the NFC management page reports
    // the write result through this callback. Surface the limitation the
    // same way a failed hardware write would be.
    onError(
      'Writing to physical tags requires an NFC device. '
      'The demo tag is pre-registered.',
    );
  }

  /// Simulates tapping the virtual demo tag. Behaves like the platform
  /// layer calling the app with a discovered tag id: resolves the tag,
  /// marks the latest due doses, and reports through the active session
  /// callbacks.
  Future<DoseResult> tapTag(String tagId) async {
    if (_isPaused) {
      return DoseResult.failure('Scanning is paused');
    }
    final result = await markDosesForTag(tagId);
    if (_isSessionActive) {
      if (result.success) {
        _onDoseMarked?.call(result.tagName!, result.count!);
      } else {
        _onError?.call(result.error!);
      }
    }
    return result;
  }

  @override
  Future<DoseResult> markDosesForTag(String tagId) async {
    final userId = _auth.userId;
    if (userId == null) return DoseResult.failure('User not authenticated');

    var tag = await _tags.findByTagId(userId, tagId);
    tag ??= await _tags.findTagWithFallback(userId, tagId);
    if (tag == null) return DoseResult.failure('Unknown tag');

    final medications = await _medications.getUserMedications(userId);
    final assigned = medications
        .where((m) => m.nfcTagIds.contains(tag!.id))
        .toList();
    if (assigned.isEmpty) {
      return DoseResult.failure('No medications on tag "${tag.name}"');
    }

    final now = DateTime.now();
    var marked = 0;
    for (final med in assigned.where((m) => m.isActive)) {
      final doseTime = _findDoseToMark(med, now);
      if (doseTime == null) continue;
      await _doseEvents.recordDose(
        userId: userId,
        medicationId: med.id,
        scheduledAt: doseTime,
        taken: true,
      );
      marked++;
    }

    if (marked > 0) return DoseResult.success(tag.name, marked);
    return DoseResult.failure('No doses to mark right now');
  }

  /// Latest scheduled time today already in the past — the dose a tap
  /// would confirm. Mirrors the production logic in [NfcService].
  DateTime? _findDoseToMark(Medication med, DateTime now) {
    if (!med.scheduleDays.contains(now.weekday)) return null;
    if (now.isBefore(med.startDate)) return null;

    final today = DateTime(now.year, now.month, now.day);
    DateTime? latestDose;

    for (final timeStr in med.scheduleTimes) {
      final parts = timeStr.split(':');
      final doseTime = DateTime(
        today.year,
        today.month,
        today.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      if (doseTime.isBefore(now) &&
          (latestDose == null || doseTime.isAfter(latestDose))) {
        latestDose = doseTime;
      }
    }
    return latestDose;
  }
}
