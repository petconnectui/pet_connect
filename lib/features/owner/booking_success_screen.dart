import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

/// Screen 14: Booking confirmed.
class BookingSuccessScreen extends ConsumerWidget {
  const BookingSuccessScreen({super.key, this.id});

  final String? id;

  void _finish(BuildContext context, WidgetRef ref, String route) {
    final pet = ref.read(bookingDraftProvider).pet;
    ref.read(bookingDraftProvider.notifier).state = BookingDraft(pet: pet); // keep the pet for next time
    context.go(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(bookingDraftProvider);
    final bookingId = draft.createdBookingId;
    final booking = bookingId == null ? null : ref.watch(_bookingProvider(bookingId)).valueOrNull;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish(context, ref, Routes.ownerHome);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                  child: Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      child: const Icon(Icons.check, color: Colors.white, size: 48),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Booking confirmed', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  '${draft.pet?.name ?? 'Your pet'} is all set for a ${draft.service?.name.toLowerCase() ?? ''} session.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 24),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      InfoRow(label: 'Service', value: draft.service?.name ?? '-'),
                      InfoRow(
                        label: 'Date & time',
                        value: draft.date == null ? '-' : '${Fmt.shortDate(draft.date!)} · ${draft.time}',
                      ),
                      InfoRow(label: 'Booking ID', value: booking?.code ?? '...'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text('The provider will confirm your request soon.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const Spacer(),
                PrimaryButton(
                  label: 'View booking',
                  onPressed: () => _finish(context, ref, Routes.ownerBookings),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _finish(context, ref, Routes.ownerHome),
                    child: const Text('Back to home'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _bookingProvider = StreamProvider.autoDispose.family<Booking?, String>(
  (ref, id) => ref.watch(databaseServiceProvider).watchBooking(id),
);
