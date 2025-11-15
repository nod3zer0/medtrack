import 'package:flutter/widgets.dart';

import '../models/dose_model.dart';
import '../services/dose_service.dart';

class DoseProvider with ChangeNotifier {
  final DoseService _doseService;
  List<DoseModel> _todayDoses = [];
  bool _isLoading = false;

  DoseProvider(this._doseService);

  List<DoseModel> get todayDoses => _todayDoses;
  bool get isLoading => _isLoading;

  Future<void> loadTodayDoses() async {
    _isLoading = true;
    notifyListeners();

    _todayDoses = await _doseService.getTodayDoses();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> markAsTaken(String doseId) async {
    await _doseService.markDoseAsTaken(doseId);
    await loadTodayDoses();
  }
}
