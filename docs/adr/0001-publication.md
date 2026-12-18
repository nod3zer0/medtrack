# ADR 0001: Publication of MedTrack as a public portfolio repository

- Status: Accepted
- Date: 2026-12-18
- Deciders: Ivan Yatskiv, René Češka

## Context

MedTrack was developed as a university team project (PV292, Faculty of
Informatics, Masaryk University) in a private GitLab repository. The authors
want to publish it on GitHub as part of a public portfolio. That involves
decisions about licensing, secrets, and repository hygiene that are hard to
reverse after publication.

The original repository contains:

- a working Flutter app backed by Firebase (Authentication + Firestore),
- real Firebase client configuration committed to Git
  (`android/app/google-services.json`, `lib/firebase_options.dart`,
  `firebase.json`),
- a vendored third-party package (`packages/nfc_manager`,
  flutter-nfc-manager 3.4.0, MIT),
- Git history authored by both contributors under several identities.

## Decisions

### 1. License: AGPL-3.0, joint copyright

The repository is published under the **GNU Affero General Public License
v3.0** with joint copyright held by **Ivan Yatskiv and René Češka**. Both
authors approved this choice. No LICENSE existed in the project before; the
license is added at publication time and applies to the whole repository
except `packages/nfc_manager`, which keeps its **MIT** license and original
copyright (© 2019 Naoki Okada) — the vendored copy preserves its own
`LICENSE` file.

### 2. Remove Firebase credentials from the entire history

The Firebase client configuration files are **not** secrets in the
cryptographic sense, but they identify a specific Firebase project and were
never meant for a public audience. They are removed from the repository:

- `git filter-repo --invert-paths` removed
  `android/app/google-services.json`, `lib/firebase_options.dart`, and
  `firebase.json` from **all commits**, not just HEAD.
- `.gitignore` now excludes those paths (and `.env`) so they cannot be
  re-committed accidentally.
- `lib/firebase_options_example.dart` documents the expected shape with
  explicit `YOUR-*` placeholders; contributors generate their own
  configuration with `flutterfire configure`.
- The `com.google.gms.google-services` Gradle plugin was made opt-in
  (commented out) so the Android build works without the config file.
- The keys embedded in the deleted files must still be treated as
  compromised: the original Firebase project should be deleted or its API
  keys restricted/rotated. (This happens outside the repository.)

### 3. Demo mode instead of mocked screenshots

The README requires screenshots that show the real application. Since the
public repository must not depend on the authors' Firebase project, a
**demo mode** was added (`lib/main_demo.dart`, `lib/demo/`):

- an in-memory backend implements the same service contracts
  (`lib/database/service/service_contracts.dart`) as the Firebase services,
  registered in `get_it` under the production types;
- deterministic demo data (medications, a registered NFC tag, two weeks of
  dose history) is generated at startup;
- NFC tap simulation drives the same dose-marking pipeline as hardware.

All README screenshots are captured from this demo build running in a
browser; nothing is mocked up or photoshopped, and no real user data is
shown. Feature-gated production code was not modified beyond introducing
the service contracts and the demo registrations.

### 4. Tests and CI

Unit tests were added for the pure logic that carries the product's value
(dose scheduling, adherence calculation, dose-event status classification)
and for the in-memory backend used by demo mode. GitHub Actions runs
`flutter analyze` and `flutter test` on every push and pull request.
No CI step touches Firebase; all tests run offline.

### 5. History preservation and attribution

The full commit history is preserved (authorship is part of the record);
commit messages are left as they were. Authorship diversity (multiple
identities per person) is documented in the README rather than rewritten,
because rewriting identities would falsify the record. The README states
each author's contribution explicitly.

### 6. No production data

No production backend was contacted during preparation, no real user data
was exported, and the demo data is synthetic. The student project's Firebase
project is not referenced anywhere in the published repository.

## Consequences

- Anyone can build and run the full UI in demo mode without any external
  service; production mode requires each contributor to create their own
  Firebase project.
- The Git history is rewritten once (credential purge); all existing commit
  hashes change. The old GitLab repository remains the archival record of
  the original hashes.
- The AGPL-3.0 license means any fork that offers the software over a
  network must publish its source — appropriate for a portfolio project
  intended to stay open.
- Vendored `nfc_manager` stays under MIT; if it is updated later, the
  license file must be preserved again.

## Verification

- `dart format --output=none --set-exit-if-changed lib test` reports no changes.
- `flutter analyze` reports no issues.
- All 37 tests pass for scheduling, adherence, dose-event state, and in-memory services.
- Both `flutter build web --target=lib/main_demo.dart` and `flutter build web` succeed. The only build warning is the upstream `flutter_timezone` WebAssembly dry-run notice.
- README screenshots were captured from the real in-memory demo application.
- Verification also corrected `copyWith(takenAt: null)` so dose unmarking works, fixed the inclusive 7-day adherence window, isolated demo fixtures, and made threshold tests use an injected exact time.
