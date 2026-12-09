import 'package:flutter/material.dart';

import '../../app/colors.dart';
import 'playful.dart';

/// The PetConnect pin-with-paw logo. Set [showName] for the "PetConnect" wordmark.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 48, this.showName = false, this.nameSize = 20});

  final double size;
  final bool showName;
  final double nameSize;

  @override
  Widget build(BuildContext context) {
    final drawn = Container(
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

    // Your own logo: put it at assets/images/app_logo.png (square PNG).
    final tile = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: AppAsset('app_logo.png', width: size, height: size, fit: BoxFit.cover, fallback: drawn),
    );

    if (!showName) return tile;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        tile,
        const SizedBox(width: 8),
        Text(
          'PetConnect',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: nameSize,
                color: AppColors.text,
              ),
        ),
      ],
    );
  }
}
