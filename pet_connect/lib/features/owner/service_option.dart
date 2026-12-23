import 'package:flutter/material.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/expandable_text.dart';
import '../../models/pet_service.dart';

/// Radio-style service row on the provider profile and the choose-service step.
class ServiceOption extends StatelessWidget {
  const ServiceOption({super.key, required this.service, required this.selected, required this.onTap});

  final PetService service;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.primaryLight : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.borderStrong, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.button),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                children: [
                  RadioMark(selected: selected),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(service.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: Space.sm,
                          runSpacing: Space.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(Fmt.duration(service.durationMin),
                                style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                            if (service.popular)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.lavenderLight,
                                  borderRadius: BorderRadius.circular(Radii.pill),
                                ),
                                child: const Text('Most popular',
                                    style: TextStyle(
                                        fontSize: 12,
                                        height: 1.2,
                                        color: AppColors.accent,
                                        fontWeight: FontWeight.w600)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Text(Fmt.tk(service.price), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ],
              ),
              if (service.description?.isNotEmpty ?? false)
                Padding(
                  padding: const EdgeInsets.only(top: Space.sm),
                  child: ExpandableText(service.description!,
                      style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.textMuted)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
