import '../models/dose_model.dart';
import '../models/medication_model.dart';
import '../models/user_model.dart';

abstract class DataService {
  UserModel get currentUser;
  List<MedicationModel> get medications;
  
  List<DoseModel> getTodayDoses();
  List<DoseModel> getDoseHistory(int days);
  Map<String, dynamic> getStatistics();
  
  void markDoseAsTaken(String doseId);
  void markDoseAsNotTaken(String doseId);
  void updateUserSettings({bool? notificationsEnabled});
  Future<void> addMedication(MedicationModel medication);
  Future<void> updateMedication(MedicationModel medication);
  Future<void> deleteMedication(String medicationId);
}
