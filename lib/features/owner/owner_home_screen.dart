import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../core/widgets/provider_card.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

/// Screen 06: Owner home.
class OwnerHomeScreen extends ConsumerWidget {
  const OwnerHomeScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(appUserProvider).valueOrNull;
    final providers = ref.watch(verifiedProvidersProvider);
    final me = ref.watch(myLocationProvider).valueOrNull;
    final upcoming = ref
            .watch(myBookingsProvider)
            .valueOrNull
            ?.where((b) => b.isUpcoming)
            .length ??
        0;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(verifiedProvidersProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  InitialAvatar(name: user?.name ?? '', size: 44, color: AppColors.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hello, ${user?.firstName ?? ''}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const Text('How can we help your pet today?',
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => context.go(Routes.ownerBookings),
                    icon: Badge(
                      isLabelVisible: upcoming > 0,
                      backgroundColor: AppColors.accent,
                      smallSize: 8,
                      child: const Icon(Icons.notifications_none),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => context.go(Routes.ownerExplore),
                child: AbsorbPointer(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search grooming, vets, sitters...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.6,
                children: [
                  _Tile(
                    icon: Icons.search,
                    label: 'Find providers',
                    color: AppColors.primary,
                    onTap: () => context.go(Routes.ownerExplore),
                  ),
                  _Tile(
                    icon: Icons.pets,
                    label: 'My pets',
                    color: AppColors.accent,
                    onTap: () => context.push(Routes.myPets),
                  ),
                  _Tile(
                    icon: Icons.calendar_today_outlined,
                    label: 'Bookings',
                    color: AppColors.primary,
                    badge: upcoming > 0 ? '$upcoming' : null,
                    onTap: () => context.go(Routes.ownerBookings),
                  ),
                  _Tile(
                    icon: Icons.verified_user_outlined,
                    label: 'Vets & vaccines',
                    color: AppColors.primary,
                    onTap: () {
                      ref.read(providerFilterProvider.notifier).state =
                          const ProviderFilter(category: 'vet');
                      context.go(Routes.ownerExplore);
                    },
                  ),
                ],
              ),
              SectionHeader(
                title: 'Nearby providers',
                action: 'See all',
                onAction: () => context.go(Routes.ownerExplore),
              ),
              AsyncView(
                value: providers,
                builder: (list) {
                  if (list.isEmpty) {
                    return const EmptyState(
                      icon: Icons.storefront_outlined,
                      title: 'No providers yet',
                      message: 'Verified providers will show up here.',
                    );
                  }
                  final sorted = [...list];
                  if (me != null) {
                    sorted.sort((a, b) => (distanceTo(me, a) ?? 1e9).compareTo(distanceTo(me, b) ?? 1e9));
                  }
                  return Column(
                    children: [
                      for (final p in sorted.take(5))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ProviderCard(
                            provider: p,
                            compact: true,
                            distanceMeters: distanceTo(me, p),
                            actionLabel: 'View',
                            onView: () => context.push(Routes.providerProfile(p.id)),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.color, required this.onTap, this.badge});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              if (badge != null) StatusChipSmall(text: badge!),
            ],
          ),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class StatusChipSmall extends StatelessWidget {
  const StatusChipSmall({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
      );
}
