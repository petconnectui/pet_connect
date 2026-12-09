import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/colors.dart';
import '../../core/widgets/common.dart';
import '../../models/pet.dart';
import '../../services/providers.dart';
import 'pet_form_sheet.dart';

/// My pets: list, add, edit, delete.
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
    if (ok == true && context.mounted) {
      await runWithSnack(ref, context, () => ref.read(databaseServiceProvider).deletePet(pet.id),
          success: '${pet.name} removed');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pets = ref.watch(myPetsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My pets')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => showPetForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add pet'),
      ),
      body: AsyncView(
        value: pets,
        builder: (list) => list.isEmpty
            ? const EmptyState(
                icon: Icons.pets,
                title: 'No pets yet',
                message: 'Add your pet so you can book services for them.',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final p = list[i];
                  return AppCard(
                    onTap: () => showPetForm(context, pet: p),
                    child: Row(
                      children: [
                        PhotoTile(url: p.photoUrl, size: 56, seed: p.name.length),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              if (p.subtitle.isNotEmpty)
                                Text(p.subtitle, style: const TextStyle(color: AppColors.textMuted)),
                              if (p.notes != null)
                                Text(p.notes!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                          onPressed: () => _delete(context, ref, p),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
