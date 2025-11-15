import 'package:flutter/material.dart';

import '../../common/theme.dart';
import '../../database/ioc/ioc_container.dart';
import '../../models/dose_model.dart';
import '../../models/dose_status.dart';
import '../../services/dummy_data_service.dart';
import '../../widgets/dose_card.dart';
import '../../widgets/gradient_header.dart';
import '../medications/medications_list_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final _dataService = IocContainer.getIt<DummyDataService>();
  late List<DoseModel> _todayDoses;
  late Map<String, dynamic> _stats;

  @override
  void initState() {
    super.initState();
    _todayDoses = _dataService.getTodayDoses();
    _stats = _dataService.getStatistics();
  }

  void _onNavItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  Widget _getCurrentPage() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomePage();
      case 1:
        return const MedicationsListScreen(showBackButton: false);
      case 2:
        return _buildHistoryPage();
      case 3:
        return const ProfileScreen(showBackButton: false);
      default:
        return _buildHomePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _getCurrentPage(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.medical_services), label: 'Medications'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildHomePage() {
    return Column(
      children: [
        const GradientHeader(
          title: 'Today',
          subtitle: 'Wednesday, November 12, 2025',
        ),
        Expanded(
          child: Container(
            color: AppColors.background,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                _buildStatCard(),
                const SizedBox(height: AppSpacing.xl),
                const Text(
                  'Today\'s Doses',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                  const SizedBox(height: AppSpacing.lg),
                  ..._todayDoses.map((dose) => DoseCard(
                    name: dose.medicationName,
                    dosage: dose.dosage,
                    time: '${dose.scheduledTime.hour.toString().padLeft(2, '0')}:${dose.scheduledTime.minute.toString().padLeft(2, '0')}',
                    status: dose.status,
                    takenAt: dose.takenAt != null 
                        ? '${dose.takenAt!.hour.toString().padLeft(2, '0')}:${dose.takenAt!.minute.toString().padLeft(2, '0')}'
                        : null,
                    onMarkAsTaken: dose.status == DoseStatus.pending
                        ? () {
                            setState(() {
                              _dataService.markDoseAsTaken(dose.id);
                              _todayDoses = _dataService.getTodayDoses();
                              _stats = _dataService.getStatistics();
                            });
                          }
                        : null,
                    onMarkAsNotTaken: dose.status == DoseStatus.taken
                        ? () {
                            setState(() {
                              _dataService.markDoseAsNotTaken(dose.id);
                              _todayDoses = _dataService.getTodayDoses();
                              _stats = _dataService.getStatistics();
                            });
                          }
                        : null,
                  )),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryPage() {
    return Column(
      children: [
        const GradientHeader(
          title: 'History',
          subtitle: 'Medication usage overview',
        ),
        Expanded(
          child: Container(
            color: AppColors.background,
            child: const Center(
              child: Text(
                'History coming soon',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard() {
    final progress = (_stats['todayProgress'] * 100).toInt();
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Text(
            '$progress%',
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Completed today (${_stats['todayTaken']} of ${_stats['todayTotal']} doses)',
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
