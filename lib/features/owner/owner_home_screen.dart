import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/provider_card.dart';
import '../../models/provider_profile.dart';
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
                  Bounce(
                    onTap: () => context.go(Routes.ownerProfile),
                    child: LogoBadge(url: user?.photoUrl, name: user?.name ?? '', size: 50),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hello, ${user?.firstName ?? ''} 👋',
                            style: Theme.of(context).textTheme.titleLarge),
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
              const SizedBox(height: 2),
              PopIn(child: _HomeBanner(onTap: () => context.go(Routes.ownerExplore))),
              const SectionHeader(title: 'What does your pet need?'),
              Row(
                children: [
                  for (final c in ProviderCategory.all)
                    Expanded(
                      child: _CategoryBubble(
                        category: c,
                        onTap: () {
                          ref.read(providerFilterProvider.notifier).state = ProviderFilter(category: c);
                          context.go(Routes.ownerExplore);
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.6,
                children: [
                  _Tile(
                    icon: Icons.search_rounded,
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
                    icon: Icons.calendar_month_rounded,
                    label: 'Bookings',
                    color: AppColors.sky,
                    badge: upcoming > 0 ? '$upcoming' : null,
                    onTap: () => context.go(Routes.ownerBookings),
                  ),
                  _Tile(
                    icon: Icons.vaccines_rounded,
                    label: 'Vets & vaccines',
                    color: AppColors.mint,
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
    return Bounce(
      onTap: onTap,
      child: AppCard(
      color: color.withValues(alpha: 0.10),
      borderColor: Colors.transparent,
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              if (badge != null) StatusChipSmall(text: badge!),
            ],
          ),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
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

/// Big friendly banner. Put your own picture at assets/images/home_banner.png.
class _HomeBanner extends StatelessWidget {
  const _HomeBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Bounce(
      onTap: onTap,
      child: Container(
        height: 150,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(colors: [Color(0xFFFF9A6B), AppColors.accent]),
          boxShadow: AppColors.softShadow,
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: PawPattern(color: Colors.white, opacity: 0.18, count: 10)),
            Positioned(
              right: -6,
              bottom: -6,
              top: 10,
              width: 150,
              child: AppAsset(
                'home_banner.png',
                fallback: const Center(child: BobbingPaw(size: 84, color: Colors.white)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 150, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Pamper your pet today',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, height: 1.15)),
                  const SizedBox(height: 6),
                  const Text('Grooming, vets & sitters near you',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: const Text('Book now  →',
                        style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round colourful category button: Grooming, Vet, Sitting, Daycare.
class _CategoryBubble extends StatelessWidget {
  const _CategoryBubble({required this.category, required this.onTap});

  final String category;
  final VoidCallback onTap;

  static IconData _icon(String c) => switch (c) {
        'grooming' => Icons.content_cut_rounded,
        'vet' => Icons.medical_services_rounded,
        'sitting' => Icons.home_rounded,
        'daycare' => Icons.sports_baseball_rounded,
        _ => Icons.pets,
      };

  @override
  Widget build(BuildContext context) {
    final c = AppColors.category(category);
    return Bounce(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(color: c.bg, shape: BoxShape.circle),
            child: Icon(_icon(category), color: c.fg, size: 28),
          ),
          const SizedBox(height: 6),
          Text(ProviderCategory.label(category),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }
}
