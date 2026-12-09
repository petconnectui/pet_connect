import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'provider_gate.dart';

/// Screen 18: Booking requests (Pending / Accepted / Completed).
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
        title: const Text('Booking requests'),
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
          builder: (all) {
            final pending = all.where((b) => b.status == BookingStatus.pending).toList();
            final accepted = all
                .where((b) => b.status == BookingStatus.accepted || b.status == BookingStatus.checkedIn)
                .toList()
              ..sort((a, b) => a.date.compareTo(b.date));
            final done = all.where((b) => b.status == BookingStatus.completed).toList();
            final list = [pending, accepted, done][_tab];

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: PillTabs(
                    labels: ['Pending ${pending.length}', 'Accepted', 'Completed'],
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? const EmptyState(icon: PhosphorIconsRegular.tray, title: 'No bookings here')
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
    final db = ref.read(databaseServiceProvider);
    Future<void> set(BookingStatus s, String msg) =>
        runWithSnack(ref, context, () => db.updateBookingStatus(b, s), success: msg);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialAvatar(name: b.ownerName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.ownerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(b.petName, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
              StatusChip.booking(b.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(b.serviceName, style: const TextStyle(fontWeight: FontWeight.w600))),
              Text(Fmt.tk(b.price), style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 2),
          Text('${Fmt.shortDate(b.date)} · ${b.time}',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          if (b.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Note: ${b.note}', style: const TextStyle(fontSize: 13)),
          ],
          if (b.status == BookingStatus.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => set(BookingStatus.declined, 'Booking declined'),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => set(BookingStatus.accepted, 'Booking accepted'),
                    child: const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
          if (b.status == BookingStatus.accepted && b.isToday) ...[
            const SizedBox(height: 12),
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
