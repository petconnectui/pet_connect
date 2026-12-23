import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_photos.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../models/pet.dart';
import '../../models/provider_profile.dart';
import 'visit_answer.dart';

// The cards, tiles and rows of the pet owner home page.

class HomeSearchBox extends StatelessWidget {
  const HomeSearchBox({super.key});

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
class PromoCard extends StatelessWidget {
  const PromoCard({super.key, required this.title, required this.body, required this.action, required this.onTap});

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
class NextVisitCard extends StatelessWidget {
  const NextVisitCard({super.key, required this.booking, required this.total});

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
class HomePetsRow extends StatelessWidget {
  const HomePetsRow({super.key, required this.pets});

  final AsyncValue<List<Pet>> pets;

  @override
  Widget build(BuildContext context) {
    final list = pets.valueOrNull ?? const <Pet>[];
    void open() => context.push(Routes.myPets);

    if (list.isEmpty) {
      return AppCard(
        padding: EdgeInsets.zero,
        child: LinkRow(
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
class ProvidersLoading extends StatelessWidget {
  const ProvidersLoading({super.key});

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

class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.icon, required this.label, required this.detail, required this.onTap});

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
class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, required this.onTap});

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
