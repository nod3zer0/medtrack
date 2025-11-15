import 'package:flutter/material.dart';

import '../../common/theme.dart';
import '../../database/ioc/ioc_container.dart';
import '../../services/dummy_data_service.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/medication_card.dart';
import 'add_medication_screen.dart';

class MedicationsListScreen extends StatelessWidget {
  final bool showBackButton;

  const MedicationsListScreen({super.key, this.showBackButton = true});

  @override
  Widget build(BuildContext context) {
    final dataService = IocContainer.getIt<DummyDataService>();
    final medications = dataService.medications;
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'My Medications',
            subtitle: 'Manage your medications',
            onBackPressed: showBackButton ? () => Navigator.of(context).pop() : null,
          ),
          Expanded(
            child: Container(
              color: AppColors.background,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AddMedicationScreen()),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      child: const Text(
                        '+ Add New Medication',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const Text(
                    'Active Medications',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...medications.map((med) {
                    final timesText = med.times.join(', ');
                    return MedicationCard(
                      name: med.name,
                      dosage: '${med.dosage} ${med.times.length > 1 ? '${med.times.length}x daily' : 'daily'} at $timesText',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AddMedicationScreen(medication: med),
                          ),
                        );
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
