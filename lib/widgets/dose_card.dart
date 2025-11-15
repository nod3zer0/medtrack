import 'package:flutter/material.dart';

import '../common/theme.dart';
import '../models/dose_status.dart';

class DoseCard extends StatelessWidget {
  final String name;
  final String dosage;
  final String time;
  final DoseStatus status;
  final String? takenAt;
  final VoidCallback? onMarkAsTaken;
  final VoidCallback? onMarkAsNotTaken;
  final VoidCallback? onTap;

  const DoseCard({
    super.key,
    required this.name,
    required this.dosage,
    required this.time,
    required this.status,
    this.takenAt,
    this.onMarkAsTaken,
    this.onMarkAsNotTaken,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Dávka: $dosage', style: const TextStyle(color: AppColors.textSecondary)),
          Text('Čas: $time', style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: AppSpacing.md),
          _buildStatusWidget(),
        ],
      ),
      ),
    );
  }

  Widget _buildStatusWidget() {
    if (status == DoseStatus.taken) {
      return Column(
        children: [
          _StatusBadge(
            text: '✓ Taken at $takenAt',
            backgroundColor: AppColors.statusTaken,
            textColor: AppColors.statusTakenText,
          ),
          if (onMarkAsNotTaken != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onMarkAsNotTaken,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  side: const BorderSide(color: AppColors.primary, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                child: const Text(
                  'Undo',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    }

    return Column(
      children: [
        const _StatusBadge(
          text: '⏳ Pending',
          backgroundColor: AppColors.statusPending,
          textColor: AppColors.statusPendingText,
        ),
        if (onMarkAsTaken != null) ...[
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onMarkAsTaken,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Text(
                'Mark as Taken',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;

  const _StatusBadge({
    required this.text,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
