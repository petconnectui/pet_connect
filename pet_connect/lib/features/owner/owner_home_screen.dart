import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_photos.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/notification_bell.dart';
import '../../core/widgets/pet_type_widgets.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/provider_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../models/pet.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'owner_state.dart';
import 'visit_answer.dart';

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
              const _SearchBox(),
              if (!visitor) const SizedBox(height: Space.lg),
              if (visitor)
                const SizedBox.shrink()
              else if (next != null)
                PopIn(delay: 1, child: _NextVisitCard(booking: next, total: upcoming.length))
              else
                _PromoCard(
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
                            child:
                                PopIn(delay: 3 + i, child: _CategoryTile(category: c, onTap: () => openCategory(c)))),
                    ],
                  );
                },
              ),
              if (!visitor) ...[
                SectionHeader(title: 'My pets', action: 'Manage', onAction: () => context.push(Routes.myPets)),
                _PetsRow(pets: pets),
                const SizedBox(height: Space.lg),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _LinkRow(
                        icon: PhosphorIconsRegular.calendarBlank,
                        label: 'Bookings',
                        detail: upcoming.isNotEmpty ? '${upcoming.length} upcoming' : 'Past and upcoming visits',
                        onTap: () => context.go(Routes.ownerBookings),
                      ),
                      const Divider(height: 1),
                      _LinkRow(
                        icon: PhosphorIconsRegular.chatCircle,
                        label: 'Messages',
                        detail: 'Chat with your providers',
                        onTap: () => context.push(Routes.ownerMessages),
                      ),
                      const Divider(height: 1),
                      _LinkRow(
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
                loading: const _ProvidersLoading(),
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

class _SearchBox extends StatelessWidget {
  const _SearchBox();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Search providers',
      container: true,
      onTap: () => context.push(Routes.ownerSearch),
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          side: const BorderSide(color: AppColors.borderStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(Routes.ownerSearch),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: Space.lg, vertical: 15),
            child: Row(
              children: [
                Icon(PhosphorIconsRegular.magnifyingGlass, size: 20, color: AppColors.textMuted),
                SizedBox(width: Space.md),
                Expanded(
                  child: Text('Search providers by name',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, color: AppColors.textSubtle)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lavender banner with a photo on the right. Grows with its text.
/// Your own picture (optional): assets/images/home_banner.png
class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.title, required this.body, required this.action, required this.onTap});

  final String title;
  final String body;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.lavender,
      borderRadius: BorderRadius.circular(Radii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, box) {
            final photo = (box.maxWidth * 0.4).clamp(110.0, 260.0);
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: photo,
                  child: const AppAsset(
                    'home_banner.png',
                    fit: BoxFit.cover,
                    fallback: StockPhoto(AppPhotos.goldenRetriever),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 172),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(Space.screen, Space.screen, photo + Space.lg, Space.screen),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: text.titleLarge),
                        const SizedBox(height: Space.xs),
                        Text(body, style: text.bodyMedium),
                        const SizedBox(height: Space.md),
                        _CardAction(action),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Pill drawn inside a card that is itself the button.
class _CardAction extends StatelessWidget {
  const _CardAction(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(Radii.pill)),
        child: Text(label,
            style: const TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w700, fontSize: 14, height: 1.2)),
      );
}

/// The next real booking: date, service, provider, pet and status.
class _NextVisitCard extends StatelessWidget {
  const _NextVisitCard({required this.booking, required this.total});

  final Booking booking;
  final int total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final b = booking;
    return Material(
      color: AppColors.lavender,
      borderRadius: BorderRadius.circular(Radii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(Routes.ownerBookings),
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const DoodleMark(Doodle.heart, size: 18, color: AppColors.accent, turn: -0.2),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text('Next visit', style: text.titleMedium),
                  ),
                  StatusChip.booking(b.status),
                ],
              ),
              const SizedBox(height: Space.md),
              Row(
                children: [
                  DateBlock(date: b.date, color: AppColors.surface),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.serviceName, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleMedium),
                        Text(b.providerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
                        Text(
                            [b.isToday ? 'Today' : Fmt.weekday(b.date), b.time, if (b.petName.isNotEmpty) b.petName]
                                .join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.lg),
              VisitAnswer(booking: b),
              const SizedBox(height: Space.lg),
              _CardAction(total > 1 ? 'View all $total bookings' : 'View booking'),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pets scroll sideways; the last tile opens My pets to add one.
class _PetsRow extends StatelessWidget {
  const _PetsRow({required this.pets});

  final AsyncValue<List<Pet>> pets;

  @override
  Widget build(BuildContext context) {
    final list = pets.valueOrNull ?? const <Pet>[];
    void open() => context.push(Routes.myPets);

    if (list.isEmpty) {
      return AppCard(
        padding: EdgeInsets.zero,
        child: _LinkRow(
          icon: PhosphorIconsRegular.pawPrint,
          label: pets.isLoading
              ? 'Loading your pets'
              : pets.hasError
                  ? 'Could not load your pets'
                  : 'Add your first pet',
          detail: pets.isLoading
              ? 'One moment'
              : pets.hasError
                  ? 'Open My pets to try again'
                  : 'It makes booking faster',
          onTap: open,
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final p in list)
            _PetItem(
              label: p.name,
              onTap: open,
              child: LogoBadge(url: p.photoUrl, name: p.name, size: 64, color: AppColors.blush),
            ),
          _PetItem(
            label: 'Add pet',
            onTap: open,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface,
                border: Border.all(color: AppColors.borderStrong),
              ),
              child: const Icon(PhosphorIconsRegular.plus, color: AppColors.primaryText, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _PetItem extends StatelessWidget {
  const _PetItem({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        container: true,
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: onTap,
          child: SizedBox(
            width: 84,
            child: Column(
              children: [
                child,
                const SizedBox(height: 6),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
      );
}

/// Grey shapes while providers load.
class _ProvidersLoading extends StatelessWidget {
  const _ProvidersLoading();

  static Widget _bar(double width) => Container(
        width: width,
        height: 12,
        decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(6)),
      );

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading providers',
        child: Column(
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: AppCard(
                  padding: const EdgeInsets.all(Space.md),
                  child: Row(
                    children: [
                      const CircleAvatar(radius: 26, backgroundColor: AppColors.surfaceMuted),
                      const SizedBox(width: Space.md),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [_bar(140), const SizedBox(height: Space.sm), _bar(96)],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.label, required this.detail, required this.onTap});

  final IconData icon;
  final String label;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: IconTile(icon, size: 42),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(detail),
      trailing: const Icon(PhosphorIconsRegular.caretRight, size: 16, color: AppColors.textSubtle),
    );
  }
}

/// Photo tile for one kind of service.
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final String category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.category(category);
    return Press(
        child: Material(
      color: tint.bg,
      borderRadius: BorderRadius.circular(Radii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            AspectRatio(aspectRatio: 1.7, child: StockPhoto(AppPhotos.category(category))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    // Shrinks on narrow phones with large text: the word must stay whole.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(ProviderCategory.label(category),
                          maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                  ),
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: Colors.white,
                    child: Icon(PhosphorIconsBold.arrowRight, size: 13, color: tint.fg),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ));
  }
}
