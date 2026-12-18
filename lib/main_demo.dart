import 'package:flutter/material.dart';
import 'package:med_track/demo/demo_app.dart';
import 'package:med_track/demo/in_memory_state.dart';

/// Demo entry point.
///
/// ```sh
/// flutter run -d chrome --target=lib/main_demo.dart
/// flutter run -d <android-device> --target=lib/main_demo.dart
/// ```
///
/// Runs the full UI against in-memory demo data (see `lib/demo/`).
/// No Firebase project, network access, or NFC hardware is involved.
Future<void> main() async {
  // Fresh demo data on every launch.
  DemoSession.instance.reset();

  runApp(const DemoApp());
}
