import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'book_service_screen.dart';

/// Screen 15: My bookings (Upcoming / Completed / Cancelled).
class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final bookings = ref.watch(myBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My bookings'), automaticallyImplyLeading: false),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: PillTabs(
              labels: const ['Upcoming', 'Completed', 'Cancelled'],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: AsyncView(
              value: bookings,
              builder: (all) {
                final list = all.where((b) => switch (_tab) {
                      0 => b.isUpcoming,
                      1 => b.status == BookingStatus.completed,
                      _ => b.status == BookingStatus.cancelled || b.status == BookingStatus.declined,
                    }).toList();
                if (_tab == 0) list.sort((a, b) => a.date.compareTo(b.date));
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    if (list.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: EmptyState(
                          icon: Icons.calendar_today_outlined,
                          title: _tab == 0 ? 'No upcoming bookings' : 'Nothing here yet',
                          action: _tab == 0
                              ? ElevatedButton(
                                  onPressed: () => context.go(Routes.ownerExplore),
                                  child: const Text('Find pet care'),
                                )
                              : null,
                        ),
                      ),
                    for (final b in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _BookingCard(booking: b),
                      ),
                    const SizedBox(height: 8),
                    _HelpCard(onChat: () => context.go(Routes.ownerExplore)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends ConsumerWidget {
  const _BookingCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final completed = b.status == BookingStatus.completed;
    return AppCard(
      onTap: () => showBookingDetails(context, b),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PhotoTile(size: 56, seed: b.providerName.length),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.providerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(b.serviceName, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 6),
                    StatusChip.booking(b.status),
                  ],
                ),
              ),
              if (completed)
                SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () => context.push(Routes.providerProfile(b.providerId)),
                    child: const Text('Rebook'),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text('${Fmt.shortDate(b.date)} · ${b.time}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ),
              Text(Fmt.tk(b.price), style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          if (b.isUpcoming) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.lavender,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(0, 42),
                      ),
                      onPressed: b.status == BookingStatus.checkedIn
                          ? null
                          : () => showReschedule(context, b),
                      child: const Text('Reschedule'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
                      onPressed: () => showBookingDetails(context, b),
                      child: const Text('View details'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.onChat});

  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.accentLight, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Need help with a booking?', style: TextStyle(fontWeight: FontWeight.w700)),
                Text('Message the provider from their profile',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accent,
              side: const BorderSide(color: AppColors.accent),
              minimumSize: const Size(0, 38),
            ),
            onPressed: onChat,
            child: const Text('Live chat'),
          ),
        ],
      ),
    );
  }
}

/// Booking details: QR for check-in, cancel, message provider, review.
Future<void> showBookingDetails(BuildContext context, Booking b) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _DetailsSheet(booking: b),
    );

class _DetailsSheet extends ConsumerStatefulWidget {
  const _DetailsSheet({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_DetailsSheet> createState() => _DetailsSheetState();
}

class _DetailsSheetState extends ConsumerState<_DetailsSheet> {
  int _stars = 5;
  bool _reviewed = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final db = ref.read(databaseServiceProvider);
    final user = ref.watch(appUserProvider).valueOrNull;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(b.providerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                StatusChip.booking(b.status),
              ],
            ),
            const SizedBox(height: 12),
            if (b.isUpcoming) ...[
              QrImageView(data: b.id, size: 180, eyeStyle: const QrEyeStyle(color: AppColors.primary)),
              const Text('Show this QR at the salon to check in',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 12),
            ],
            InfoRow(label: 'Booking ID', value: b.code),
            InfoRow(label: 'Service', value: b.serviceName),
            InfoRow(label: 'Pet', value: b.petName),
            InfoRow(label: 'Date & time', value: '${Fmt.date(b.date)} · ${b.time}'),
            const InfoRow(label: 'Payment', value: 'Pay at salon'),
            InfoRow(label: 'Total', value: Fmt.tk(b.price), bold: true),
            const SizedBox(height: 16),
            if (user != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Message provider'),
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    final router = GoRouter.of(context);
                    await runWithSnack(ref, context, () async {
                      final chat = await db.openChat(
                        ownerId: user.id,
                        ownerName: user.name,
                        providerId: b.providerId,
                        providerName: b.providerName,
                      );
                      nav.pop();
                      router.push(Routes.chat(chat.id));
                    });
                  },
                ),
              ),
            if (b.status == BookingStatus.pending || b.status == BookingStatus.accepted) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Cancel booking?'),
                        content: Text('${b.serviceName} on ${Fmt.shortDate(b.date)} at ${b.time}'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel booking')),
                        ],
                      ),
                    );
                    if (ok != true || !context.mounted) return;
                    final done = await runWithSnack(
                      ref,
                      context,
                      () => db.updateBookingStatus(b, BookingStatus.cancelled),
                      success: 'Booking cancelled',
                    );
                    if (done) nav.pop();
                  },
                  child: const Text('Cancel booking'),
                ),
              ),
            ],
            if (b.status == BookingStatus.completed && !_reviewed) ...[
              const Divider(height: 32),
              const Text('Rate this visit', style: TextStyle(fontWeight: FontWeight.w700)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setState(() => _stars = i),
                      icon: Icon(i <= _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: const Color(0xFFF5A623), size: 32),
                    ),
                ],
              ),
              PrimaryButton(
                label: 'Submit review',
                onPressed: () async {
                  final ok = await runWithSnack(
                    ref,
                    context,
                    () => db.addReview(booking: b, stars: _stars),
                    success: 'Thanks for your review!',
                  );
                  if (ok && mounted) setState(() => _reviewed = true);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pick a new date and time; the booking goes back to pending.
Future<void> showReschedule(BuildContext context, Booking b) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _RescheduleSheet(booking: b),
    );

class _RescheduleSheet extends ConsumerStatefulWidget {
  const _RescheduleSheet({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends ConsumerState<_RescheduleSheet> {
  final _days = List.generate(14, (i) => Fmt.day(DateTime.now()).add(Duration(days: i)));
  late DateTime _day = _days.first;
  String? _time;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final provider = ref.watch(providerByIdProvider(b.providerId)).valueOrNull;
    final booked = ref.watch(bookedTimesProvider((b.providerId, _day))).valueOrNull ?? const <String>{};
    final times = provider == null ? const <String>[] : Fmt.slotTimes(provider.openTime, provider.closeTime);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reschedule', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final d in _days)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: PillChip(
                        label: Fmt.shortDate(d),
                        selected: d == _day,
                        onTap: () => setState(() {
                          _day = d;
                          _time = null;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in times)
                  if (!booked.contains(t))
                    PillChip(label: t, selected: _time == t, onTap: () => setState(() => _time = t)),
              ],
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Save new time',
              loading: _saving,
              onPressed: _time == null
                  ? null
                  : () async {
                      final nav = Navigator.of(context);
                      setState(() => _saving = true);
                      final ok = await runWithSnack(
                        ref,
                        context,
                        () => ref.read(databaseServiceProvider).rescheduleBooking(b, _day, _time!),
                        success: 'Rescheduled. Waiting for the provider to confirm.',
                      );
                      if (mounted) setState(() => _saving = false);
                      if (ok) nav.pop();
                    },
            ),
          ],
        ),
      ),
    );
  }
}
