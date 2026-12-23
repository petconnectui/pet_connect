import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/location_widgets.dart';
import '../../core/widgets/pet_type_widgets.dart';
import '../../models/pet_type.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

/// Filters. Edits a local copy; "Show N results" saves it.
class FiltersScreen extends ConsumerStatefulWidget {
  const FiltersScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends ConsumerState<FiltersScreen> {
  late ProviderFilter _f = ref.read(providerFilterProvider);

  static const _types = [
    (ProviderCategory.grooming, 'Grooming', PhosphorIconsRegular.scissors),
    (ProviderCategory.vet, 'Vet', PhosphorIconsRegular.firstAidKit),
    (ProviderCategory.sitting, 'Sitting', PhosphorIconsRegular.house),
    (ProviderCategory.daycare, 'Daycare', PhosphorIconsRegular.sun),
    (ProviderCategory.walking, 'Walking', PhosphorIconsRegular.personSimpleWalk),
    (ProviderCategory.training, 'Training', PhosphorIconsRegular.graduationCap),
  ];
  static const _ratings = [(0.0, 'Any'), (3.5, '3.5+'), (4.0, '4.0+'), (4.5, '4.5+')];

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(verifiedProvidersProvider).valueOrNull ?? const [];
    final location = ref.watch(myLocationProvider);
    final me = location.valueOrNull;
    final count = _f.apply(all, me).length;

    final heading = Theme.of(context).textTheme.titleMedium;

    return Scaffold(
      appBar: AppBar(title: const Text('Filters')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Pet', style: heading),
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final type in PetType.values)
                PillChip(
                  label: type.label,
                  icon: petTypeIcon(type),
                  selected: _f.petType == type,
                  onTap: () => setState(() => _f = _f.copyWith(petType: () => _f.petType == type ? null : type)),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_f.petType == null ? 'Specialists only' : '${_f.petType!.single} specialists only',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            value: _f.specialistsOnly,
            onChanged: (v) => setState(() => _f = _f.copyWith(specialistsOnly: v)),
          ),
          const SizedBox(height: Space.md),
          Text('Service type', style: heading),
          const SizedBox(height: Space.md),
          ColumnsWrap(
            minWidth: 130,
            maxColumns: 4,
            children: [
              for (final (value, label, icon) in _types)
                _TypeCard(
                  label: label,
                  icon: icon,
                  selected: _f.category == value,
                  onTap: () => setState(() => _f = _f.copyWith(category: () => _f.category == value ? null : value)),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Text('Distance', style: heading)),
              Text(_f.maxKm >= 25 ? 'Any distance' : 'Within ${_f.maxKm.round()} km',
                  style: const TextStyle(color: AppColors.textMuted)),
            ],
          ),
          Slider(
            value: _f.maxKm,
            min: 1,
            max: 25,
            divisions: 24,
            label: _f.maxKm >= 25 ? 'Any' : '${_f.maxKm.round()} km',
            // Without a location there is nothing to measure from.
            onChanged: me == null ? null : (v) => setState(() => _f = _f.copyWith(maxKm: v)),
          ),
          if (me == null)
            Row(
              children: [
                const Expanded(
                  child: Text('Turn on location to filter by distance.',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ),
                TextButton(
                  onPressed: location.isLoading ? null : () => requestLocation(context, ref),
                  child: Text(location.isLoading ? 'Checking...' : 'Turn on'),
                ),
              ],
            ),
          const SizedBox(height: 20),
          Text('Minimum rating', style: heading),
          const SizedBox(height: 12),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final (value, label) in _ratings)
                PillChip(
                  label: label,
                  selected: _f.minRating == value,
                  onTap: () => setState(() => _f = _f.copyWith(minRating: value)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          AppCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
              title: const Text('Taking bookings', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              subtitle: const Text('Hide providers who have paused bookings'),
              value: _f.availableToday,
              onChanged: (v) => setState(() => _f = _f.copyWith(availableToday: v)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _f = ProviderFilter(search: _f.search)),
                  child: const FitLabel('Clear'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    ref.read(providerFilterProvider.notifier).state = _f;
                    context.pop();
                  },
                  child: FitLabel('Show $count ${count == 1 ? 'result' : 'results'}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({required this.label, required this.icon, required this.selected, required this.onTap});

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onPrimary : AppColors.primaryText;
    return ChoiceTile(
      selected: selected,
      onTap: onTap,
      semanticLabel: label,
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: fg, size: 22),
          const SizedBox(width: Space.sm),
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: selected ? AppColors.onPrimary : AppColors.text, fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
