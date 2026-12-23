import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../models/pet_type.dart';
import 'common.dart';

IconData petTypeIcon(PetType type) => switch (type) {
      PetType.dog => PhosphorIconsRegular.dog,
      PetType.cat => PhosphorIconsRegular.cat,
      PetType.bird => PhosphorIconsRegular.bird,
      PetType.rabbit => PhosphorIconsRegular.rabbit,
      PetType.fish => PhosphorIconsRegular.fish,
      PetType.farm => PhosphorIconsRegular.cow,
      PetType.exotic => PhosphorIconsRegular.pawPrint,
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
              child: InkWell(
                onTap: () => onTap(type),
                borderRadius: BorderRadius.circular(Radii.lg),
                child: SizedBox(
                  width: 62,
                  child: Column(
                    children: [
                      IconTile(petTypeIcon(type), size: 58),
                      const SizedBox(height: Space.xs),
                      Text(type.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1.2)),
                    ],
                  ),
                ),
              ),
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
