import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

/// Booking sent. New bookings are pending until the provider
/// accepts, so the wording follows the live status.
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

    final status = booking?.status ?? BookingStatus.pending;
    final accepted = status == BookingStatus.accepted;
    final closed =
        status == BookingStatus.declined || status == BookingStatus.cancelled || status == BookingStatus.expired;
    final text = Theme.of(context).textTheme;
    final provider = draft.provider?.businessName ?? 'The provider';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish(context, ref, Routes.ownerHome);
      },
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(Space.screen),
                  child: Column(
                    children: [
                      const Spacer(),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 72,
                        children: [
                          Pop(delay: 4, child: DoodleMark(Doodle.star, color: AppColors.rating, turn: -0.2)),
                          Pop(delay: 5, child: DoodleMark(Doodle.sparkle)),
                          Pop(delay: 6, child: DoodleMark(Doodle.heart, color: AppColors.accent, turn: 0.2)),
                        ],
                      ),
                      Pop(
                          from: 0.4,
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: const BoxDecoration(color: AppColors.lavender, shape: BoxShape.circle),
                            child: Icon(
                              accepted ? PhosphorIconsRegular.check : PhosphorIconsRegular.paperPlaneTilt,
                              color: AppColors.text,
                              size: 48,
                            ),
                          )),
                      const SizedBox(height: Space.xl),
                      Text(
                          closed
                              ? 'Booking ${status.label.toLowerCase()}'
                              : accepted
                                  ? 'Booking confirmed'
                                  : 'Request sent',
                          textAlign: TextAlign.center,
                          style: text.headlineMedium),
                      const SizedBox(height: Space.sm),
                      Text(
                        accepted
                            ? '$provider is expecting ${draft.pet?.name ?? 'your pet'}.'
                            : closed
                                ? 'You can book another time or provider.'
                                : '$provider will confirm your visit soon. You can follow it in Bookings.',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: Space.xl),
                      AppCard(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text('Your booking', style: text.titleMedium)),
                                StatusChip.booking(status),
                              ],
                            ),
                            const SizedBox(height: Space.sm),
                            InfoRow(label: 'Service', value: draft.service?.name ?? '-'),
                            if (draft.pet != null) InfoRow(label: 'Pet', value: draft.pet!.label),
                            InfoRow(
                              label: 'Date and time',
                              value: draft.date == null ? '-' : '${Fmt.shortDate(draft.date!)} · ${draft.time}',
                            ),
                            InfoRow(label: 'Booking ID', value: booking?.code ?? '...'),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.xl),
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
            ],
          ),
        ),
      ),
    );
  }
}

final _bookingProvider = StreamProvider.autoDispose.family<Booking?, String>(
  (ref, id) => ref.watch(databaseServiceProvider).watchBooking(id),
);
