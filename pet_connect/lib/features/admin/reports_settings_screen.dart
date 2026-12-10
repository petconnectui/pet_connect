import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/device_prefs.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/profile_widgets.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'admin_state.dart';

/// Screen 30: Reports and settings.
class ReportsSettingsScreen extends ConsumerStatefulWidget {
  const ReportsSettingsScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ReportsSettingsScreen> createState() => _ReportsSettingsScreenState();
}

class _ReportsSettingsScreenState extends ConsumerState<ReportsSettingsScreen> {
  int _range = 2; // Today, This week, This month

  bool _inRange(Booking b) {
    final now = DateTime.now();
    final created = (b.createdAt ?? b.date).toLocal();
    return switch (_range) {
      0 => Fmt.day(created) == Fmt.day(now),
      1 => created.isAfter(Fmt.day(now).subtract(Duration(days: now.weekday - 1))),
      _ => created.year == now.year && created.month == now.month,
    };
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allBookingsProvider);
    final user = ref.watch(appUserProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Reports'), automaticallyImplyLeading: false),
      body: AsyncView(
        value: all,
        onRetry: () => ref.invalidate(allBookingsProvider),
        builder: (bookings) {
          final inRange = bookings.where(_inRange).toList();
          int count(BookingStatus s) => inRange.where((b) => b.status == s).length;
          final pending = count(BookingStatus.pending) + count(BookingStatus.accepted) + count(BookingStatus.checkedIn);
          final cancelled = count(BookingStatus.cancelled) + count(BookingStatus.declined);
          final revenue = inRange.where((b) => b.status == BookingStatus.completed).fold<int>(0, (s, b) => s + b.price);

          // Bookings per month, last 6 months.
          final now = DateTime.now();
          final months = List.generate(6, (i) => DateTime(now.year, now.month - 5 + i));
          final perMonth = [
            for (final m in months)
              bookings.where((b) {
                final c = (b.createdAt ?? b.date).toLocal();
                return c.year == m.year && c.month == m.month;
              }).length,
          ];
          final maxY = (perMonth.fold<int>(0, (a, b) => a > b ? a : b) * 1.2 + 1);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              PillTabs(
                labels: const ['Today', 'This week', 'This month'],
                index: _range,
                onChanged: (i) => setState(() => _range = i),
              ),
              const SizedBox(height: 14),
              ColumnsWrap(
                minWidth: 140,
                maxColumns: 4,
                children: [
                  StatTile(value: '${inRange.length}', label: 'Bookings', icon: PhosphorIconsRegular.receipt),
                  StatTile(
                    value: '${count(BookingStatus.completed)}',
                    label: 'Completed',
                    icon: PhosphorIconsRegular.checkCircle,
                    color: AppColors.success,
                  ),
                  StatTile(
                      value: '$pending',
                      label: 'In progress',
                      icon: PhosphorIconsRegular.hourglassHigh,
                      color: AppColors.warning),
                  StatTile(
                      value: '$cancelled',
                      label: 'Cancelled',
                      icon: PhosphorIconsRegular.xCircle,
                      color: AppColors.danger),
                ],
              ),
              const SizedBox(height: 10),
              AppCard(
                child: Row(
                  children: [
                    const Expanded(
                        child: Text('Value of completed bookings', style: TextStyle(color: AppColors.textMuted))),
                    Text(Fmt.tk(revenue), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bookings per month', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 170,
                      child: BarChart(
                        BarChartData(
                          maxY: maxY,
                          alignment: BarChartAlignment.spaceAround,
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 24,
                                getTitlesWidget: (value, meta) => Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(Fmt.month(months[value.toInt()]),
                                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                ),
                              ),
                            ),
                          ),
                          // Each bar shows its number on top.
                          barTouchData: BarTouchData(
                            enabled: false,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => Colors.transparent,
                              tooltipPadding: EdgeInsets.zero,
                              tooltipMargin: 4,
                              getTooltipItem: (_, __, rod, ___) => BarTooltipItem(
                                '${rod.toY.round()}',
                                const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                              ),
                            ),
                          ),
                          barGroups: [
                            for (var i = 0; i < months.length; i++)
                              BarChartGroupData(
                                x: i,
                                showingTooltipIndicators: const [0],
                                barRods: [
                                  BarChartRodData(
                                    toY: perMonth[i].toDouble(),
                                    width: 22,
                                    color: i == months.length - 1
                                        ? AppColors.primary
                                        : AppColors.primary.withValues(alpha: 0.3),
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SectionHeader(title: 'Settings'),
              SettingsGroup(children: [
                SettingsRow(
                  icon: PhosphorIconsRegular.headset,
                  label: 'Account help requests',
                  onTap: () => context.push(Routes.adminHelp),
                ),
                SettingsRow(
                  icon: PhosphorIconsRegular.bell,
                  label: 'Notifications',
                  trailing: Switch(
                    value: ref.watch(alertsEnabledProvider),
                    onChanged: (v) => ref.read(alertsEnabledProvider.notifier).set(v),
                  ),
                ),
                SettingsRow(
                  icon: PhosphorIconsRegular.lock,
                  label: 'Change password by email',
                  onTap: () async {
                    if (user == null) return;
                    await runWithSnack(
                      ref,
                      context,
                      () => ref.read(authServiceProvider).sendPasswordReset(user.email),
                      success: 'Password reset email sent to ${user.email}',
                    );
                  },
                ),
                SettingsRow(
                  icon: PhosphorIconsRegular.signOut,
                  label: 'Log out',
                  color: AppColors.danger,
                  trailing: const SizedBox.shrink(),
                  onTap: () => confirmLogout(context, ref),
                ),
              ]),
            ],
          );
        },
      ),
    );
  }
}
