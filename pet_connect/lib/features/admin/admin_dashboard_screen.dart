import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/notification_bell.dart';
import '../../core/widgets/playful.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'admin_state.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key, this.id});

  final String? id;

  /// A number, or a dash while it is loading or could not be read.
  static String _count(int? n) => n == null ? '–' : '$n';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(allUsersProvider);
    final providers = ref.watch(allProvidersProvider);
    final bookings = ref.watch(allBookingsProvider);
    final list = providers.valueOrNull ?? const <ProviderProfile>[];
    final pending = list.where((p) => p.verified == VerificationStatus.pending).toList();
    final todayCount = bookings.valueOrNull?.where((b) => b.isToday).length;
    final failed = users.hasError || providers.hasError || bookings.hasError;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Overview', style: Theme.of(context).textTheme.headlineMedium),
                      Text(Fmt.date(DateTime.now()), style: const TextStyle(color: AppColors.textMuted)),
                    ],
                  ),
                ),
                const NotificationBell(),
              ],
            ),
            const SizedBox(height: 16),
            if (failed) ...[
              AppCard(
                color: AppColors.dangerLight,
                borderColor: AppColors.dangerLight,
                child: Row(
                  children: [
                    const Icon(PhosphorIconsRegular.cloudSlash, color: AppColors.danger),
                    const SizedBox(width: Space.md),
                    const Expanded(child: Text('Some numbers could not be loaded.')),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(allUsersProvider);
                        ref.invalidate(allProvidersProvider);
                        ref.invalidate(allBookingsProvider);
                      },
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.md),
            ],
            ColumnsWrap(
              minWidth: 140,
              maxColumns: 4,
              children: [
                StatTile(
                    icon: PhosphorIconsRegular.users, value: _count(users.valueOrNull?.length), label: 'Total users'),
                StatTile(
                    icon: PhosphorIconsRegular.shieldCheck,
                    value: _count(providers.valueOrNull?.length),
                    label: 'Providers'),
                StatTile(
                  icon: PhosphorIconsRegular.hourglassHigh,
                  value: providers.hasValue ? '${pending.length}' : '–',
                  label: 'To review',
                  color: AppColors.warning,
                ),
                StatTile(icon: PhosphorIconsRegular.calendarBlank, value: _count(todayCount), label: 'Bookings today'),
              ],
            ),
            SectionHeader(
              title: 'Waiting for approval',
              action: 'See all',
              onAction: () => context.go(Routes.adminProviders),
            ),
            if (providers.isLoading) const LoadingView(),
            if (providers.hasValue && pending.isEmpty)
              const AppCard(
                child: Row(
                  children: [
                    Icon(PhosphorIconsRegular.checkCircle, color: AppColors.success),
                    SizedBox(width: Space.md),
                    Expanded(child: Text('All caught up. No providers are waiting.')),
                  ],
                ),
              ),
            for (final p in pending)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          LogoBadge(
                              url: p.avatarUrl,
                              name: p.businessName,
                              size: 44,
                              color: AppColors.category(p.category).fg),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.businessName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('${ProviderCategory.label(p.category)} · ${p.ownerName}',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                              onPressed: () => context.push(Routes.verifyProvider(p.id)),
                              child: const FitLabel('Review'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                              onPressed: () => runWithSnack(
                                ref,
                                context,
                                () => ref
                                    .read(databaseServiceProvider)
                                    .setProviderVerification(p.id, VerificationStatus.verified),
                                success: '${p.businessName} approved',
                              ),
                              child: const FitLabel('Approve'),
                            ),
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
    );
  }
}
