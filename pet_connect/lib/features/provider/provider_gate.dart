import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';

/// Shows [builder] once the provider has registered their business,
/// otherwise a "Complete registration" prompt.
class ProviderGate extends ConsumerWidget {
  const ProviderGate({super.key, required this.builder});

  final Widget Function(ProviderProfile provider) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncView(
      value: ref.watch(myProviderProvider),
      onRetry: () => ref.invalidate(myProviderProvider),
      builder: (p) => p != null
          ? builder(p)
          : EmptyState(
              icon: PhosphorIconsRegular.storefront,
              title: 'Set up your business',
              message: 'Register your business and upload your documents. '
                  'Pet owners can book you after an admin approves it.',
              action: ElevatedButton(
                onPressed: () => context.push(Routes.providerRegister),
                child: const Text('Complete registration'),
              ),
            ),
    );
  }
}

/// Banner shown while the admin hasn't approved the business yet.
class VerificationBanner extends StatelessWidget {
  const VerificationBanner({super.key, required this.provider});

  final ProviderProfile provider;

  @override
  Widget build(BuildContext context) {
    if (provider.isVerified) return const SizedBox.shrink();
    final suspended = provider.verified == VerificationStatus.suspended;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: suspended ? AppColors.dangerLight : AppColors.warningLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(suspended ? PhosphorIconsRegular.prohibit : PhosphorIconsRegular.hourglassHigh,
              color: suspended ? AppColors.danger : AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              suspended
                  ? 'Your business is suspended. Contact PetConnect support.'
                  : 'Waiting for admin approval. Owners will see you once you are verified.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
