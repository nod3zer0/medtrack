import 'package:flutter/material.dart';
import 'package:med_track/database/ioc/ioc_container.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/utils/constants.dart';
import 'package:med_track/database/service/service_contracts.dart';
import 'package:med_track/database/service/notification_service.dart';
import 'package:med_track/demo/demo_data.dart' show demoUser;
import 'package:med_track/demo/demo_home_page.dart';
import 'package:med_track/demo/demo_profile_page.dart';
import 'package:med_track/demo/in_memory_nfc.dart';
import 'package:med_track/demo/in_memory_services.dart';
import 'package:med_track/demo/in_memory_state.dart' show DemoSession;
import 'package:med_track/pages/add_medication_page.dart';
import 'package:med_track/pages/history_page.dart';
import 'package:med_track/pages/medication_details_page.dart';
import 'package:med_track/pages/medication_page.dart';
import 'package:med_track/pages/nfc_management_page.dart';

import '../app_shell.dart';

/// Root widget for demo mode.
///
/// Wraps the real [AppShell] pages in [DemoScope], which registers the
/// in-memory demo services in GetIt under the production service types,
/// and swaps the home/profile entry points for the demo variants.
class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      routes: {
        '/add-medication': (context) =>
            const DemoScope(child: AddMedicationPage()),
      },
      home: Builder(
        builder: (context) {
          registerDemoServices();
          return const DemoHome();
        },
      ),
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.grey[100],
        textTheme: TextTheme(
          bodyMedium: AppTextStyles.bodyMedium,
          bodySmall: AppTextStyles.bodySmall,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            textStyle: AppTextStyles.bodyMediumSemiBold,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            textStyle: AppTextStyles.bodyMediumSemiBold,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            textStyle: AppTextStyles.bodyMediumSemiBold,
          ),
        ),
      ),
    );
  }
}

/// Registers the in-memory demo services in GetIt under the production
/// service types so the existing pages keep resolving their dependencies
/// through `get<T>()` unchanged.
void registerDemoServices() {
  if (get.isRegistered<AppAuth>()) return;

  final session = DemoSession.instance..initialize();

  final doseEvents = InMemoryDoseEventService(session);
  final medications = InMemoryMedicationService(session)
    ..attachDoseEvents(doseEvents);
  final nfcTags = InMemoryNfcTagService(session);
  final users = InMemoryUserService(session);
  final auth = InMemoryAuthService(session);

  get.registerSingleton<AppAuth>(auth);
  get.registerSingleton<AppUserService>(users);
  get.registerSingleton<AppMedicationService>(medications);
  get.registerSingleton<AppDoseEventService>(doseEvents);
  get.registerSingleton<AppNfcTagService>(nfcTags);
  get.registerSingleton<AppNfcReader>(
    InMemoryNfcService(
      doseEvents: doseEvents,
      medications: medications,
      tags: nfcTags,
      auth: auth,
    ),
  );
}

/// Provides in-memory services to the wrapped subtree by registering them
/// in GetIt once; a no-op wrapper after that.
class DemoScope extends StatelessWidget {
  final Widget child;

  const DemoScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    registerDemoServices();
    return child;
  }
}

/// Demo navigation shell: same bottom bar and pages as [AppShell], but
/// with the demo home and demo profile entry points.
class DemoHome extends StatefulWidget {
  const DemoHome({super.key});

  @override
  State<DemoHome> createState() => _DemoHomeState();
}

class _DemoHomeState extends State<DemoHome> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const DemoHomePage(key: ValueKey('demo_home')),
          const HistoryPage(),
          MedicationPage(key: const ValueKey('demo_medication_page')),
          const DemoProfileEntryPoint(key: ValueKey('demo_profile')),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_rounded),
            label: 'MedList',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

/// Profile page wired to the in-memory demo state. The password change and
/// account deletion actions are omitted because there is no real account.
class DemoProfileEntryPoint extends StatelessWidget {
  const DemoProfileEntryPoint({super.key});

  @override
  Widget build(BuildContext context) {
    registerDemoServices();
    final users = get<AppUserService>() as InMemoryUserService;
    final medications =
        get<AppMedicationService>() as InMemoryMedicationService;
    final doseEvents = get<AppDoseEventService>() as InMemoryDoseEventService;
    final user = demoUser;

    return DemoProfilePage(
      user: user,
      medicationsStream: medications.observeUserMedications(user.id!),
      eventsStream: doseEvents.observeUserDoseEvents(user.id!),
      onToggleNotifications: (value) async {
        await users.setNotificationsEnabled(value);
        if (value) {
          await NotificationService.requestPermission();
          await NotificationService.scheduleForUser(
            user.id!,
            users.reminderMinutes,
          );
        } else {
          await NotificationService.cancelAll();
        }
      },
      onReminderChanged: (minutes) async {
        await users.setReminderMinutes(minutes);
        if (users.notificationsEnabled) {
          await NotificationService.scheduleForUser(user.id!, minutes);
        }
      },
      onManageNfcTags: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const DemoScope(child: NfcManagementPage()),
          ),
        );
      },
      onLogout: () {
        showDemoSnackBar(context, 'Sign-out is disabled in demo mode');
      },
    );
  }
}

/// Detail page wired to the in-memory demo stores.
class DemoMedicationDetailPage extends StatelessWidget {
  final Medication medication;

  const DemoMedicationDetailPage({super.key, required this.medication});

  @override
  Widget build(BuildContext context) {
    return DemoScope(child: MedicationDetailPage(medication: medication));
  }
}

void showDemoSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
