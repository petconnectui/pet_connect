import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'admin_state.dart';

/// Screen 26: Admin dashboard.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(allUsersProvider).valueOrNull ?? const [];
    final providers = ref.watch(allProvidersProvider);
    final bookings = ref.watch(allBookingsProvider).valueOrNull ?? const [];
    final list = providers.valueOrNull ?? const <ProviderProfile>[];
    final pending = list.where((p) => p.verified == VerificationStatus.pending).toList();
    final todayCount = bookings.where((b) => b.isToday).length;
    final openHelp = ref.watch(helpRequestsProvider).valueOrNull?.where((r) => r.open).length ?? 0;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Welcome, Admin', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  onPressed: () => context.go(Routes.adminProviders),
                  icon: Badge(
                    isLabelVisible: pending.isNotEmpty,
                    backgroundColor: AppColors.accent,
                    smallSize: 8,
                    child: const Icon(PhosphorIconsRegular.bell),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (openHelp > 0) ...[
              AppCard(
                color: AppColors.accentLight,
                borderColor: AppColors.accentLight,
                onTap: () => context.push(Routes.adminHelp),
                child: Row(
                  children: [
                    const Icon(PhosphorIconsRegular.headset, color: AppColors.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$openHelp ${openHelp == 1 ? 'person needs' : 'people need'} help finding their account',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Icon(PhosphorIconsRegular.caretRight, color: AppColors.accent),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                StatTile(icon: PhosphorIconsRegular.users, value: '${users.length}', label: 'Total users'),
                StatTile(icon: PhosphorIconsRegular.shieldCheck, value: '${list.length}', label: 'Providers'),
                StatTile(
                  icon: PhosphorIconsRegular.hourglassHigh,
                  value: '${pending.length}',
                  label: 'Pending review',
                  color: AppColors.warning,
                ),
                StatTile(icon: PhosphorIconsRegular.calendarBlank, value: '$todayCount', label: 'Bookings today'),
              ],
            ),
            SectionHeader(
              title: 'Pending approvals',
              action: 'See all',
              onAction: () => context.go(Routes.adminProviders),
            ),
            if (providers.isLoading) const Center(child: CircularProgressIndicator()),
            if (!providers.isLoading && pending.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No providers waiting for approval.', style: TextStyle(color: AppColors.textMuted)),
              ),
            for (final p in pending)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          InitialAvatar(name: p.businessName, color: AppColors.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.businessName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('${ProviderCategory.label(p.category)} · ${p.ownerName}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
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
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                              onPressed: () => context.push(Routes.verifyProvider(p.id)),
                              child: const Text('Review'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
                              onPressed: () => runWithSnack(
                                ref,
                                context,
                                () => ref
                                    .read(databaseServiceProvider)
                                    .setProviderVerification(p.id, VerificationStatus.verified),
                                success: '${p.businessName} approved',
                              ),
                              child: const Text('Approve'),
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
