import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:med_track/app_shell.dart';
import 'package:med_track/database/ioc/ioc_container.dart';
import 'package:med_track/database/service/nfc/nfc_service.dart';

/// Handles NFC tag scans from native Android when app is in background
class NfcBackgroundChannel {
  static const MethodChannel _channel = MethodChannel('med_track/nfc_background');

  static void initialize() {
    _channel.setMethodCallHandler(_handleMethod);
  }

  static Future<void> _handleMethod(MethodCall call) async {
    if (call.method == 'onNfcTagScanned') {
      final tagId = call.arguments as String;
      debugPrint('[NFC] Background scan received: $tagId');
      await _processNfcTag(tagId);

      // Navigate to medications page after processing
      final state = appShellKey.currentState;
      if (state != null && state.mounted) {
        (state as dynamic).navigateToHome();
      }
    }
  }

  static Future<void> _processNfcTag(String tagId) async {
    try {
      final nfcService = get<NfcService>();
      final result = await nfcService.markDosesForTag(tagId);
      if (result.success) {
        debugPrint('[NFC] Background scan marked ${result.count} dose(s) for tag "${result.tagName}"');
      } else {
        debugPrint('[NFC] Background scan failed: ${result.error}');
      }
    } catch (e, stackTrace) {
      debugPrint('[NFC] Background scan error: $e');
      debugPrint('[NFC] Stack trace: $stackTrace');
    }
  }
}

