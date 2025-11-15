import 'package:flutter/widgets.dart';

import '../models/medication_model.dart';
import '../services/medication_service.dart';

class MedicationProvider with ChangeNotifier {
  final MedicationService _medicationService;
  List<MedicationModel> _medications = [];
  bool _isLoading = false;

  MedicationProvider(this._medicationService);

  List<MedicationModel> get medications => _medications;
  bool get isLoading => _isLoading;

  Future<void> loadMedications() async {
    _isLoading = true;
    notifyListeners();

    _medications = await _medicationService.getMedications();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addMedication(MedicationModel medication) async {
    await _medicationService.addMedication(medication);
    await loadMedications();
  }

  Future<void> updateMedication(MedicationModel medication) async {
    await _medicationService.updateMedication(medication);
    await loadMedications();
  }

  Future<void> deleteMedication(String id) async {
    await _medicationService.deleteMedication(id);
    await loadMedications();
  }
}
