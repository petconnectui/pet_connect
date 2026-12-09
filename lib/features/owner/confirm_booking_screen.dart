import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

/// Screen 13: Confirm booking (review step).
class ConfirmBookingScreen extends ConsumerStatefulWidget {
  const ConfirmBookingScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ConfirmBookingScreen> createState() => _ConfirmBookingScreenState();
}

class _ConfirmBookingScreenState extends ConsumerState<ConfirmBookingScreen> {
  bool _saving = false;

  Future<void> _confirm() async {
    final d = ref.read(bookingDraftProvider);
    final user = ref.read(appUserProvider).valueOrNull;
    if (!d.readyForReview || user == null) return;
    setState(() => _saving = true);
    await runWithSnack(ref, context, () async {
      final booking = await ref.read(databaseServiceProvider).createBooking(Booking(
            ownerName: user.name,
            providerId: d.provider!.id,
            providerName: d.provider!.businessName,
            petId: d.pet!.id,
            petName: d.pet!.label,
            serviceId: d.service!.id,
            serviceName: d.service!.name,
            price: d.service!.price,
            date: d.date!,
            time: d.time!,
            note: d.note,
          ));
      ref.read(bookingDraftProvider.notifier).state = d.copyWith(createdBookingId: booking.id);
      if (mounted) context.go(Routes.bookingSuccess);
    });
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(bookingDraftProvider);
    if (!d.readyForReview) {
      return Scaffold(
        appBar: AppBar(title: const Text('Confirm booking')),
        body: const EmptyState(icon: Icons.error_outline, title: 'Booking details are missing'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm booking')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const StepProgress(step: 2, of: 2, label: 'Review'),
          const SizedBox(height: 20),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Booking summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                    StatusChip.warning('Pending'),
                  ],
                ),
                const SizedBox(height: 8),
                InfoRow(label: 'Provider', value: d.provider!.businessName),
                InfoRow(label: 'Service', value: d.service!.name),
                InfoRow(label: 'Date', value: Fmt.date(d.date!)),
                InfoRow(label: 'Time', value: d.time!),
                InfoRow(label: 'Pet', value: d.pet!.label),
                if (d.note.isNotEmpty) InfoRow(label: 'Note', value: d.note),
                const InfoRow(label: 'Payment', value: 'Pay at salon'),
                const Divider(height: 20),
                InfoRow(label: 'Total', value: Fmt.tk(d.service!.price), bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: const Row(
              children: [
                Icon(Icons.verified_user_outlined, color: AppColors.primary, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Free cancellation up to 4 hours before',
                      style: TextStyle(color: AppColors.primary, fontSize: 13)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryLight,
                  child: Text('Tk', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pay at salon', style: TextStyle(fontWeight: FontWeight.w600)),
                      Text('No payment needed now', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: PrimaryButton(label: 'Confirm booking', loading: _saving, onPressed: _confirm),
        ),
      ),
    );
  }
}
