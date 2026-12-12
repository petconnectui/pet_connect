import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/playful.dart';
import '../../models/pet.dart';
import '../../services/providers.dart';
import 'pet_form_sheet.dart';

class MyPetsScreen extends ConsumerWidget {
  const MyPetsScreen({super.key, this.id});

  final String? id;

  Future<void> _delete(BuildContext context, WidgetRef ref, Pet pet) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Remove ${pet.name}?'),
        content: const Text('Past bookings keep the pet name.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final removed = await runWithSnack(ref, context, () => ref.read(databaseServiceProvider).deletePet(pet.id),
        success: '${pet.name} removed');
    // Live updates do not always report deletions, so load the list again.
    if (removed) ref.invalidate(myPetsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pets = ref.watch(myPetsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My pets')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: () => showPetForm(context),
        icon: const Icon(PhosphorIconsRegular.plus),
        label: const Text('Add pet'),
      ),
      body: AsyncView(
        value: pets,
        onRetry: () => ref.invalidate(myPetsProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState(
                icon: PhosphorIconsRegular.pawPrint,
                title: 'No pets yet',
                message: 'Add your pet so you can book services for them.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, 100),
                children: [
                  ColumnsWrap(
                    minWidth: 300,
                    children: [
                      for (final p in list) _PetCard(pet: p, onDelete: () => _delete(context, ref, p)),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _PetCard extends StatelessWidget {
  const _PetCard({required this.pet, required this.onDelete});

  final Pet pet;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = pet;
    return AppCard(
      onTap: () => showPetForm(context, pet: p),
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.xs, Space.lg),
      child: Row(
        children: [
          LogoBadge(url: p.photoUrl, name: p.name, size: 64, color: AppColors.blush),
          const SizedBox(width: Space.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: Theme.of(context).textTheme.titleMedium),
                if (p.subtitle.isNotEmpty) Text(p.subtitle, style: const TextStyle(color: AppColors.textMuted)),
                if (p.notes != null && p.notes!.isNotEmpty)
                  Text(p.notes!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove ${p.name}',
            icon: const Icon(PhosphorIconsRegular.trash, size: 20, color: AppColors.danger),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
