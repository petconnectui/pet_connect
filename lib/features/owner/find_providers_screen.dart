import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/provider_card.dart';
import '../../models/provider_profile.dart';
import 'owner_state.dart';

/// Screen 07: Find pet care (Explore tab).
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
    final me = ref.watch(myLocationProvider).valueOrNull;
    final notifier = ref.read(providerFilterProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Find pet care'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Filters',
            icon: Badge(
              isLabelVisible: !filter.isDefault,
              backgroundColor: AppColors.accent,
              smallSize: 8,
              child: const Icon(Icons.tune),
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
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _search.clear();
                          notifier.state = filter.copyWith(search: '');
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final (label, value) in _chips)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: PillChip(
                      label: label,
                      selected: filter.category == value,
                      onTap: () => notifier.state = filter.copyWith(category: () => value),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Available providers',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                TextButton.icon(
                  onPressed: () => context.push(Routes.nearbyMap),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Map view'),
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView(
              value: results,
              builder: (list) => list.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      title: 'No providers found',
                      message: 'Try another search or clear the filters.',
                      action: OutlinedButton(
                        onPressed: () {
                          _search.clear();
                          notifier.state = const ProviderFilter();
                        },
                        child: const Text('Clear filters'),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => ProviderCard(
                        provider: list[i],
                        distanceMeters: distanceTo(me, list[i]),
                        onView: () => context.push(Routes.providerProfile(list[i].id)),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
