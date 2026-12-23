import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/colors.dart';
import '../../core/widgets/clock_builder.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';

/// What a provider needs to know about today's visit: coming, late, or no answer. Null when there is nothing to say.
StatusChip? visitChip(Booking b, DateTime now) {
  if (b.status != BookingStatus.accepted) return null;
  final late = now.difference(b.startsAt).inMinutes;
  if (late > 0) return StatusChip.danger('$late min late');
  return switch (b.lateMinutes) {
    null => b.needsConfirmation ? StatusChip.warning('Not confirmed yet') : null,
    0 => StatusChip.success('Coming'),
    final m => StatusChip.warning('Will be $m min late'),
  };
}

/// Buttons for a visit of today: arrived, or did not come once the 15 minutes are over.
class VisitActions extends ConsumerWidget {
  const VisitActions({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    Future<void> set(BookingStatus status, String message) =>
        runWithSnack(ref, context, () => ref.read(databaseServiceProvider).updateBookingStatus(b, status),
            success: message);
    final style = OutlinedButton.styleFrom(minimumSize: const Size(0, 44));

    if (b.status == BookingStatus.missed) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          style: style,
          onPressed: () => set(BookingStatus.checkedIn, 'Corrected. The visit is checked in.'),
          child: const FitLabel('Marked by mistake: they arrived'),
        ),
      );
    }

    return ClockBuilder(builder: (context, now) {
      final chip = visitChip(b, now);
      final wait = b.lateLimit.difference(now);
      final started = now.isAfter(b.startsAt);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (chip != null) ...[Align(alignment: Alignment.centerLeft, child: chip), const SizedBox(height: Space.md)],
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: style,
                  onPressed: wait.isNegative
                      ? () async {
                          final sure = await confirmAction(
                            context,
                            title: 'Did ${b.ownerName} not come?',
                            message: 'The visit is marked as missed and they are told. You can correct it today.',
                            action: 'Mark as missed',
                          );
                          if (sure && context.mounted) await set(BookingStatus.missed, 'Marked as missed');
                        }
                      : null,
                  child: const FitLabel('Did not come'),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () => set(BookingStatus.checkedIn, 'Checked in'),
                  child: const FitLabel('They arrived'),
                ),
              ),
            ],
          ),
          if (started && !wait.isNegative) ...[
            const SizedBox(height: Space.sm),
            Text('You can mark it as missed in ${wait.inMinutes + 1} min.',
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ],
        ],
      );
    });
  }
}
