import 'package:flutter/material.dart';
import 'package:med_track/demo/in_memory_nfc.dart';
import 'package:med_track/demo/in_memory_services.dart';
import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/components/common/app_card.dart';
import 'package:med_track/demo/demo_data.dart' show demoTagId;

import 'package:med_track/demo/in_memory_state.dart';
import 'package:med_track/pages/home/schedule_section.dart';
import 'package:med_track/pages/home/stats_section.dart';
import 'package:med_track/utils/constants.dart';
import 'package:med_track/pages/home/home_helpers.dart';
import 'package:med_track/components/common/gradient_header.dart';

/// Home page for demo mode.
///
/// Renders the exact same widgets as the production [HomePage] (stats,
/// today's schedule with taken/pending toggling) but sources its data from
/// the in-memory demo stores and simulates NFC taps with a button instead
/// of requiring NFC hardware.
class DemoHomePage extends StatefulWidget {
  const DemoHomePage({super.key});

  @override
  State<DemoHomePage> createState() => _DemoHomePageState();
}

class _DemoHomePageState extends State<DemoHomePage> {
  late final InMemoryAuthService _auth;
  late final InMemoryMedicationService _medications;
  late final InMemoryDoseEventService _doseEvents;
  late final InMemoryNfcService _nfcService;
  String? _userId;
  String _lastNfcMessage = '';

  @override
  void initState() {
    super.initState();
    final session = DemoSession.instance..initialize();
    _auth = InMemoryAuthService(session);
    _doseEvents = InMemoryDoseEventService(session);
    _medications = InMemoryMedicationService(session)
      ..attachDoseEvents(_doseEvents);
    _nfcTags = InMemoryNfcTagService(session);
    _nfcService = InMemoryNfcService(
      doseEvents: _doseEvents,
      medications: _medications,
      tags: _nfcTags,
      auth: _auth,
    );
    _userId = _auth.userId;
  }

  late final InMemoryNfcTagService _nfcTags;

  Future<void> _onTapTag() async {
    final result = await _nfcService.tapTag(demoTagId);
    if (!mounted) return;
    setState(() {
      _lastNfcMessage = result.success
          ? '✓ ${result.tagName} scanned — marked ${result.count} dose(s)'
          : result.error ?? 'Unknown NFC error';
    });
  }

  Future<void> _toggleMedication(
    String medicationId,
    DateTime scheduledAt,
    bool currentlyTaken,
  ) async {
    if (_userId == null) return;
    await _doseEvents.recordDose(
      userId: _userId!,
      medicationId: medicationId,
      scheduledAt: scheduledAt,
      taken: !currentlyTaken,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return StreamBuilder(
      stream: _medications.observeUserMedications(_userId!),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final medications = snapshot.data as List<Medication>;
        return StreamBuilder(
          stream: _doseEvents.observeTodayEvents(_userId!),
          builder: (context, eventsSnapshot) {
            if (!eventsSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final doseEvents = eventsSnapshot.data as List<DoseEvent>;
            return _buildBody(medications, doseEvents);
          },
        );
      },
    );
  }

  Widget _buildBody(List<Medication> medications, List<DoseEvent> doseEvents) {
    final todaySchedule = HomePageHelpers.getTodaySchedule(medications);
    final takenMedicationKeys = HomePageHelpers.getTakenMedicationKeys(
      doseEvents,
    );
    final takenCount = takenMedicationKeys.length;
    final totalToday = HomePageHelpers.todayMedicationsCount(medications);
    final activeMedications = HomePageHelpers.activeMedicationsCount(
      medications,
    );

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          GradientSliverHeader(
            title: 'Home',
            subtitle: 'Welcome back, Demo User',
            trailing: IconButton(
              icon: const Icon(Icons.add_circle_outline, color: Colors.white),
              onPressed: () => Navigator.pushNamed(context, '/add-medication'),
              tooltip: 'Add medication',
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: AppPadding.page,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_lastNfcMessage.isNotEmpty) ...[
                    DemoNfcBanner(message: _lastNfcMessage),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  DemoNfcTapCard(onTap: _onTapTag),
                  const SizedBox(height: AppSpacing.lg),
                  StatsSection(
                    takenCount: takenCount,
                    totalToday: totalToday,
                    activeMedicationsCount: activeMedications,
                    totalMedications: medications.length,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ScheduleSection(
                    todaySchedule: todaySchedule,
                    takenMedicationKeys: takenMedicationKeys,
                    medications: medications,
                    takenCount: takenCount,
                    totalToday: totalToday,
                    onToggleMedication: _toggleMedication,
                    onAddMedication: () =>
                        Navigator.pushNamed(context, '/add-medication'),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small banner showing the outcome of the last (simulated) NFC tap.
class DemoNfcBanner extends StatelessWidget {
  final String message;

  const DemoNfcBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isError = !message.startsWith('✓');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError
            ? AppColors.warningBackground
            : AppColors.successBackground,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.nfc : Icons.check_circle,
            color: isError ? AppColors.warning : AppColors.success,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: isError ? AppColors.warning : AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card that simulates tapping the physical NFC tag on the medication box.
class DemoNfcTapCard extends StatelessWidget {
  final VoidCallback onTap;

  const DemoNfcTapCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primary.withAlpha(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(38),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: const Icon(Icons.nfc, color: AppColors.primary, size: 28),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tap the demo NFC tag',
                    style: AppTextStyles.bodyMediumSemiBold.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Simulates touching the tag on "Morning box". '
                    'Marks the latest due dose.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
