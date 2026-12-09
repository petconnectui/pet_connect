import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';

/// Screen 27: Verify provider. [id] = provider id.
class VerifyProviderScreen extends ConsumerStatefulWidget {
  const VerifyProviderScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<VerifyProviderScreen> createState() => _VerifyProviderScreenState();
}

class _VerifyProviderScreenState extends ConsumerState<VerifyProviderScreen> {
  final _checks = [false, false, false];
  bool _busy = false;

  static const _docs = [('nid', 'National ID'), ('trade_license', 'Trade license'), ('tin', 'TIN certificate')];
  static const _checkLabels = ['Identity verified', 'Business address confirmed', 'Pricing follows guidelines'];

  Future<void> _open(String path) async {
    await runWithSnack(ref, context, () async {
      final url = await ref.read(storageServiceProvider).documentUrl(path);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    });
  }

  Future<void> _set(ProviderProfile p, VerificationStatus status) async {
    setState(() => _busy = true);
    final ok = await runWithSnack(
      ref,
      context,
      () => ref.read(databaseServiceProvider).setProviderVerification(p.id, status),
      success: status == VerificationStatus.verified ? '${p.businessName} approved' : '${p.businessName} rejected',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final provider = ref.watch(providerByIdProvider(widget.id ?? ''));

    return Scaffold(
      appBar: AppBar(title: const Text('Verify provider')),
      body: AsyncView(
        value: provider,
        builder: (p) {
          if (p == null) return const EmptyState(icon: PhosphorIconsRegular.storefront, title: 'Provider not found');
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    AppCard(
                      child: Row(
                        children: [
                          InitialAvatar(name: p.businessName, color: AppColors.primary, size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.businessName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('Owner: ${p.ownerName}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                          switch (p.verified) {
                            VerificationStatus.pending => StatusChip.warning('Pending'),
                            VerificationStatus.verified => StatusChip.success('Verified'),
                            VerificationStatus.suspended => StatusChip.danger('Suspended'),
                          },
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppCard(
                      child: Column(
                        children: [
                          InfoRow(label: 'Category', value: ProviderCategory.label(p.category)),
                          InfoRow(label: 'Phone', value: p.phone),
                          InfoRow(label: 'Email', value: p.email),
                          InfoRow(label: 'Address', value: p.address),
                          if (p.startingPrice > 0) InfoRow(label: 'Starting price', value: Fmt.tk(p.startingPrice)),
                          if (p.createdAt != null) InfoRow(label: 'Submitted', value: Fmt.date(p.createdAt!.toLocal())),
                        ],
                      ),
                    ),
                    const SectionHeader(title: 'Documents'),
                    for (final (key, label) in _docs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          child: Row(
                            children: [
                              const Icon(PhosphorIconsRegular.fileText, color: AppColors.primaryText),
                              const SizedBox(width: 12),
                              Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
                              p.documents[key] != null
                                  ? TextButton(onPressed: () => _open(p.documents[key]!), child: const Text('View'))
                                  : const Text('Not uploaded',
                                      style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ),
                    const SectionHeader(title: 'Checklist'),
                    for (var i = 0; i < _checkLabels.length; i++)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _checks[i],
                        onChanged: (v) => setState(() => _checks[i] = v ?? false),
                        title: Text(_checkLabels[i]),
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                          onPressed: _busy ? null : () => _set(p, VerificationStatus.suspended),
                          child: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _busy || _checks.contains(false) || p.isVerified
                              ? null
                              : () => _set(p, VerificationStatus.verified),
                          child: Text(p.isVerified ? 'Already verified' : 'Approve provider'),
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
