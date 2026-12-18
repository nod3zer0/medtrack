# MedTrack

MedTrack is a cross-platform medication-tracking app built with Flutter. It
helps users keep up with regular doses through local reminders, a today
schedule, adherence statistics, and optional NFC tags attached to medication
boxes for one-tap dose confirmation.

**Platforms:** Android (primary), Web
**Language:** Dart / Flutter
**License:** AGPL-3.0 (see [LICENSE](LICENSE))

| Home | History | Medications | Profile |
| --- | --- | --- | --- |
| ![Home](docs/screenshots/demo-home.png) | ![History](docs/screenshots/demo-history.png) | ![Medications](docs/screenshots/demo-medlist.png) | ![Profile](docs/screenshots/demo-profile.png) |

*All screenshots are captured from the running application in demo mode with
synthetic data (see [Demo mode](#demo-mode)).*

## Features

- **Today schedule** — active medications and their doses for the current
  day, with taken/pending state and one-tap toggling.
- **Medication management** — add, edit, deactivate, and delete medications
  with per-day-of-week schedules and multiple daily times; dose events are
  generated ahead for the next 7 days and regenerated when a schedule
  changes.
- **Dose history** — grouped by day, with explicit *Taken*, *Missed* (with
  timestamp), and *Pending* status. Untaken past doses are displayed as
  "virtual" missed entries derived from the schedule, so history is complete
  even if the user never marked the dose.
- **Adherence statistics** — adherence rate over 7/30 days, weekly/monthly
  dose counts, and a "days without missed dose" streak, computed from the
  medication schedules and recorded dose events
  (`lib/utils/helpers/adherence_calculator.dart`).
- **Local notifications** — configurable reminders (0–60 min before the
  dose) scheduled with `flutter_local_notifications` for the next 7 days and
  extended automatically while the app is used (`lib/database/service/notification_service.dart`).
- **NFC dose confirmation** — write a launch record to an NFC tag, register
  it in the app, and mark the latest due dose by tapping the tag on the
  medication box. Foreground scanning, tag registration, and
  background/intent-based scanning are supported
  (`lib/database/service/nfc/`, `android/.../MainActivity.kt`).
- **Authentication** — email/password sign-up, sign-in, password change,
  and account deletion via Firebase Authentication (production mode).

## Architecture

```
lib/
  main.dart                  # Production entry point (Firebase-backed)
  main_demo.dart             # Demo entry point (in-memory, no Firebase)
  app_shell.dart             # Bottom navigation shell (Home/History/MedList/Profile)
  app_wrapper.dart           # Auth-state routing for the production app
  pages/                     # Screens: home, history, medication list/details,
                             # add/edit medication, profile, NFC management
  components/                # Reusable UI widgets (cards, chips, dialogs…)
  database/
    model/                   # AppUser, Medication, DoseEvent, NfcTag
                             # (json_serializable-generated .g.dart files)
    repository/              # Generic repository abstraction + Firestore
                             # implementation
    service/                 # Auth, user, medication, dose-event, NFC,
                             # notification services
    service/service_contracts.dart  # Backend-agnostic interfaces implemented
                             # by both the Firebase services and the demo
                             # in-memory services
  demo/                      # In-memory demo backend (see below)
  utils/                     # Constants, validators, helpers (adherence,
                             # scheduling, NFC tag id formatting)
packages/nfc_manager/        # Vendored copy of flutter-nfc-manager 3.4.0
                             # (MIT, © Naoki Okada) — see package LICENSE
```

Key design points:

- **Repository pattern.** Entities are stored through `FirestoreRepository<T>`;
  services add domain logic on top (cascade deletes, dose-event generation).
- **Service locator.** `get_it` wires services at startup
  (`lib/database/ioc/ioc_container.dart`); pages resolve dependencies through
  `get<T>()`. In demo mode the same locator returns in-memory
  implementations registered under the interfaces from
  `service_contracts.dart`, so pages are backend-agnostic.
- **Reactive UI.** Pages subscribe to Firestore snapshot streams through
  `HandlingStreamBuilder`, which centralizes loading/error handling.

## Demo mode

The repository ships an in-memory demo backend so the entire UI can be
explored without a Firebase project, network access, or NFC hardware:

```sh
flutter pub get
flutter run -d chrome --target=lib/main_demo.dart
# or on an Android device/emulator:
flutter run -d <device> --target=lib/main_demo.dart
```

- Data comes from `lib/demo/demo_data.dart`: three active medications, one
  inactive medication, a registered NFC tag, and two weeks of deterministic
  dose history. No real user data.
- Dose toggling, medication editing, tag management, and adherence
  statistics all work against the in-memory stores.
- The home screen has a **Tap the demo NFC tag** card that runs the same
  dose-marking pipeline as a physical tag scan (`InMemoryNfcService`).
- Not available in demo mode (they require a real account or hardware):
  sign-out/registration, password change, account deletion, writing to
  physical NFC tags, and actual system notifications.

## Production setup

Prerequisites: Flutter SDK 3.47.9 (the version verified in CI and used for the screenshots) and a Firebase project with **Firestore**
and **Authentication** (email/password) enabled.

1. Clone the repository and fetch dependencies:
   ```sh
   flutter pub get
   ```
2. Generate Firebase configuration for **your own** project:
   ```sh
   flutter pub global activate flutterfire_cli
   flutterfire configure
   ```
   This creates `android/app/google-services.json` and
   `lib/firebase_options.dart`. Both paths are gitignored — the public
   repository deliberately contains no Firebase credentials.
3. Run the app:
   ```sh
   flutter run                       # Android
   flutter run -d chrome             # Web
   ```
4. Deploy Firestore security rules matching this data model (users can read
   and write only their own documents). No rules file is included in this
   repository; treat that as part of your deployment.

## Tests

Static checks cover both production and demo entry points. Create placeholder options for the production import first; tests themselves do not initialize Firebase:

```sh
cp lib/firebase_options_example.dart lib/firebase_options.dart
flutter analyze
flutter test
```

- **Scheduling** (`test/medication_scheduling_test.dart`): next-dose
  computation, `HH:mm` parsing, weekday/time formatting.
- **Adherence** (`test/adherence_calculator_test.dart`): adherence
  percentage over a window, week/month formatting, streak counting.
- **Dose-event model** (`test/dose_event_model_test.dart`): taken/missed/
  upcoming classification around the late threshold.
- **Demo backend** (`test/in_memory_services_test.dart`): in-memory dose
  recording, NFC tag dose marking, and medication edit regeneration.

Run the analyzer with:

```sh
flutter analyze
```

## Security and privacy notes

- The public repository contains **no Firebase credentials**. Historical
  configuration files (`android/app/google-services.json`,
  `lib/firebase_options.dart`, `firebase.json`) were removed from the entire
  Git history before publication; the API keys they contained were part of a
  student project and should still be considered compromised — the original
  owners should rotate/disable them.
- All data (medication names, schedules, dose events, profile) is stored in
  the project's own Firebase Firestore and is visible to whoever controls
  that Firebase project. Do not enter real medical data into a project you
  do not control.
- Notifications are scheduled and displayed locally on the device; nothing
  is sent through push services.
- NFC tags store only a launch record and an identifier; no health data is
  written to tags.
- Demo mode runs entirely in memory; nothing leaves the device.

## Known limitations

- Android-oriented: iOS, Windows, macOS, and Linux are not configured
  (no platform folders); web works but NFC is unavailable there and
  notifications are Android-only.
- No automated Firestore security rules or integration tests against a real
  backend; services are covered by the in-memory demo tests only.
- Background NFC handling relies on intent delivery to `MainActivity`
  (singleTop launch mode); it processes tags delivered within the last
  5 minutes.
- Dose reminders require the exact-alarm permission on Android 12+.
- Android release signing is not configured; local builds use debug signing.
- Adherence "expected doses" only counts days within the active medication
  period and schedule; travel/timezone changes are not compensated.

## Authors and attribution

- **Ivan Yatskiv** — project architecture, data layer (models, Firestore
  repository, services), authentication, medication and history pages,
  notification scheduling.
- **René Češka** — NFC integration (tag scanning/writing pipeline, tag
  management UI, background tag-intent channel), background/notification
  wiring refinements, and codebase refactoring (service extraction, page
  restructuring, bug fixes). Commits: `nod3zer0`, `Rene Ceska`,
  `René Češka`.

The vendored `packages/nfc_manager` is a fork of
[flutter-nfc-manager](https://github.com/okadan/flutter-nfc-manager) 3.4.0,
MIT licensed, © 2019 Naoki Okada — its license file is preserved in
`packages/nfc_manager/LICENSE`.

## Contributing

This repository is published as part of a student portfolio; it is archived
as-is and issues/PRs may not be actively triaged. If you fork it:

- keep real Firebase credentials out of version control (both config paths
  are gitignored);
- `flutter analyze && flutter test` should pass before submitting changes;
- the vendored `packages/nfc_manager` retains its MIT license — leave the
  attribution intact.

## License

Copyright © 2025–2026 Ivan Yatskiv and René Češka.

This program is free software: you can redistribute it and/or modify it
under the terms of the **GNU Affero General Public License** as published by
the Free Software Foundation, either version 3 of the License, or (at your
option) any later version (see [LICENSE](LICENSE)).

This program is distributed in the hope that it will be useful, but WITHOUT
ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
FITNESS FOR A PARTICULAR PURPOSE. See the GNU Affero General Public License
for more details.
