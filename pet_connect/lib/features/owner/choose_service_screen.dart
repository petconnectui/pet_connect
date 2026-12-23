import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/playful.dart';
import '../../models/pet.dart';
import '../../services/providers.dart';
import 'owner_state.dart';
import 'pet_form_sheet.dart';
import 'service_option.dart';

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
    final visitor = !ref.watch(signedInProvider);
    final notifier = ref.read(bookingDraftProvider.notifier);

    // Default to the first pet if none picked yet.
    final pet = draft.pet ?? pets.firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose service')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const StepProgress(step: 1, of: 3, label: 'Service'),
          const SizedBox(height: Space.lg),
          if (provider != null) ...[
            Row(
              children: [
                LogoBadge(
                  url: provider.avatarUrl,
                  name: provider.businessName,
                  size: 52,
                  color: AppColors.category(provider.category).bg,
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(provider.businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      RatingLine(rating: provider.rating, count: provider.reviewCount),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.lg),
          ],
          if (!visitor)
            AppCard(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.sm, Space.md),
              child: Row(
                children: [
                  const Icon(PhosphorIconsRegular.pawPrint, color: AppColors.primaryText, size: 22),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Booking for', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                        Text(pet?.label ?? 'No pet added yet',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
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
          const SectionHeader(title: 'Available services'),
          AsyncView(
            value: services,
            onRetry: () => ref.invalidate(activeServicesProvider(providerId)),
            builder: (list) => list.isEmpty
                ? const Text('No services listed yet.', style: TextStyle(color: AppColors.textMuted))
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
        caption: draft.service == null ? 'Total' : draft.service!.name,
        total: draft.service == null ? '-' : Fmt.tk(draft.service!.price),
        button: ElevatedButton(
          onPressed: draft.service == null || provider == null
              ? null
              : () async {
                  // Visitors add their pet after creating an account.
                  var chosen = pet;
                  if (!visitor) {
                    chosen ??= await showPetForm(context);
                    if (chosen == null) return;
                  }
                  notifier.state = ref.read(bookingDraftProvider).copyWith(provider: provider, pet: chosen);
                  if (context.mounted) context.push(Routes.bookService(providerId));
                },
          child: const FitLabel('Continue'),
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
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select pet', style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 12),
            for (final p in pets)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: LogoBadge(url: p.photoUrl, name: p.name, size: 48, color: AppColors.blush),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: p.subtitle.isEmpty ? null : Text(p.subtitle),
                onTap: () => Navigator.of(sheetContext).pop(p),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryLight,
                child: Icon(PhosphorIconsRegular.plus, color: AppColors.primaryText),
              ),
              title: Text(pets.isEmpty ? 'Add a pet' : 'Add another pet',
                  style: const TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w600)),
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
