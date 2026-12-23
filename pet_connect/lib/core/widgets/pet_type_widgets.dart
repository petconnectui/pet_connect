import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../models/pet_type.dart';
import 'common.dart';
import 'motion.dart';

IconData petTypeIcon(PetType type) => switch (type) {
      PetType.dog => PhosphorIconsRegular.dog,
      PetType.cat => PhosphorIconsRegular.cat,
      PetType.bird => PhosphorIconsRegular.bird,
      PetType.rabbit => PhosphorIconsRegular.rabbit,
      PetType.fish => PhosphorIconsRegular.fish,
      PetType.farm => PhosphorIconsRegular.cow,
      PetType.exotic => PhosphorIconsRegular.pawPrint,
    };

/// A soft colour for each animal.
({Color fg, Color bg}) petTypeTint(PetType type) => switch (type) {
      PetType.dog => (fg: AppColors.primaryText, bg: const Color(0xFFFFE0CE)),
      PetType.cat => (fg: const Color(0xFF5B34B5), bg: AppColors.lavender),
      PetType.bird => (fg: AppColors.info, bg: const Color(0xFFDCE8FD)),
      PetType.rabbit => (fg: const Color(0xFFA8325A), bg: const Color(0xFFFBDDE6)),
      PetType.fish => (fg: const Color(0xFF0F6B74), bg: const Color(0xFFD5F0F1)),
      PetType.farm => (fg: AppColors.success, bg: const Color(0xFFDDF2E2)),
      PetType.exotic => (fg: const Color(0xFF8A5200), bg: const Color(0xFFFFEBC8)),
    };

/// Scrolling row of animals on the home page.
class PetTypeRow extends StatelessWidget {
  const PetTypeRow({super.key, required this.onTap});

  final ValueChanged<PetType> onTap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.md,
        children: [
          for (final type in PetType.values)
            Semantics(
              button: true,
              label: type.label,
              excludeSemantics: true,
              onTap: () => onTap(type),
              child: Press(
                  scale: 0.9,
                  child: InkWell(
                    onTap: () => onTap(type),
                    borderRadius: BorderRadius.circular(Radii.lg),
                    child: SizedBox(
                      width: 62,
                      child: Column(
                        children: [
                          IconTile(petTypeIcon(type), size: 62, fg: petTypeTint(type).fg, bg: petTypeTint(type).bg),
                          const SizedBox(height: Space.xs),
                          Text(type.label,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1.2)),
                        ],
                      ),
                    ),
                  )),
            ),
        ],
      ),
    );
  }
}

/// Lets a business choose the pets it cares for and, among those, its specialities.
class PetTypesField extends StatelessWidget {
  const PetTypesField({super.key, required this.served, required this.specialist, required this.onChanged});

  final List<PetType> served;
  final List<PetType> specialist;
  final void Function(List<PetType> served, List<PetType> specialist) onChanged;

  static List<PetType> _toggle(List<PetType> list, PetType type) =>
      list.contains(type) ? ([...list]..remove(type)) : [...list, type];

  @override
  Widget build(BuildContext context) {
    const heading = TextStyle(fontSize: 13, fontWeight: FontWeight.w500);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Which pets do you care for?', style: heading),
        const SizedBox(height: Space.sm),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final type in PetType.values)
              PillChip(
                label: type.label,
                icon: petTypeIcon(type),
                selected: served.contains(type),
                onTap: () {
                  final next = _toggle(served, type);
                  onChanged(next, [...specialist.where(next.contains)]);
                },
              ),
          ],
        ),
        if (served.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text('Are you a specialist in any of them? (optional)', style: heading),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final type in served)
                PillChip(
                  label: '${type.single} specialist',
                  selected: specialist.contains(type),
                  onTap: () => onChanged(served, _toggle(specialist, type)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
