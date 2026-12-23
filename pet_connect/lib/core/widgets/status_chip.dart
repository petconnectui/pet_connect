import 'package:flutter/material.dart';

import '../../app/colors.dart';
import '../../models/booking.dart';

/// Small coloured pill: Pending, Confirmed, Verified, Blocked, Open today...
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color, required this.background});

  final String label;
  final Color color;
  final Color background;

  factory StatusChip.success(String label) =>
      StatusChip(label: label, color: AppColors.success, background: AppColors.successLight);
  factory StatusChip.warning(String label) =>
      StatusChip(label: label, color: AppColors.warning, background: AppColors.warningLight);
  factory StatusChip.danger(String label) =>
      StatusChip(label: label, color: AppColors.danger, background: AppColors.dangerLight);

  factory StatusChip.booking(BookingStatus status) => switch (status) {
        BookingStatus.pending => StatusChip.warning(status.label),
        BookingStatus.accepted ||
        BookingStatus.checkedIn ||
        BookingStatus.completed =>
          StatusChip.success(status.label),
        BookingStatus.declined || BookingStatus.cancelled || BookingStatus.missed => StatusChip.danger(status.label),
        BookingStatus.expired =>
          StatusChip(label: status.label, color: AppColors.textMuted, background: AppColors.surfaceMuted),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(Radii.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color, height: 1.2)),
        ],
      ),
    );
  }
}
