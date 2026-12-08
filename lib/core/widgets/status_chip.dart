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
        BookingStatus.declined || BookingStatus.cancelled => StatusChip.danger(status.label),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
