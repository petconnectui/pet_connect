import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/pet_service.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'owner_state.dart';
import 'service_option.dart';

/// Screen 08: Provider profile (owner view).
class ProviderProfileScreen extends ConsumerStatefulWidget {
  const ProviderProfileScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends ConsumerState<ProviderProfileScreen> {
  PetService? _selected;
  bool _favourite = false;
  bool _openingChat = false;

  Future<void> _chat(ProviderProfile p) async {
    final user = ref.read(appUserProvider).valueOrNull;
    if (user == null) return;
    setState(() => _openingChat = true);
    await runWithSnack(ref, context, () async {
      final chat = await ref.read(databaseServiceProvider).openChat(
            ownerId: user.id,
            ownerName: user.name,
            providerId: p.id,
            providerName: p.businessName,
          );
      if (mounted) context.push(Routes.chat(chat.id));
    });
    if (mounted) setState(() => _openingChat = false);
  }

  void _book(ProviderProfile p, PetService service) {
    final draft = ref.read(bookingDraftProvider);
    ref.read(bookingDraftProvider.notifier).state = BookingDraft(
      provider: p,
      service: service,
      pet: draft.pet,
    );
    context.push(Routes.chooseService(p.id));
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id ?? '';
    final provider = ref.watch(providerByIdProvider(id));
    final services = ref.watch(activeServicesProvider(id));
    final me = ref.watch(myLocationProvider).valueOrNull;

    return Scaffold(
      body: AsyncView(
        value: provider,
        builder: (p) {
          if (p == null) {
            return const EmptyState(icon: Icons.storefront_outlined, title: 'Provider not found');
          }
          final list = services.valueOrNull ?? const <PetService>[];
          final selected = _selected ?? (list.where((s) => s.popular).firstOrNull ?? list.firstOrNull);
          final distance = distanceTo(me, p);

          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      expandedHeight: 210,
                      pinned: true,
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      actions: [
                        IconButton(
                          tooltip: 'Message',
                          onPressed: _openingChat ? null : () => _chat(p),
                          icon: const Icon(Icons.chat_bubble_outline),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _favourite = !_favourite),
                          icon: Icon(_favourite ? Icons.favorite : Icons.favorite_border,
                              color: _favourite ? AppColors.accent : Colors.white),
                        ),
                      ],
                      flexibleSpace: FlexibleSpaceBar(
                        background: p.photoUrl != null
                            ? Image.network(p.photoUrl!, fit: BoxFit.cover)
                            : Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0xFF1F7A72), AppColors.primary],
                                  ),
                                ),
                                child: const Icon(Icons.pets, size: 96, color: Colors.white),
                              ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                      sliver: SliverList.list(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(p.businessName,
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                              ),
                              if (p.isVerified)
                                const Icon(Icons.verified_user, color: AppColors.primary),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF5A623)),
                              const SizedBox(width: 4),
                              Text(
                                [
                                  p.rating.toStringAsFixed(1),
                                  '(${p.reviewCount} reviews)',
                                  if (distance != null) Fmt.km(distance),
                                ].join('  ·  '),
                                style: const TextStyle(color: AppColors.textMuted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: p.acceptingBookings
                                ? StatusChip.success('Open today ${p.hours}')
                                : StatusChip.danger('Not taking bookings'),
                          ),
                          if (p.description.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(p.description, style: const TextStyle(color: AppColors.textMuted)),
                          ],
                          const SectionHeader(title: 'Services'),
                          if (services.isLoading)
                            const Center(child: CircularProgressIndicator())
                          else if (list.isEmpty)
                            const Text('No services listed yet.',
                                style: TextStyle(color: AppColors.textMuted))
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
                          AppCard(
                            child: Row(
                              children: [
                                const Icon(Icons.location_on_outlined, color: AppColors.primary),
                                const SizedBox(width: 10),
                                Expanded(child: Text(p.address.isEmpty ? 'Address not added' : p.address)),
                                if (p.hasLocation)
                                  IconButton(
                                    icon: const Icon(Icons.map_outlined),
                                    onPressed: () => context.push(Routes.nearbyMap),
                                  ),
                              ],
                            ),
                          ),
                          if (p.phone.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            AppCard(
                              child: Row(
                                children: [
                                  const Icon(Icons.phone_outlined, color: AppColors.primary),
                                  const SizedBox(width: 10),
                                  Text(p.phone),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TotalBar(
                caption: 'Total',
                total: selected == null ? '-' : Fmt.tk(selected.price),
                button: ElevatedButton(
                  onPressed: selected == null || !p.acceptingBookings ? null : () => _book(p, selected),
                  child: const Text('Book service'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
