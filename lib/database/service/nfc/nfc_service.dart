import 'package:flutter/foundation.dart';
import 'package:med_track/database/ioc/ioc_container.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/database/service/auth_service.dart';
import 'package:med_track/database/service/dose_event/dose_event_database_service.dart';
import 'package:med_track/database/service/medication_database_service.dart';
import 'package:med_track/database/service/nfc/nfc_tag_database_service.dart';
import 'package:med_track/utils/nfc_tag_formatter.dart';
import 'package:nfc_manager/nfc_manager.dart';

/// NFC service - handles all NFC operations
class NfcService {
  static const String packageName = 'pv292.fi.muni.cz.med_track';

  bool _isSessionActive = false;
  bool _isPaused = false;
  Future<bool> isNfcAvailable() => NfcManager.instance.isAvailable();
  void pauseScanning() => _isPaused = true;
  void resumeScanning() => _isPaused = false;

  /// Start listening for NFC tags
  /// Automatically marks doses when known tag is scanned
  Future<void> startListening({
    required void Function(String tagName, int count) onDoseMarked,
    required void Function(String error) onError,
  }) async {
    if (_isSessionActive) {
      debugPrint('[NFC] startListening: Session already active, skipping');
      return;
    }
    if (!await isNfcAvailable()) {
      debugPrint('[NFC] startListening: NFC not available');
      return;
    }

    debugPrint('[NFC] Starting NFC listening session');
    _isSessionActive = true;

    NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        final tagId = NfcTagFormatter.extractTagId(tag);
        debugPrint('[NFC] Tag discovered: $tagId (paused: $_isPaused)');

        if (_isPaused) return;
        if (tagId == null) return;

        final result = await markDosesForTag(tagId);
        if (result.success) {
          onDoseMarked(result.tagName!, result.count!);
        } else {
          onError(result.error!);
        }
      },
    );
  }

  /// Stop listening for NFC tags
  Future<void> stopListening() async {
    if (!_isSessionActive) return;
    debugPrint('[NFC] Stopping NFC listening session');
    await NfcManager.instance.stopSession();
    _isSessionActive = false;
  }

  /// Scan a tag once (for selection of existing tags)
  Future<void> scanTag({
    required void Function(NfcTag tag) onTagDiscovered,
    required void Function() onError,
  }) async {
    if (_isSessionActive) {
      await stopListening();
    }

    _isSessionActive = true;

    NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        await stopListening();
        onTagDiscovered(tag);
      },
      onError: (_) async {
        await stopListening();
        onError();
      },
    );
  }

  /// Scan, write NDEF, and return tag for registration
  Future<void> scanAndWriteTag({
    required void Function(NfcTag tag, String tagId) onSuccess,
    required void Function(String error) onError,
  }) async {
    debugPrint('[NFC] scanAndWriteTag: Starting scan-and-write flow');

    if (_isSessionActive) {
      debugPrint('[NFC] scanAndWriteTag: Stopping existing session first');
      await stopListening();
    }

    _isSessionActive = true;
    bool hasProcessedTag = false;

    NfcManager.instance.startSession(
      onDiscovered: (NfcTag tag) async {
        // Prevent processing duplicate scans (tag stays near phone after write)
        if (hasProcessedTag) {
          debugPrint('[NFC] scanAndWriteTag: Ignoring duplicate scan (already processed)');
          return;
        }
        hasProcessedTag = true;

        final tagId = NfcTagFormatter.extractTagId(tag);
        debugPrint('[NFC] scanAndWriteTag: Tag discovered: $tagId');

        if (tagId == null) {
          debugPrint('[NFC] scanAndWriteTag: Failed to extract tag ID');
          await stopListening();
          onError('Could not read tag ID');
          return;
        }

        // Write NDEF record while we still have the tag
        final writeSuccess = await writeAppLaunchRecord(tag, tagId);

        if (!writeSuccess) {
          debugPrint('[NFC] scanAndWriteTag: Write failed, aborting');
          await stopListening();
          onError('Failed to write to tag. Make sure tag is writable and try again.');
          return;
        }

        // Keep session active to show success dialog
        // Session will be stopped when dialog is dismissed or when user moves phone away
        debugPrint('[NFC] scanAndWriteTag: Write successful, keeping session active during dialog');
        
        onSuccess(tag, tagId);
      },
      onError: (error) async {
        debugPrint('[NFC] scanAndWriteTag: Session error: $error');
        await stopListening();
        onError('Error scanning tag');
      },
    );
  }

  /// Write app launch record to tag
  Future<bool> writeAppLaunchRecord(NfcTag tag, String tagId) async {
    debugPrint('[NFC] Writing app launch record to tag: $tagId');
    try {
      final ndef = Ndef.from(tag);
      if (ndef == null) {
        debugPrint('[NFC] Write failed: Tag does not support NDEF');
        return false;
      }
      if (!ndef.isWritable) {
        debugPrint('[NFC] Write failed: Tag is not writable (read-only or locked)');
        return false;
      }

      // Text record with tag ID
      final textRecord = NdefRecord(
        typeNameFormat: NdefTypeNameFormat.nfcWellknown,
        type: Uint8List.fromList('T'.codeUnits),
        identifier: Uint8List(0),
        payload: Uint8List.fromList('en$tagId'.codeUnits),
      );

      // Android Application Record - makes tag open the app
      final aarRecord = NdefRecord(
        typeNameFormat: NdefTypeNameFormat.nfcExternal,
        type: Uint8List.fromList('android.com:pkg'.codeUnits),
        identifier: Uint8List(0),
        payload: Uint8List.fromList(packageName.codeUnits),
      );

      final message = NdefMessage([textRecord, aarRecord]);
      if (message.byteLength > ndef.maxSize) {
        debugPrint('[NFC] Write failed: Message size (${message.byteLength}) exceeds tag capacity (${ndef.maxSize})');
        return false;
      }

      await ndef.write(message);
      debugPrint('[NFC] Write successful: AAR for $packageName written to tag');
      return true;
    } catch (e, stackTrace) {
      debugPrint('[NFC] Write error: $e');
      debugPrint('[NFC] Stack trace: $stackTrace');
      return false;
    }
  }

  /// Mark doses for a tag ID
  Future<DoseResult> markDosesForTag(String tagId) async {
    debugPrint('[NFC] markDosesForTag: Processing tag $tagId');

    final auth = get<AuthService>();
    final userId = auth.user?.uid;
    if (userId == null) {
      debugPrint('[NFC] markDosesForTag: User not authenticated');
      return DoseResult.failure('User not authenticated');
    }

    try {
      // Find tag
      final tagService = get<NfcTagDatabaseService>();
      final normalizedId = NfcTagFormatter.normalizeTagId(tagId);
      var tag = await tagService.findByTagId(userId, tagId);
      tag ??= await tagService.findByTagId(userId, normalizedId);

      if (tag == null) {
        debugPrint('[NFC] markDosesForTag: Tag not found in database');
        return DoseResult.failure('Unknown tag');
      }

      debugPrint('[NFC] markDosesForTag: Found tag "${tag.name}"');

      // Find medications assigned to this tag
      final medService = get<MedicationDatabaseService>();
      final medications = await medService.getUserMedications(userId);
      final assigned = medications.where((m) => m.nfcTagIds.contains(tag!.id)).toList();

      if (assigned.isEmpty) {
        debugPrint('[NFC] markDosesForTag: No medications assigned to this tag');
        return DoseResult.failure('No medications on tag "${tag.name}"');
      }

      debugPrint('[NFC] markDosesForTag: Found ${assigned.length} medication(s) assigned to tag');

      // Mark doses
      final doseService = get<DoseEventDatabaseService>();
      final now = DateTime.now();
      int marked = 0;

      for (final med in assigned) {
        if (!med.isActive) {
          debugPrint('[NFC] markDosesForTag: Skipping inactive medication "${med.name}"');
          continue;
        }

        final doseTime = _findDoseToMark(med, now);
        if (doseTime != null) {
          debugPrint('[NFC] markDosesForTag: Marking dose for "${med.name}" at $doseTime');
          await doseService.recordDose(
            userId: userId,
            medicationId: med.id,
            scheduledAt: doseTime,
            taken: true,
          );
          marked++;
        } else {
          debugPrint('[NFC] markDosesForTag: No pending dose for "${med.name}"');
        }
      }

      if (marked > 0) {
        debugPrint('[NFC] markDosesForTag: Marked $marked dose(s) for tag "${tag.name}"');
        return DoseResult.success(tag.name, marked);
      } else {
        debugPrint('[NFC] markDosesForTag: No doses to mark right now');
        return DoseResult.failure('No doses to mark right now');
      }
    } catch (e, stackTrace) {
      debugPrint('[NFC] markDosesForTag: Error: $e');
      debugPrint('[NFC] Stack trace: $stackTrace');
      return DoseResult.failure('Error: $e');
    }
  }


  /// Find the dose to mark based on medication schedule
  DateTime? _findDoseToMark(Medication med, DateTime now) {
    // Check if today is a scheduled day
    if (!med.scheduleDays.contains(now.weekday)) return null;
    if (now.isBefore(med.startDate)) return null;

    final today = DateTime(now.year, now.month, now.day);
    DateTime? latestDose;

    for (final timeStr in med.scheduleTimes) {
      final parts = timeStr.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);

      final doseTime = DateTime(today.year, today.month, today.day, hour, minute);

      // Only consider doses that have passed
      if (doseTime.isBefore(now)) {
        if (latestDose == null || doseTime.isAfter(latestDose)) {
          latestDose = doseTime;
        }
      }
    }

    return latestDose;
  }
}

/// Simple result class for dose marking
class DoseResult {
  final bool success;
  final String? tagName;
  final int? count;
  final String? error;

  DoseResult._({required this.success, this.tagName, this.count, this.error});

  factory DoseResult.success(String tagName, int count) =>
      DoseResult._(success: true, tagName: tagName, count: count);

  factory DoseResult.failure(String error) =>
      DoseResult._(success: false, error: error);
}
