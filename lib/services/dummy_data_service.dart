import 'package:rxdart/rxdart.dart';

import '../models/medication_model.dart';
import '../models/dose_model.dart';
import '../models/dose_status.dart';
import '../models/user_model.dart';
import 'data_service.dart';

class DummyDataService implements DataService {
  static final DummyDataService _instance = DummyDataService._internal();
  factory DummyDataService() => _instance;
  DummyDataService._internal() {
    _initializeMedications();
    _initializeDoses();
  }

  @override
  final UserModel currentUser = UserModel(
    id: 'user1',
    email: 'test@example.com',
    name: 'Jan Novák',
    createdAt: DateTime.now().subtract(const Duration(days: 30)),
    notificationsEnabled: true,
  );

  final _medicationsSubject = BehaviorSubject<List<MedicationModel>>.seeded([]);
  final _dosesSubject = BehaviorSubject<List<DoseModel>>.seeded([]);

  Stream<List<MedicationModel>> get medicationsStream => _medicationsSubject.stream;
  Stream<List<DoseModel>> get dosesStream => _dosesSubject.stream;

  @override
  List<MedicationModel> get medications => _medicationsSubject.value;

  void _initializeMedications() {
    _medicationsSubject.add([
    MedicationModel(
      id: 'med1',
      userId: 'user1',
      name: 'Aspirin 100mg',
      dosage: '1 tableta',
      times: ['08:00'],
      notes: 'Užívat po jídle',
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
    ),
    MedicationModel(
      id: 'med2',
      userId: 'user1',
      name: 'Vitamin D3',
      dosage: '1 kapsle',
      times: ['12:00'],
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
    ),
    MedicationModel(
      id: 'med3',
      userId: 'user1',
      name: 'Omega-3',
      dosage: '2 kapsle',
      times: ['18:00'],
      notes: 'S tučným jídlem',
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    ),
    MedicationModel(
      id: 'med4',
      userId: 'user1',
      name: 'Magnesium',
      dosage: '1 tableta',
      times: ['21:00'],
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
    ]);
  }

  void _initializeDoses() {
    final now = DateTime.now();
    _dosesSubject.add([
      DoseModel(
        id: 'dose1',
        userId: 'user1',
        medicationId: 'med1',
        medicationName: 'Aspirin 100mg',
        dosage: '1 tableta',
        scheduledTime: DateTime(now.year, now.month, now.day, 8, 0),
        takenAt: DateTime(now.year, now.month, now.day, 8, 15),
        status: DoseStatus.taken,
      ),
      DoseModel(
        id: 'dose2',
        userId: 'user1',
        medicationId: 'med2',
        medicationName: 'Vitamin D3',
        dosage: '1 kapsle',
        scheduledTime: DateTime(now.year, now.month, now.day, 12, 0),
        takenAt: DateTime(now.year, now.month, now.day, 12, 5),
        status: DoseStatus.taken,
      ),
      DoseModel(
        id: 'dose3',
        userId: 'user1',
        medicationId: 'med3',
        medicationName: 'Omega-3',
        dosage: '2 kapsle',
        scheduledTime: DateTime(now.year, now.month, now.day, 18, 0),
        status: DoseStatus.pending,
      ),
      DoseModel(
        id: 'dose4',
        userId: 'user1',
        medicationId: 'med4',
        medicationName: 'Magnesium',
        dosage: '1 tableta',
        scheduledTime: DateTime(now.year, now.month, now.day, 21, 0),
        status: DoseStatus.pending,
      ),
    ]);
  }

  @override
  List<DoseModel> getTodayDoses() {
    return _dosesSubject.value;
  }

  @override
  List<DoseModel> getDoseHistory(int days) {
    final now = DateTime.now();
    final history = <DoseModel>[];
    
    for (int i = 1; i <= days; i++) {
      final date = now.subtract(Duration(days: i));
      history.addAll([
        DoseModel(
          id: 'hist_${i}_1',
          userId: 'user1',
          medicationId: 'med1',
          medicationName: 'Aspirin 100mg',
          dosage: '1 tableta',
          scheduledTime: DateTime(date.year, date.month, date.day, 8, 0),
          takenAt: DateTime(date.year, date.month, date.day, 8, 10),
          status: DoseStatus.taken,
        ),
        DoseModel(
          id: 'hist_${i}_2',
          userId: 'user1',
          medicationId: 'med2',
          medicationName: 'Vitamin D3',
          dosage: '1 kapsle',
          scheduledTime: DateTime(date.year, date.month, date.day, 12, 0),
          takenAt: DateTime(date.year, date.month, date.day, 12, 5),
          status: DoseStatus.taken,
        ),
      ]);
    }
    
    return history;
  }

  @override
  Map<String, dynamic> getStatistics() {
    final todayDoses = _dosesSubject.value;
    final todayTaken = todayDoses.where((d) => d.status == DoseStatus.taken).length;
    final todayTotal = todayDoses.length;
    final todayProgress = todayTotal > 0 ? todayTaken / todayTotal : 0.0;
    
    return {
      'todayProgress': todayProgress,
      'todayTaken': todayTaken,
      'todayTotal': todayTotal,
      'weekSuccess': 0.87,
      'thisWeek': {
        'taken': 52,
        'total': 60,
      },
      'thisMonth': {
        'taken': 215,
        'total': 248,
      },
      'allTime': {
        'taken': 687,
        'total': 780,
      },
    };
  }

  @override
  void markDoseAsTaken(String doseId) {
    final doses = _dosesSubject.value;
    final doseIndex = doses.indexWhere((d) => d.id == doseId);
    
    if (doseIndex == -1) return;
    
    final dose = doses[doseIndex];
    doses[doseIndex] = DoseModel(
      id: dose.id,
      userId: dose.userId,
      medicationId: dose.medicationId,
      medicationName: dose.medicationName,
      dosage: dose.dosage,
      scheduledTime: dose.scheduledTime,
      takenAt: DateTime.now(),
      status: DoseStatus.taken,
    );
    
    _dosesSubject.add(doses);
  }

  @override
  void markDoseAsNotTaken(String doseId) {
    final doses = _dosesSubject.value;
    final doseIndex = doses.indexWhere((d) => d.id == doseId);
    
    if (doseIndex == -1) return;
    
    final dose = doses[doseIndex];
    doses[doseIndex] = DoseModel(
      id: dose.id,
      userId: dose.userId,
      medicationId: dose.medicationId,
      medicationName: dose.medicationName,
      dosage: dose.dosage,
      scheduledTime: dose.scheduledTime,
      takenAt: null,
      status: DoseStatus.pending,
    );
    
    _dosesSubject.add(doses);
  }

  @override
  void updateUserSettings({bool? notificationsEnabled}) {
    // In a real implementation, this would update the user in the database
    // For now, we just update the in-memory user object
    if (notificationsEnabled != null) {
      // Since UserModel is immutable, we would need to recreate it
      // For dummy service, we'll just print a message
      print('User notifications updated to: $notificationsEnabled');
    }
  }

  @override
  Future<void> addMedication(MedicationModel medication) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final meds = _medicationsSubject.value;
    _medicationsSubject.add([...meds, medication]);
  }

  @override
  Future<void> updateMedication(MedicationModel medication) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final meds = _medicationsSubject.value;
    final medIndex = meds.indexWhere((m) => m.id == medication.id);
    
    if (medIndex == -1) return;
    
    meds[medIndex] = medication;
    _medicationsSubject.add(meds);
  }

  @override
  Future<void> deleteMedication(String medicationId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final meds = _medicationsSubject.value;
    meds.removeWhere((m) => m.id == medicationId);
    _medicationsSubject.add(meds);
  }

  void dispose() {
    _medicationsSubject.close();
    _dosesSubject.close();
  }
}
