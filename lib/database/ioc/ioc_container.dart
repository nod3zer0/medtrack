import 'package:get_it/get_it.dart';

import '../../services/dummy_data_service.dart';
import '../service/user_database_service.dart';

class IocContainer {
  static final getIt = GetIt.instance;

  static void initialize() {
    getIt.registerSingleton(UserDatabaseService());
    getIt.registerSingleton(DummyDataService());
  }
}
