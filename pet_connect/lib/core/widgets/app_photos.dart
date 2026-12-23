import 'package:flutter/material.dart';

import '../../app/colors.dart';
import '../../models/provider_profile.dart';

/// Bundled photos (assets/pet_connector/photos). They are small (about
/// 362 x 271), so use them in cards and tiles, not as full-width backgrounds.
///
/// They show a TYPE of care. Never present one as a real provider's own photo:
/// keep the category name next to it.
class AppPhotos {
  AppPhotos._();
  static const _dir = 'assets/pet_connector/photos';

  static const goldenRetriever = '$_dir/pets/dogs/golden_retriever.webp';
  static const tabbyCat = '$_dir/pets/cats/tabby_cat.webp';

  static const groomer = '$_dir/people/groomers/dog_groomer.webp';
  static const vetWithCat = '$_dir/people/veterinarians/vet_with_cat.webp';
  static const walker = '$_dir/people/walkers/dog_walker_park.webp';

  static String category(String c) => switch (c) {
        ProviderCategory.vet => '$_dir/people/veterinarians/vet_with_labrador.webp',
        ProviderCategory.sitting => '$_dir/services/feeding_dog.webp',
        ProviderCategory.daycare => '$_dir/people/owners/owner_playing_with_beagle.webp',
        ProviderCategory.walking => walker,
        ProviderCategory.training => goldenRetriever,
        _ => groomer,
      };
}

/// A bundled photo that fills its parent. Decorative: the label beside it
/// carries the meaning. Scaled up slightly because the files have dark edges.
class StockPhoto extends StatelessWidget {
  const StockPhoto(this.asset, {super.key, this.alignment = Alignment.center, this.fallback});

  final String asset;
  final Alignment alignment;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Transform.scale(
          scale: 1.05,
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            alignment: alignment,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => fallback ?? const ColoredBox(color: AppColors.surfaceMuted),
          ),
        ),
      );
}
