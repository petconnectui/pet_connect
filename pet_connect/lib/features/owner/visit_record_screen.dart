import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';

/// Visits of the last 90 days. The database applies the same rules when someone books.
class VisitRecord {
  VisitRecord(List<Booking> bookings, DateTime now) {
    final from = Fmt.day(now).subtract(const Duration(days: 90));
    final recent = bookings.where((b) => b.date.isAfter(from));
    came = recent.where((b) => b.status == BookingStatus.completed || b.status == BookingStatus.checkedIn).length;
    final missedDates = [
      for (final b in recent)
        if (b.status == BookingStatus.missed) b.date
    ]..sort();
    missed = missedDates.length;
    if (missed >= 3) {
      final resume = DateTime(missedDates.last.year, missedDates.last.month, missedDates.last.day + 7);
      if (now.isBefore(resume)) pausedUntil = resume;
    }
  }

  late final int came;
  late final int missed;
  DateTime? pausedUntil;
}

class VisitRecordScreen extends ConsumerWidget {
  const VisitRecordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Visit record')),
      body: AsyncView(
        value: ref.watch(myBookingsProvider),
        onRetry: () => ref.invalidate(myBookingsProvider),
        builder: (bookings) {
          final r = VisitRecord(bookings, DateTime.now());
          final total = r.came + r.missed;
          return ListView(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, Space.xl),
            children: [
              Container(
                padding: const EdgeInsets.all(Space.screen),
                decoration: BoxDecoration(color: AppColors.lavender, borderRadius: BorderRadius.circular(Radii.lg)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Visits you came to, last 90 days'),
                    const SizedBox(height: Space.xs),
                    Text(total == 0 ? 'No visits yet' : '${r.came} of $total', style: text.headlineLarge),
                    if (total > 0) ...[
                      const SizedBox(height: Space.xs),
                      Text(r.missed == 0 ? 'You have not missed any visit.' : '${r.missed} missed'),
                    ],
                  ],
                ),
              ),
              if (r.pausedUntil != null) ...[
                const SizedBox(height: Space.md),
                AppCard(
                  color: AppColors.dangerLight,
                  borderColor: AppColors.dangerLight,
                  child: Text(
                      'Booking is paused until ${Fmt.shortDate(r.pausedUntil!)}. You can still browse and chat.',
                      style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                ),
              ],
              const SectionHeader(title: 'What happens after a missed visit'),
              const _Step('1st', 'A reminder', 'Nothing else changes.', AppColors.warningLight, AppColors.warning),
              const _Step('2nd', 'Confirm every visit', 'New bookings ask you to say that you are coming.',
                  AppColors.primaryLight, AppColors.primaryText),
              const _Step('3rd', 'Booking paused for 7 days', 'You can still search, chat and see your bookings.',
                  AppColors.dangerLight, AppColors.danger),
              const SizedBox(height: Space.sm),
              const AppCard(
                color: AppColors.successLight,
                borderColor: AppColors.successLight,
                child: Text(
                    'Cancelling or moving a booking is never counted as missed. '
                    'If a visit was marked by mistake, message the provider: they can correct it the same day.',
                    style: TextStyle(height: 1.4)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.title, this.body, this.background, this.color);

  final String number;
  final String title;
  final String body;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.sm),
        child: AppCard(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(Radii.md)),
                child: Text(number, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(body, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
