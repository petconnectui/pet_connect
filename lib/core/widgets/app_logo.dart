import 'package:flutter/material.dart';

import '../../app/colors.dart';

/// The PetConnect pin-with-paw logo. Set [showName] for the "PetConnect" wordmark.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 48, this.showName = false, this.nameSize = 20});

  final double size;
  final bool showName;
  final double nameSize;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.location_on, size: size * 0.68, color: AppColors.primary),
          Positioned(
            top: size * 0.24,
            child: Icon(Icons.pets, size: size * 0.22, color: Colors.white),
          ),
          Positioned(
            top: size * 0.12,
            right: size * 0.14,
            child: Container(
              width: size * 0.13,
              height: size * 0.13,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );

    if (!showName) return tile;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        tile,
        const SizedBox(width: 8),
        Text(
          'PetConnect',
          style: TextStyle(
            fontSize: nameSize,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}
