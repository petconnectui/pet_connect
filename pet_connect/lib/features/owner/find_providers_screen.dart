import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/location_widgets.dart';
import '../../core/widgets/pet_type_widgets.dart';
import '../../core/widgets/provider_card.dart';
import '../../models/pet_type.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

class FindProvidersScreen extends ConsumerStatefulWidget {
  const FindProvidersScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<FindProvidersScreen> createState() => _FindProvidersScreenState();
}

class _FindProvidersScreenState extends ConsumerState<FindProvidersScreen> {
  late final _search = TextEditingController(text: ref.read(providerFilterProvider).search);

  static const _chips = <(String, String?)>[
    ('All', null),
    ('Grooming', ProviderCategory.grooming),
    ('Vets', ProviderCategory.vet),
    ('Sitting', ProviderCategory.sitting),
    ('Daycare', ProviderCategory.daycare),
    ('Walking', ProviderCategory.walking),
    ('Training', ProviderCategory.training),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(providerFilterProvider);
    final results = ref.watch(filteredProvidersProvider);
    final location = ref.watch(myLocationProvider);
    final me = location.valueOrNull;
    final notifier = ref.read(providerFilterProvider.notifier);
    final count = results.valueOrNull?.length;

    // Home can change the filter while this tab is open: keep the field in step.
    ref.listen(providerFilterProvider, (_, next) {
      if (next.search != _search.text) setState(() => _search.text = next.search);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Find pet care'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Filters',
            icon: Badge(
              isLabelVisible: !filter.isDefault,
              backgroundColor: AppColors.primary,
              smallSize: 9,
              child: const Icon(PhosphorIconsRegular.slidersHorizontal),
            ),
            onPressed: () => context.push(Routes.filters),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              controller: _search,
              onChanged: (v) => notifier.state = filter.copyWith(search: v),
              decoration: InputDecoration(
                hintText: 'Search services or providers',
                prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(PhosphorIconsRegular.x, size: 18),
                        onPressed: () {
                          _search.clear();
                          notifier.state = filter.copyWith(search: '');
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.sm),
              child: Row(
                children: [
                  for (final type in PetType.values)
                    Padding(
                      padding: const EdgeInsets.only(right: Space.sm),
                      child: PillChip(
                        label: type.label,
                        icon: petTypeIcon(type),
                        selected: filter.petType == type,
                        onTap: () =>
                            notifier.state = filter.copyWith(petType: () => filter.petType == type ? null : type),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: Space.sm),
                    child: PillChip(
                      label: 'Favourites',
                      icon: PhosphorIconsRegular.heart,
                      selected: filter.favouritesOnly,
                      onTap: () => notifier.state = filter.copyWith(favouritesOnly: !filter.favouritesOnly),
                    ),
                  ),
                  for (final (label, value) in _chips)
                    Padding(
                      padding: const EdgeInsets.only(right: Space.sm),
                      child: PillChip(
                        label: label,
                        selected: filter.category == value,
                        onTap: () => notifier.state = filter.copyWith(category: () => value),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.md, Space.md, Space.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count == null ? 'Providers' : '$count ${count == 1 ? 'provider' : 'providers'}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (me != null)
                        const Text('Nearest first', style: TextStyle(fontSize: 13, color: AppColors.textMuted))
                      else
                        TextButton.icon(
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          onPressed: location.isLoading ? null : () => requestLocation(context, ref),
                          icon: const Icon(PhosphorIconsRegular.navigationArrow, size: 16),
                          label: Text(location.isLoading ? 'Checking...' : 'Sort by distance'),
                        ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => context.push(Routes.nearbyMap),
                  icon: const Icon(PhosphorIconsRegular.mapTrifold, size: 18),
                  label: const Text('Map view'),
                ),
              ],
            ),
          ),
          if (me == null && !location.isLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.md),
              child: AppCard(
                onTap: () => requestLocation(context, ref),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: const Row(
                  children: [
                    Icon(PhosphorIconsRegular.crosshair, size: 20, color: AppColors.primaryText),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text('Use my location to see the nearest first',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                    Icon(PhosphorIconsRegular.caretRight, size: 18, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          Expanded(
            child: AsyncView(
              value: results,
              onRetry: () => ref.invalidate(verifiedProvidersProvider),
              builder: (list) => list.isEmpty
                  ? EmptyState(
                      icon: filter.favouritesOnly
                          ? PhosphorIconsRegular.heart
                          : PhosphorIconsRegular.magnifyingGlassMinus,
                      title: filter.favouritesOnly ? 'No favourites here' : 'No providers found',
                      message: filter.favouritesOnly
                          ? 'Tap the heart on a provider to keep them in this list.'
                          : 'Try another search or clear the filters.',
                      action: OutlinedButton(
                        onPressed: () {
                          _search.clear();
                          notifier.state = const ProviderFilter();
                        },
                        child: const Text('Clear filters'),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, box) {
                        // Two cards per row on tablets and desktops.
                        final cols = box.maxWidth < 680 ? 1 : 2;
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.xl),
                          itemCount: (list.length / cols).ceil(),
                          separatorBuilder: (_, __) => const SizedBox(height: Space.lg),
                          itemBuilder: (_, row) => Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var c = 0; c < cols; c++) ...[
                                if (c > 0) const SizedBox(width: Space.lg),
                                Expanded(
                                  child: row * cols + c < list.length
                                      ? _card(context, list[row * cols + c], me)
                                      : const SizedBox(),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, ProviderProfile p, Position? me) => ProviderCard(
        provider: p,
        distanceMeters: distanceTo(me, p),
        onView: () => context.push(Routes.providerProfile(p.id)),
      );
}
