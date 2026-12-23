import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/device_prefs.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/expandable_text.dart';
import '../../core/widgets/location_widgets.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/pet_service.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import '../auth/account_prompt.dart';
import 'open_provider_chat.dart';
import 'owner_state.dart';
import 'service_option.dart';

class ProviderProfileScreen extends ConsumerStatefulWidget {
  const ProviderProfileScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends ConsumerState<ProviderProfileScreen> {
  PetService? _selected;
  bool _openingChat = false;

  Future<void> _chat(ProviderProfile p) async {
    if (!ref.read(signedInProvider)) {
      return showAccountPrompt(context,
          title: 'Message ${p.businessName}', message: 'Create a free account so they can answer you.');
    }
    setState(() => _openingChat = true);
    await openProviderChat(context, ref, providerId: p.id, providerName: p.businessName);
    if (mounted) setState(() => _openingChat = false);
  }

  void _book(ProviderProfile p, PetService service) {
    final draft = ref.read(bookingDraftProvider);
    ref.read(bookingDraftProvider.notifier).state = BookingDraft(
      provider: p,
      service: service,
      pet: draft.pet,
    );
    context.push(Routes.bookService(p.id));
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id ?? '';
    final provider = ref.watch(providerByIdProvider(id));
    final services = ref.watch(activeServicesProvider(id));
    final me = ref.watch(myLocationProvider).valueOrNull;
    final favourite = ref.watch(favouritesProvider).contains(id);

    return Scaffold(
      body: AsyncView(
        value: provider,
        onRetry: () => ref.invalidate(providerByIdProvider(id)),
        builder: (p) {
          if (p == null) {
            return SafeArea(
              child: EmptyState(
                icon: PhosphorIconsRegular.storefront,
                title: 'Provider not found',
                action: OutlinedButton(
                  onPressed: () => context.canPop() ? context.pop() : context.go(Routes.ownerExplore),
                  child: const Text('Go back'),
                ),
              ),
            );
          }
          final list = services.valueOrNull ?? const <PetService>[];
          final selected = _selected ?? (list.where((s) => s.popular).firstOrNull ?? list.firstOrNull);
          final distance = distanceTo(me, p);
          final text = Theme.of(context).textTheme;

          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    // White circles keep the buttons readable on any photo.
                    IconButtonTheme(
                      data: IconButtonThemeData(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.94),
                          foregroundColor: AppColors.text,
                        ),
                      ),
                      child: SliverAppBar(
                        expandedHeight: 230,
                        pinned: true,
                        backgroundColor: AppColors.background,
                        foregroundColor: AppColors.text,
                        iconTheme: const IconThemeData(color: AppColors.text, size: 22),
                        actions: [
                          IconButton(
                            tooltip: favourite ? 'Remove favourite' : 'Favourite',
                            onPressed: () {
                              tapFeedback();
                              ref.read(favouritesProvider.notifier).toggle(id);
                            },
                            icon: Pop(
                                key: ValueKey(favourite),
                                from: 0.5,
                                child: Icon(favourite ? PhosphorIconsFill.heart : PhosphorIconsRegular.heart,
                                    color: favourite ? AppColors.danger : AppColors.text)),
                          ),
                          const SizedBox(width: Space.sm),
                        ],
                        flexibleSpace: FlexibleSpaceBar(
                          background: CoverBanner(url: p.bannerUrl, height: 240, category: p.category),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(Space.screen, Space.screen, Space.screen, Space.xxl),
                      sliver: SliverList.list(
                        children: [
                          Row(
                            children: [
                              LogoBadge(
                                url: p.avatarUrl,
                                name: p.businessName,
                                size: 72,
                                color: AppColors.category(p.category).bg,
                              ),
                              const SizedBox(width: Space.lg),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text.rich(
                                      TextSpan(children: [
                                        TextSpan(text: p.businessName),
                                        if (p.isVerified)
                                          const WidgetSpan(
                                            alignment: PlaceholderAlignment.middle,
                                            child: Padding(
                                              padding: EdgeInsets.only(left: 6),
                                              child: Tooltip(
                                                message: 'Verified by PetConnect',
                                                child: Icon(PhosphorIconsFill.sealCheck,
                                                    semanticLabel: 'Verified', color: AppColors.primaryText, size: 20),
                                              ),
                                            ),
                                          ),
                                      ]),
                                      style: text.titleLarge,
                                    ),
                                    const SizedBox(height: Space.xs),
                                    RatingLine(rating: p.rating, count: p.reviewCount, distanceMeters: distance),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: Space.lg),
                          Wrap(
                            spacing: Space.sm,
                            runSpacing: Space.sm,
                            children: [
                              _CategoryChip(category: p.category),
                              for (final t in p.specialistFor)
                                StatusChip(
                                    label: '${t.single} specialist',
                                    color: AppColors.accent,
                                    background: AppColors.accentLight),
                              p.acceptingBookings
                                  ? StatusChip.success('Taking bookings')
                                  : StatusChip.danger('Not taking bookings'),
                            ],
                          ),
                          if (p.description.isNotEmpty) ...[
                            const SizedBox(height: Space.lg),
                            ExpandableText(p.description, lines: 3, style: text.bodyLarge),
                          ],
                          if (p.petTypes.isNotEmpty) ...[
                            const SizedBox(height: Space.md),
                            Text('Cares for ${p.petTypes.map((t) => t.label.toLowerCase()).join(', ')}',
                                style: const TextStyle(color: AppColors.textMuted)),
                          ],
                          const SizedBox(height: Space.lg),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _openingChat ? null : () => _chat(p),
                                  icon: const Icon(PhosphorIconsRegular.chatCircle, size: 20),
                                  label: const FitLabel('Message'),
                                ),
                              ),
                              if (p.phone.isNotEmpty) ...[
                                const SizedBox(width: Space.md),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => launchUrl(Uri(scheme: 'tel', path: p.phone.replaceAll(' ', ''))),
                                    icon: const Icon(PhosphorIconsRegular.phone, size: 20),
                                    label: const FitLabel('Call'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (p.gallery.isNotEmpty) ...[
                            const SectionHeader(title: 'Photos'),
                            GalleryStrip(urls: p.gallery),
                          ],
                          const SectionHeader(title: 'Services'),
                          if (services.isLoading)
                            const Padding(padding: EdgeInsets.all(Space.xl), child: LoadingView())
                          else if (services.hasError)
                            Row(
                              children: [
                                const Expanded(
                                  child: Text('Could not load the services.',
                                      style: TextStyle(color: AppColors.textMuted)),
                                ),
                                TextButton(
                                  onPressed: () => ref.invalidate(activeServicesProvider(id)),
                                  child: const Text('Try again'),
                                ),
                              ],
                            )
                          else if (list.isEmpty)
                            const Text('No services listed yet.', style: TextStyle(color: AppColors.textMuted))
                          else
                            for (final s in list)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: ServiceOption(
                                  service: s,
                                  selected: selected?.id == s.id,
                                  onTap: () => setState(() => _selected = s),
                                ),
                              ),
                          const SectionHeader(title: 'Location'),
                          _LocationCard(provider: p, distance: distance),
                          const SectionHeader(title: 'Details'),
                          AppCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                _DetailRow(icon: PhosphorIconsRegular.clock, text: p.hours),
                                if (p.phone.isNotEmpty) ...[
                                  const Divider(height: 1),
                                  _DetailRow(icon: PhosphorIconsRegular.phone, text: p.phone),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TotalBar(
                caption: selected == null ? 'Total' : selected.name,
                total: selected == null ? '-' : Fmt.tk(selected.price),
                button: ElevatedButton(
                  onPressed: selected == null || !p.acceptingBookings ? null : () => _book(p, selected),
                  child: const FitLabel('Book service'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.category(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(Radii.pill)),
      child: Text(ProviderCategory.label(category),
          style: TextStyle(color: c.fg, fontWeight: FontWeight.w700, fontSize: 12, height: 1.2)),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.provider, required this.distance});

  final ProviderProfile provider;
  final double? distance;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    void openMap() => context.push(Routes.mapOf(p.id));
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          if (p.hasLocation)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.lg)),
              child: MapPreview(point: p.point, category: p.category, onTap: openMap),
            ),
          Padding(
            padding: const EdgeInsets.all(Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(PhosphorIconsRegular.mapPin, size: 20, color: AppColors.primaryText),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.address.isEmpty ? 'Address not added' : p.address,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          if (distance != null || !p.hasLocation)
                            Text(
                              p.hasLocation
                                  ? '${Fmt.km(distance!)} from you, in a straight line'
                                  : 'Not on the map yet',
                              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (p.hasDirections) ...[
                  const SizedBox(height: Space.md),
                  Row(
                    children: [
                      if (p.hasLocation) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: openMap,
                            icon: const Icon(PhosphorIconsRegular.mapTrifold, size: 18),
                            label: const FitLabel('Open map'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => openDirections(context, p),
                          icon: const Icon(PhosphorIconsRegular.navigationArrow, size: 18),
                          label: const FitLabel('Directions'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.sm, Space.sm),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primaryText),
              const SizedBox(width: Space.md),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
            ],
          ),
        ),
      );
}
