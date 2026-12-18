import 'dart:async';

import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/database/model/nfc_tag.dart';

import 'demo_data.dart';

/// In-memory implementation of the repository operations used by the app.
///
/// Mirrors the semantics of [FirestoreRepository] for the operations the UI
/// exercises (create/get/update/delete/observe), without any network access.
/// Streams are broadcast so the widget tree can re-render on every mutation,
/// like Firestore's snapshot streams.
class InMemoryStore<T> {
  final Map<String, T> _items = {};
  final _controller = StreamController<List<T>>.broadcast();
  List<T> _latest = const [];

  void _emit() {
    _latest = List<T>.unmodifiable(_items.values);
    if (!_controller.isClosed) {
      _controller.add(_latest);
    }
  }

  /// Stream that always delivers the current contents immediately on
  /// subscription (like Firestore snapshot streams), then every mutation.
  Stream<List<T>> get stream async* {
    yield _latest;
    yield* _controller.stream;
  }

  Future<void> create(String id, T item) async {
    _items[id] = item;
    _emit();
  }

  T? get(String id) => _items[id];

  Future<void> update(String id, T item) async {
    _items[id] = item;
    _emit();
  }

  Future<void> delete(String id) async {
    _items.remove(id);
    _emit();
  }

  List<T> all() => List<T>.unmodifiable(_items.values);

  /// Re-emits the current contents to existing listeners.
  void replay() => _emit();

  void close() => _controller.close();

  void clear() => _items.clear();
}

/// All in-memory state for one demo session.
class DemoState {
  final InMemoryStore<Medication> medications = InMemoryStore();
  final InMemoryStore<DoseEvent> doseEvents = InMemoryStore();
  final InMemoryStore<NfcTag> nfcTags = InMemoryStore();
  bool notificationsEnabled = false;
  int reminderMinutes = 15;
  String? signedInUserId;
}

/// Singleton holder so services and pages reach the same demo state.
class DemoSession {
  DemoSession._();

  static final DemoSession instance = DemoSession._();

  final DemoState state = DemoState();
  bool initialized = false;

  void initialize() {
    if (initialized) return;
    initialized = true;

    final now = DateTime.now();
    for (final med in demoMedications) {
      state.medications.create(med.id, med);
    }
    state.nfcTags.create(demoTag.id, demoTag);
    final events = buildDemoDoseEvents(medications: demoMedications, now: now);
    for (final event in events) {
      state.doseEvents.create(event.id, event);
    }
    state.signedInUserId = demoUser.id;

    // Push the freshly filled stores to any existing listeners and make
    // new subscribers see data immediately (mirrors Firestore snapshot
    // behavior, which always delivers the current state on subscribe).
    state.medications.replay();
    state.doseEvents.replay();
    state.nfcTags.replay();
  }

  void reset() {
    state.medications.clear();
    state.doseEvents.clear();
    state.nfcTags.clear();
    initialized = false;
    state.notificationsEnabled = false;
    state.reminderMinutes = 15;
    state.signedInUserId = null;
    initialize();
  }
}
