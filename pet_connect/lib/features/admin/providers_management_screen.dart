import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import '../provider/branding_editor.dart';
import 'admin_state.dart';

/// Screen 29: Providers (all businesses, suspend / reactivate).
class ProvidersManagementScreen extends ConsumerStatefulWidget {
  const ProvidersManagementScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ProvidersManagementScreen> createState() => _ProvidersManagementScreenState();
}

class _ProvidersManagementScreenState extends ConsumerState<ProvidersManagementScreen> {
  int _tab = 0;

  StatusChip _chip(VerificationStatus s) => switch (s) {
        VerificationStatus.verified => StatusChip.success('Verified'),
        VerificationStatus.pending => StatusChip.warning('Pending'),
        VerificationStatus.suspended => StatusChip.danger('Suspended'),
      };

  Future<void> _set(ProviderProfile p, VerificationStatus status, String success) =>
      runWithSnack(ref, context, () => ref.read(databaseServiceProvider).setProviderVerification(p.id, status),
          success: success);

  Future<void> _suspend(ProviderProfile p) async {
    final ok = await confirmAction(
      context,
      title: 'Suspend ${p.businessName}?',
      message: 'Owners will no longer find this business. You can reactivate it later.',
      action: 'Suspend',
    );
    if (ok && mounted) await _set(p, VerificationStatus.suspended, '${p.businessName} suspended');
  }

  @override
  Widget build(BuildContext context) {
    final large = hasLargeText(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Providers'), automaticallyImplyLeading: false),
      body: AsyncView(
        value: ref.watch(allProvidersProvider),
        onRetry: () => ref.invalidate(allProvidersProvider),
        builder: (all) {
          final verified = all.where((p) => p.verified == VerificationStatus.verified).length;
          final pending = all.where((p) => p.verified == VerificationStatus.pending).length;
          final list = switch (_tab) {
            1 => all.where((p) => p.verified == VerificationStatus.verified).toList(),
            2 => all.where((p) => p.verified == VerificationStatus.pending).toList(),
            3 => all.where((p) => p.verified == VerificationStatus.suspended).toList(),
            _ => all,
          };
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(child: StatTile(value: '${all.length}', label: 'Total')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(value: '$verified', label: 'Verified')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(value: '$pending', label: 'Pending', color: AppColors.warning)),
                ],
              ),
              const SizedBox(height: 14),
              PillTabs(
                labels: const ['All', 'Verified', 'Pending', 'Suspended'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                const EmptyState(
                    icon: PhosphorIconsRegular.storefront, title: 'No providers here', message: 'Try another tab.'),
              for (final p in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, Space.xs),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            LogoBadge(
                                url: p.avatarUrl,
                                name: p.businessName,
                                size: 56,
                                color: AppColors.category(p.category).fg),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.businessName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  Text(
                                    '${ProviderCategory.label(p.category)} · ${p.address}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                                  ),
                                  if (large) ...[const SizedBox(height: Space.sm), _chip(p.verified)],
                                ],
                              ),
                            ),
                            if (!large) ...[const SizedBox(width: Space.sm), _chip(p.verified)],
                          ],
                        ),
                        const SizedBox(height: Space.sm),
                        Transform.translate(
                          offset: const Offset(-Space.md, 0), // lines the first link up with the logo
                          child: Wrap(
                            children: [
                              TextButton(
                                onPressed: () => context.push(Routes.verifyProvider(p.id)),
                                child: Text(p.verified == VerificationStatus.pending ? 'Review' : 'Details'),
                              ),
                              TextButton(onPressed: () => showBrandingEditor(context, p), child: const Text('Photos')),
                              if (p.verified == VerificationStatus.verified)
                                TextButton(
                                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                                  onPressed: () => _suspend(p),
                                  child: const Text('Suspend'),
                                ),
                              if (p.verified == VerificationStatus.suspended)
                                TextButton(
                                  style: TextButton.styleFrom(foregroundColor: AppColors.success),
                                  onPressed: () =>
                                      _set(p, VerificationStatus.verified, '${p.businessName} reactivated'),
                                  child: const Text('Reactivate'),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
