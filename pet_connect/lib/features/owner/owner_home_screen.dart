import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/notification_bell.dart';
import '../../core/widgets/pet_type_widgets.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/provider_card.dart';
import '../../models/booking.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'home_widgets.dart';
import 'owner_state.dart';

class OwnerHomeScreen extends ConsumerWidget {
  const OwnerHomeScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(appUserProvider).valueOrNull;
    final visitor = user == null;
    final providers = ref.watch(verifiedProvidersProvider);
    final me = ref.watch(myLocationProvider).valueOrNull;
    final pets = ref.watch(myPetsProvider);
    final upcoming =
        (ref.watch(myBookingsProvider).valueOrNull ?? const <Booking>[]).where((b) => b.isUpcoming).toList();
    final next = _nextVisit(upcoming);

    void openCategory(String c) {
      ref.read(providerFilterProvider.notifier).state = ProviderFilter(category: c);
      context.go(Routes.ownerExplore);
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(verifiedProvidersProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.lg, Space.screen, Space.xxl),
            children: [
              if (visitor)
                const _VisitorHeader()
              else
                _Header(
                  firstName: user.firstName,
                  name: user.name,
                  photoUrl: user.photoUrl,
                  subtitle: me != null ? 'Showing care near you' : 'How can we help your pet today?',
                ),
              // The pets sit on the top edge of the search box.
              SizedBox(height: visitor ? 0 : Space.lg),
              const HomeSearchBox(),
              if (!visitor) const SizedBox(height: Space.lg),
              if (visitor)
                const SizedBox.shrink()
              else if (next != null)
                PopIn(delay: 1, child: NextVisitCard(booking: next, total: upcoming.length))
              else
                PromoCard(
                  title: upcoming.isEmpty
                      ? 'Care they will love'
                      : 'You have ${upcoming.length} open ${upcoming.length == 1 ? 'booking' : 'bookings'}',
                  body: upcoming.isEmpty
                      ? 'Book verified groomers, vets and sitters.'
                      : 'See times, check-in codes and messages.',
                  action: upcoming.isEmpty ? 'Book a visit' : 'View bookings',
                  onTap: () => context.go(upcoming.isEmpty ? Routes.ownerExplore : Routes.ownerBookings),
                ),
              SectionHeader(title: visitor ? 'Choose your pet' : 'Care by pet'),
              PopIn(
                  delay: 2,
                  child: PetTypeRow(
                    onTap: (type) {
                      ref.read(providerFilterProvider.notifier).state = ProviderFilter(petType: type);
                      context.go(Routes.ownerExplore);
                    },
                  )),
              const SectionHeader(title: 'Services'),
              LayoutBuilder(
                builder: (context, box) {
                  final cols = box.maxWidth < 560 ? 2 : 4;
                  final width = (box.maxWidth - Space.md * (cols - 1)) / cols;
                  return Wrap(
                    spacing: Space.md,
                    runSpacing: Space.md,
                    children: [
                      for (final (i, c) in ProviderCategory.all.indexed)
                        SizedBox(
                            width: width,
                            child: PopIn(delay: 3 + i, child: CategoryTile(category: c, onTap: () => openCategory(c)))),
                    ],
                  );
                },
              ),
              if (!visitor) ...[
                SectionHeader(title: 'My pets', action: 'Manage', onAction: () => context.push(Routes.myPets)),
                HomePetsRow(pets: pets),
                const SizedBox(height: Space.lg),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      LinkRow(
                        icon: PhosphorIconsRegular.calendarBlank,
                        label: 'Bookings',
                        detail: upcoming.isNotEmpty ? '${upcoming.length} upcoming' : 'Past and upcoming visits',
                        onTap: () => context.go(Routes.ownerBookings),
                      ),
                      const Divider(height: 1),
                      LinkRow(
                        icon: PhosphorIconsRegular.chatCircle,
                        label: 'Messages',
                        detail: 'Chat with your providers',
                        onTap: () => context.push(Routes.ownerMessages),
                      ),
                      const Divider(height: 1),
                      LinkRow(
                        icon: PhosphorIconsRegular.syringe,
                        label: 'Vets and vaccines',
                        detail: 'Find a verified vet',
                        onTap: () => openCategory(ProviderCategory.vet),
                      ),
                    ],
                  ),
                ),
              ],
              SectionHeader(
                // Only sorted by distance once the location is known.
                title: me != null ? 'Nearby providers' : 'Verified providers',
                action: 'See all',
                onAction: () => context.go(Routes.ownerExplore),
              ),
              AsyncView(
                value: providers,
                loading: const ProvidersLoading(),
                onRetry: () => ref.invalidate(verifiedProvidersProvider),
                builder: (list) {
                  if (list.isEmpty) {
                    return const EmptyState(
                      icon: PhosphorIconsRegular.storefront,
                      title: 'No providers yet',
                      message: 'Verified providers will show up here.',
                    );
                  }
                  final sorted = [...list];
                  if (me != null) {
                    sorted.sort((a, b) => (distanceTo(me, a) ?? 1e9).compareTo(distanceTo(me, b) ?? 1e9));
                  }
                  return LayoutBuilder(
                    builder: (context, box) {
                      final cols = box.maxWidth < 680 ? 1 : 2;
                      final width = (box.maxWidth - Space.md * (cols - 1)) / cols;
                      return Wrap(
                        spacing: Space.md,
                        runSpacing: Space.md,
                        children: [
                          for (final p in sorted.take(5))
                            SizedBox(
                              width: width,
                              child: ProviderCard(
                                provider: p,
                                compact: true,
                                distanceMeters: distanceTo(me, p),
                                onView: () => context.push(Routes.providerProfile(p.id)),
                              ),
                            ),
                        ],
                      );
                    },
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

/// The soonest visit from today on, or null.
Booking? _nextVisit(List<Booking> upcoming) {
  final today = Fmt.day(DateTime.now());
  final list = upcoming.where((b) => !Fmt.day(b.date).isBefore(today)).toList()
    ..sort((a, b) {
      final byDay = Fmt.day(a.date).compareTo(Fmt.day(b.date));
      return byDay != 0 ? byDay : (Fmt.parseTime(a.time) ?? 0).compareTo(Fmt.parseTime(b.time) ?? 0);
    });
  return list.firstOrNull;
}

class _VisitorHeader extends StatelessWidget {
  const _VisitorHeader();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Align(alignment: Alignment.centerLeft, child: AppLogo(size: 32, showName: true, nameSize: 18)),
              ),
              OutlinedButton(onPressed: () => context.push(Routes.login), child: const Text('Log in')),
            ],
          ),
          const SizedBox(height: Space.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text('Care for your pet,\nclose to home', style: Theme.of(context).textTheme.headlineLarge),
              ),
              const Pop(delay: 4, child: DoodleMark(Doodle.heart, size: 26, turn: 0.25)),
            ],
          ),
          const SizedBox(height: Space.md),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Pop(delay: 6, child: DoodleMark(Doodle.star, size: 20, color: AppColors.rating, turn: -0.2)),
              Flexible(child: PetFriends(height: 92)),
              Pop(delay: 8, child: DoodleMark(Doodle.bone, size: 26, color: AppColors.accent, turn: -0.5)),
            ],
          ),
        ],
      );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.firstName,
    required this.name,
    required this.photoUrl,
    required this.subtitle,
  });

  final String firstName;
  final String name;
  final String? photoUrl;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    // Shrinks on narrow phones, so the name is not cut off.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(firstName.isEmpty ? 'Hello' : 'Hello, $firstName',
                          maxLines: 1, style: text.headlineMedium),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  const Pop(delay: 4, child: DoodleMark(Doodle.paw, turn: 0.3)),
                ],
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
            ],
          ),
        ),
        const SizedBox(width: Space.sm),
        const NotificationBell(),
        const SizedBox(width: Space.sm),
        Semantics(
          button: true,
          label: 'Your profile',
          container: true,
          onTap: () => context.go(Routes.ownerProfile),
          excludeSemantics: true,
          child: Bounce(
            onTap: () => context.go(Routes.ownerProfile),
            child: LogoBadge(url: photoUrl, name: name, size: 44),
          ),
        ),
      ],
    );
  }
}
