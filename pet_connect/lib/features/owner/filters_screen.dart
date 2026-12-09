import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../core/widgets/common.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

/// Screen 09: Filters. Edits a local copy; "Show N results" saves it.
class FiltersScreen extends ConsumerStatefulWidget {
  const FiltersScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends ConsumerState<FiltersScreen> {
  late ProviderFilter _f = ref.read(providerFilterProvider);

  static const _types = [
    (ProviderCategory.grooming, 'Grooming', Icons.content_cut),
    (ProviderCategory.vet, 'Vet', Icons.verified_user_outlined),
    (ProviderCategory.sitting, 'Sitting', Icons.pets),
  ];
  static const _ratings = [(0.0, 'Any'), (3.5, '3.5+'), (4.0, '4.0+'), (4.5, '4.5+')];

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(verifiedProvidersProvider).valueOrNull ?? const [];
    final me = ref.watch(myLocationProvider).valueOrNull;
    final count = _f.apply(all, me).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Filters')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Service type', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (value, label, icon) in _types) ...[
                Expanded(
                  child: _TypeCard(
                    label: label,
                    icon: icon,
                    selected: _f.category == value,
                    onTap: () => setState(() =>
                        _f = _f.copyWith(category: () => _f.category == value ? null : value)),
                  ),
                ),
                if (value != ProviderCategory.sitting) const SizedBox(width: 10),
              ],
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text('Distance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              Text(_f.maxKm >= 25 ? 'Any distance' : 'Within ${_f.maxKm.round()} km',
                  style: const TextStyle(color: AppColors.textMuted)),
            ],
          ),
          Slider(
            value: _f.maxKm,
            min: 1,
            max: 25,
            divisions: 24,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() => _f = _f.copyWith(maxKm: v)),
          ),
          if (me == null)
            const Text('Turn on location to filter by distance.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 20),
          const Text('Minimum rating', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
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
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Available today', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Show only providers open now'),
            value: _f.availableToday,
            activeThumbColor: AppColors.primary,
            onChanged: (v) => setState(() => _f = _f.copyWith(availableToday: v)),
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
                  child: const Text('Clear'),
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
                  child: Text('Show $count results'),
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
    final fg = selected ? Colors.white : AppColors.primary;
    return AppCard(
      onTap: onTap,
      color: selected ? AppColors.primary : AppColors.surface,
      borderColor: selected ? AppColors.primary : AppColors.border,
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        children: [
          Icon(icon, color: fg),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: selected ? Colors.white : AppColors.text, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
