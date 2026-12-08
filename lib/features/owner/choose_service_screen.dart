import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../models/pet.dart';
import '../../services/providers.dart';
import 'owner_state.dart';
import 'pet_form_sheet.dart';
import 'service_option.dart';

/// Screen 11: Choose service. [id] = provider id.
class ChooseServiceScreen extends ConsumerWidget {
  const ChooseServiceScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final providerId = id ?? '';
    final provider = ref.watch(providerByIdProvider(providerId)).valueOrNull;
    final services = ref.watch(activeServicesProvider(providerId));
    final pets = ref.watch(myPetsProvider).valueOrNull ?? const <Pet>[];
    final draft = ref.watch(bookingDraftProvider);
    final notifier = ref.read(bookingDraftProvider.notifier);

    // Default to the first pet if none picked yet.
    final pet = draft.pet ?? pets.firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose service')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Booking for', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 2),
                      Text(pet?.label ?? 'No pet added yet',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await pickPet(context, pets);
                    if (picked != null) notifier.state = draft.copyWith(pet: picked);
                  },
                  child: Text(pet == null ? 'Add pet' : 'Change'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (provider != null)
            Row(
              children: [
                PhotoTile(url: provider.photoUrl, size: 48, seed: provider.businessName.length),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(provider.businessName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF5A623)),
                        Text(' ${provider.rating.toStringAsFixed(1)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          const SectionHeader(title: 'Available services'),
          AsyncView(
            value: services,
            builder: (list) => list.isEmpty
                ? const Text('No services available.')
                : Column(
                    children: [
                      for (final s in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ServiceOption(
                            service: s,
                            selected: draft.service?.id == s.id,
                            onTap: () => notifier.state = draft.copyWith(service: s),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
      bottomNavigationBar: TotalBar(
        caption: draft.service == null ? 'Total' : 'Total  ·  ${draft.service!.name}',
        total: draft.service == null ? '-' : Fmt.tk(draft.service!.price),
        button: ElevatedButton(
          onPressed: draft.service == null || provider == null
              ? null
              : () async {
                  var chosen = pet;
                  chosen ??= await showPetForm(context);
                  if (chosen == null) return;
                  notifier.state = ref.read(bookingDraftProvider).copyWith(provider: provider, pet: chosen);
                  if (context.mounted) context.push(Routes.bookService(providerId));
                },
          child: const Text('Continue'),
        ),
      ),
    );
  }
}

/// Bottom sheet listing the owner's pets plus "Add another pet".
Future<Pet?> pickPet(BuildContext context, List<Pet> pets) {
  return showModalBottomSheet<Pet>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select pet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            for (final p in pets)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PhotoTile(url: p.photoUrl, size: 44, seed: p.name.length),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(p.subtitle),
                onTap: () => Navigator.of(sheetContext).pop(p),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryLight,
                child: Icon(Icons.add, color: AppColors.primary),
              ),
              title: const Text('Add another pet', style: TextStyle(color: AppColors.primary)),
              onTap: () async {
                final added = await showPetForm(sheetContext);
                if (sheetContext.mounted) Navigator.of(sheetContext).pop(added);
              },
            ),
          ],
        ),
      ),
    ),
  );
}
