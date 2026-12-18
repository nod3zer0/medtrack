// Example Firebase configuration placeholder.
//
// The public repository deliberately ships no real Firebase credentials.
// To build and run the production app (non-demo mode), generate your own
// configuration with the FlutterFire CLI:
//
//   flutter pub global activate flutterfire_cli
//   flutterfire configure
//
// This creates `lib/firebase_options.dart` (gitignored) and
// `android/app/google-services.json` (gitignored) for YOUR Firebase project.
// The demo mode (`lib/main_demo.dart`) needs no Firebase setup at all.
//
// This file documents the expected shape and is safe to commit.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

/// Placeholder options that intentionally contain no credentials.
/// Replace by running `flutterfire configure` for your own project.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => const FirebaseOptions(
    apiKey: 'YOUR-API-KEY',
    appId: 'YOUR-APP-ID',
    messagingSenderId: 'YOUR-SENDER-ID',
    projectId: 'your-project-id',
    authDomain: 'your-project-id.firebaseapp.com',
    storageBucket: 'your-project-id.appspot.com',
  );
}
