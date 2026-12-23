import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'provider_gate.dart';
import 'visit_status.dart';

/// Booking requests (Pending / Accepted / Completed / Closed).
class BookingRequestsScreen extends ConsumerStatefulWidget {
  const BookingRequestsScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<BookingRequestsScreen> createState() => _BookingRequestsScreenState();
}

class _BookingRequestsScreenState extends ConsumerState<BookingRequestsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bookings'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Scan QR',
            icon: const Icon(PhosphorIconsRegular.qrCode),
            onPressed: () => context.push(Routes.qrScan),
          ),
        ],
      ),
      body: ProviderGate(
        builder: (p) => AsyncView(
          value: ref.watch(providerBookingsProvider(p.id)),
          onRetry: () => ref.invalidate(providerBookingsProvider(p.id)),
          builder: (all) {
            final pending = all.where((b) => b.status == BookingStatus.pending).toList();
            final accepted = all
                .where((b) => b.status == BookingStatus.accepted || b.status == BookingStatus.checkedIn)
                .toList()
              ..sort((a, b) => a.date.compareTo(b.date));
            final done = all.where((b) => b.status == BookingStatus.completed).toList();
            // Declined by the provider, cancelled by the owner, or missed.
            final closed = all
                .where((b) => !b.isUpcoming && b.status != BookingStatus.completed && b.status != BookingStatus.expired)
                .toList();
            final expired = all.where((b) => b.status == BookingStatus.expired).toList();
            final list = [pending, accepted, done, closed, expired][_tab];

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: PillTabs(
                    labels: [
                      'Pending ${pending.length}',
                      'Accepted ${accepted.length}',
                      'Completed',
                      'Closed',
                      'Expired'
                    ],
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? EmptyState(
                          icon: PhosphorIconsRegular.tray,
                          illustration: PetFriends.asset,
                          title: const [
                            'No requests waiting',
                            'No accepted bookings',
                            'No completed bookings',
                            'No closed bookings',
                            'No expired requests',
                          ][_tab],
                          message: const [
                            'New booking requests show up here for you to accept or decline.',
                            'Bookings you accept show up here until the visit is done.',
                            'Visits you mark as completed show up here.',
                            'Declined, cancelled and missed bookings show up here.',
                            'Requests you did not answer before their start time show up here.',
                          ][_tab],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (_, i) => _RequestCard(booking: list[i]),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RequestCard extends ConsumerWidget {
  const _RequestCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final large = hasLargeText(context);
    final db = ref.read(databaseServiceProvider);
    Future<void> set(BookingStatus s, String msg) =>
        runWithSnack(ref, context, () => db.updateBookingStatus(b, s), success: msg);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DateBlock(date: b.date, color: b.isUpcoming ? AppColors.primaryLight : AppColors.surfaceMuted),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.serviceName, style: Theme.of(context).textTheme.titleMedium),
                    Text('${Fmt.shortDate(b.date)} · ${b.time}',
                        style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
                    if (large) ...[const SizedBox(height: Space.sm), StatusChip.booking(b.status)],
                  ],
                ),
              ),
              if (!large) ...[const SizedBox(width: Space.sm), StatusChip.booking(b.status)],
            ],
          ),
          const Divider(height: Space.xl),
          Row(
            children: [
              if (!large) ...[InitialAvatar(name: b.ownerName, size: 36), const SizedBox(width: Space.md)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.ownerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (b.petName.isNotEmpty)
                      Text(b.petName, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Text(Fmt.tk(b.price), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              if (b.ownerId.isNotEmpty)
                IconButton(
                  tooltip: 'Message ${b.ownerName}',
                  onPressed: () => runWithSnack(ref, context, () async {
                    final chat = await db.openChat(
                      ownerId: b.ownerId,
                      ownerName: b.ownerName,
                      providerId: b.providerId,
                      providerName: b.providerName,
                    );
                    if (context.mounted) context.push(Routes.chat(chat.id));
                  }),
                  icon: const Icon(PhosphorIconsRegular.chatCircle, color: AppColors.primaryText),
                ),
            ],
          ),
          if (b.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Space.md),
              decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(Radii.sm)),
              child: Text(b.note, style: const TextStyle(fontSize: 14)),
            ),
          ],
          if (b.status == BookingStatus.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () async {
                      final ok = await confirmAction(
                        context,
                        title: 'Decline this booking?',
                        message: '${b.ownerName} will be told, and the time opens up for others.',
                        action: 'Decline',
                      );
                      if (ok && context.mounted) await set(BookingStatus.declined, 'Booking declined');
                    },
                    child: const FitLabel('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => set(BookingStatus.accepted, 'Booking accepted'),
                    child: const FitLabel('Accept'),
                  ),
                ),
              ],
            ),
          ],
          if (b.isToday && (b.status == BookingStatus.accepted || b.status == BookingStatus.missed)) ...[
            const SizedBox(height: 12),
            VisitActions(booking: b),
          ],
          if (b.status == BookingStatus.accepted && b.isToday) ...[
            const SizedBox(height: Space.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => context.push(Routes.qrScan),
                icon: const Icon(PhosphorIconsRegular.qrCode, size: 18),
                label: const Text('Check in with QR'),
              ),
            ),
          ],
          if (b.status == BookingStatus.checkedIn) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => set(BookingStatus.completed, 'Marked as completed'),
                child: const Text('Mark completed'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
