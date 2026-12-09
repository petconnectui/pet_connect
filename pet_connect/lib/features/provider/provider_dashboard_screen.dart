import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'provider_gate.dart';

/// Screen 17: Provider dashboard.
class ProviderDashboardScreen extends ConsumerWidget {
  const ProviderDashboardScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: ProviderGate(
          builder: (p) {
            final bookings = ref.watch(providerBookingsProvider(p.id)).valueOrNull ?? const <Booking>[];
            final now = DateTime.now();
            final upcoming = bookings.where((b) => b.isUpcoming).length;
            final completed = bookings.where((b) => b.status == BookingStatus.completed).toList();
            final earnings = completed
                .where((b) => b.date.year == now.year && b.date.month == now.month)
                .fold<int>(0, (sum, b) => sum + b.price);
            final today = bookings
                .where((b) => b.isToday && (b.isUpcoming || b.status == BookingStatus.completed))
                .toList()
              ..sort((a, b) => (Fmt.parseTime(a.time) ?? 0).compareTo(Fmt.parseTime(b.time) ?? 0));

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    InitialAvatar(name: p.businessName, size: 44, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.businessName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                          Text(p.acceptingBookings ? 'Accepting bookings' : 'Not accepting bookings',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: p.acceptingBookings ? AppColors.success : AppColors.textMuted)),
                        ],
                      ),
                    ),
                    Switch(
                      value: p.acceptingBookings,
                      onChanged: (v) => runWithSnack(
                          ref, context, () => ref.read(databaseServiceProvider).setAcceptingBookings(p.id, v)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                VerificationBanner(provider: p),
                Row(
                  children: [
                    Expanded(child: StatTile(value: '$upcoming', label: 'Upcoming')),
                    const SizedBox(width: 10),
                    Expanded(child: StatTile(value: '${completed.length}', label: 'Completed')),
                    const SizedBox(width: 10),
                    Expanded(child: StatTile(value: p.rating.toStringAsFixed(1), label: 'Rating')),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(Radii.lg)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("This month's earnings", style: TextStyle(color: AppColors.onPrimary, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(Fmt.tk(earnings),
                          style: const TextStyle(color: AppColors.onPrimary, fontSize: 26, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SectionHeader(title: 'Quick actions'),
                Row(
                  children: [
                    _Action(icon: PhosphorIconsRegular.calendarBlank, label: 'Bookings',
                        onTap: () => context.go(Routes.providerBookings)),
                    _Action(icon: PhosphorIconsRegular.scissors, label: 'Services',
                        onTap: () => context.push(Routes.manageServices)),
                    _Action(icon: PhosphorIconsRegular.clock, label: 'Hours', onTap: () => context.push(Routes.schedule)),
                    _Action(icon: PhosphorIconsRegular.users, label: 'Clients',
                        onTap: () => context.push(Routes.customers)),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(Routes.qrScan),
                    icon: const Icon(PhosphorIconsRegular.qrCode),
                    label: const Text('Scan booking QR'),
                  ),
                ),
                SectionHeader(
                  title: "Today's schedule",
                  action: 'View all',
                  onAction: () => context.go(Routes.providerBookings),
                ),
                if (today.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('No bookings today.', style: TextStyle(color: AppColors.textMuted)),
                  ),
                for (final b in today)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      child: Row(
                        children: [
                          InitialAvatar(name: b.ownerName),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${b.ownerName} · ${b.petName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('${b.serviceName} · ${b.time}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                          Text(Fmt.tk(b.price), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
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

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primaryText),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
