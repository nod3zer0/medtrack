import 'package:get_it/get_it.dart';
import 'package:med_track/database/service/auth_service.dart';

import '../service/user_database_service.dart';
import '../service/medication_database_service.dart';

class IocContainer {
  // Use static class instead of global variable to avoid polluting namespace
  static final GetIt _getIt = GetIt.instance;

  static T get<T extends Object>() => _getIt.get<T>();

  static void initialize() {
    _getIt.registerSingleton(UserDatabaseService());
    _getIt.registerSingleton(AuthService());
    _getIt.registerSingleton(MedicationDatabaseService());
  }
}
