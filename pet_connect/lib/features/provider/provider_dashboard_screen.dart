import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/clock_builder.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/notification_bell.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/profile_widgets.dart';
import '../../models/booking.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'provider_gate.dart';
import 'visit_status.dart';

class ProviderDashboardScreen extends ConsumerWidget {
  const ProviderDashboardScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: ProviderGate(
          builder: (p) => AsyncView(
            value: ref.watch(providerBookingsProvider(p.id)),
            onRetry: () => ref.invalidate(providerBookingsProvider(p.id)),
            builder: (bookings) => _content(context, ref, p, bookings),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, ProviderProfile p, List<Booking> bookings) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final pending = bookings.where((b) => b.status == BookingStatus.pending).length;
    final upcoming = bookings.where((b) => b.isUpcoming).length;
    final completed = bookings.where((b) => b.status == BookingStatus.completed).toList();
    final earnings = completed
        .where((b) => b.date.year == now.year && b.date.month == now.month)
        .fold<int>(0, (sum, b) => sum + b.price);
    final today = bookings.where((b) => b.isToday && (b.isUpcoming || b.status == BookingStatus.completed)).toList()
      ..sort((a, b) => (Fmt.parseTime(a.time) ?? 0).compareTo(Fmt.parseTime(b.time) ?? 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.screen, Space.lg, Space.screen, Space.xl),
      children: [
        Row(
          children: [
            LogoBadge(url: p.avatarUrl, name: p.businessName, size: 52, color: AppColors.category(p.category).fg),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.businessName, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleLarge),
                  Text(
                    p.acceptingBookings ? 'Accepting bookings' : 'Not accepting bookings',
                    style:
                        TextStyle(fontSize: 13, color: p.acceptingBookings ? AppColors.success : AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Semantics(
              label: 'Accept bookings',
              child: Switch(
                value: p.acceptingBookings,
                onChanged: (v) =>
                    runWithSnack(ref, context, () => ref.read(databaseServiceProvider).setAcceptingBookings(p.id, v)),
              ),
            ),
            const SizedBox(width: Space.xs),
            const NotificationBell(),
          ],
        ),
        const SizedBox(height: Space.lg),
        VerificationBanner(provider: p),
        if (p.petTypes.isEmpty) ...[
          AppCard(
            color: AppColors.lavenderLight,
            borderColor: AppColors.lavenderLight,
            onTap: () => context.go(Routes.providerProfileOwn),
            child: const Row(
              children: [
                Icon(PhosphorIconsRegular.pawPrint, color: AppColors.accent),
                SizedBox(width: Space.md),
                Expanded(
                  child: Text('Add the pets you care for, so owners can find you. Open Business, then Edit.',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                Icon(PhosphorIconsRegular.caretRight, size: 18, color: AppColors.accent),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
        ],
        if (pending > 0) ...[
          AppCard(
            color: AppColors.blush,
            borderColor: AppColors.blush,
            onTap: () => context.go(Routes.providerBookings),
            child: Row(
              children: [
                const Icon(PhosphorIconsRegular.bellRinging, color: AppColors.primaryText),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(
                    '$pending booking ${pending == 1 ? 'request needs' : 'requests need'} your answer',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(PhosphorIconsRegular.caretRight, size: 18, color: AppColors.primaryText),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
        ],
        Container(
          padding: const EdgeInsets.all(Space.screen),
          decoration: BoxDecoration(color: AppColors.lavender, borderRadius: BorderRadius.circular(Radii.lg)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("This month's earnings", style: TextStyle(fontSize: 14)),
              const SizedBox(height: Space.xs),
              Text(Fmt.tk(earnings), style: text.headlineLarge),
              const SizedBox(height: Space.xs),
              const Text('From completed bookings, paid at your salon', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            Expanded(child: StatTile(value: '$upcoming', label: 'Upcoming')),
            const SizedBox(width: Space.sm),
            Expanded(child: StatTile(value: '${completed.length}', label: 'Completed')),
            const SizedBox(width: Space.sm),
            Expanded(child: StatTile(value: p.rating > 0 ? p.rating.toStringAsFixed(1) : '–', label: 'Rating')),
          ],
        ),
        SectionHeader(
          title: "Today's schedule",
          action: 'All bookings',
          onAction: () => context.go(Routes.providerBookings),
        ),
        if (today.isEmpty)
          const AppCard(
            child: Row(
              children: [
                Icon(PhosphorIconsRegular.calendarBlank, color: AppColors.textSubtle),
                SizedBox(width: Space.md),
                Expanded(child: Text('No bookings today.', style: TextStyle(color: AppColors.textMuted))),
              ],
            ),
          ),
        for (final b in today)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: AppCard(
              onTap: () => context.go(Routes.providerBookings),
              child: Row(
                children: [
                  Text(b.time, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primaryText)),
                  const SizedBox(width: Space.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.petName.isEmpty ? b.ownerName : b.petName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${b.serviceName} · ${b.ownerName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  ClockBuilder(builder: (_, now) => visitChip(b, now) ?? const SizedBox.shrink()),
                ],
              ),
            ),
          ),
        const SectionHeader(title: 'Manage'),
        PrimaryButton(
          label: 'Scan check-in code',
          icon: PhosphorIconsRegular.qrCode,
          onPressed: () => context.push(Routes.qrScan),
        ),
        const SizedBox(height: Space.md),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: PhosphorIconsRegular.chatCircle,
              label: 'Messages',
              onTap: () => context.push(Routes.providerMessages),
            ),
            SettingsRow(
              icon: PhosphorIconsRegular.listBullets,
              label: 'Services and prices',
              onTap: () => context.push(Routes.manageServices),
            ),
            SettingsRow(
              icon: PhosphorIconsRegular.clock,
              label: 'Hours and time slots',
              onTap: () => context.push(Routes.schedule),
            ),
            SettingsRow(
              icon: PhosphorIconsRegular.users,
              label: 'Customers',
              onTap: () => context.push(Routes.customers),
            ),
          ],
        ),
      ],
    );
  }
}
