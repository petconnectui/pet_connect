import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'book_service_screen.dart' show slotTaken, slotTakenMessage;
import 'owner_state.dart';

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
      if (await slotTaken(ref, d.provider!.id, d.date!, d.time!)) {
        // Back to the time step, with that time now greyed out.
        ref.read(bookingDraftProvider.notifier).state = d.copyWith(time: () => null);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(slotTakenMessage(d.time!))));
        context.pop();
        return;
      }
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
        appBar: AppBar(title: const Text('Review booking')),
        body: const EmptyState(icon: PhosphorIconsRegular.warningCircle, title: 'Booking details are missing'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Review booking')),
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
                    DateBlock(date: d.date!),
                    const SizedBox(width: Space.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.service!.name, style: Theme.of(context).textTheme.titleMedium),
                          Text(d.provider!.businessName, style: const TextStyle(color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.md),
                InfoRow(label: 'Date', value: Fmt.date(d.date!)),
                InfoRow(label: 'Time', value: d.time!),
                InfoRow(label: 'Duration', value: Fmt.duration(d.service!.durationMin)),
                InfoRow(label: 'Pet', value: d.pet!.label),
                if (d.note.isNotEmpty) InfoRow(label: 'Note', value: d.note),
                const Divider(height: 20),
                InfoRow(label: 'Total', value: Fmt.tk(d.service!.price), bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _NoteRow(
                  icon: PhosphorIconsRegular.hourglassHigh,
                  title: 'The provider confirms your request',
                  body: 'Your booking stays pending until they accept it.',
                ),
                Divider(height: 1),
                _NoteRow(
                  icon: PhosphorIconsRegular.clock,
                  title: 'Please be on time',
                  body: 'You keep your place for 15 minutes. After that it can be marked as a missed visit.',
                ),
                Divider(height: 1),
                _NoteRow(
                  icon: PhosphorIconsRegular.wallet,
                  title: 'Pay at salon',
                  body: 'No payment needed now.',
                ),
                Divider(height: 1),
                _NoteRow(
                  icon: PhosphorIconsRegular.shieldCheck,
                  title: 'Plans can change',
                  body: 'Reschedule or cancel from My bookings before check-in.',
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: PrimaryButton(label: 'Send booking request', loading: _saving, onPressed: _confirm),
        ),
      ),
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryText, size: 22),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(body, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      );
}
