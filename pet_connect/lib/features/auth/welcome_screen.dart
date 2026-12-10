import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_photos.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/provider_profile.dart';

/// Screen 02. Entry point for people who have already seen the intro.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            // What is left for the photos once the text and buttons have their room.
            final photos = c.maxHeight - MediaQuery.textScalerOf(context).scale(196) - 250;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.lg, Space.xl, Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: AppLogo(size: 32, showName: true, nameSize: 18)),
                  // Your own picture: assets/images/welcome.png
                  if (photos >= 130) ...[
                    const SizedBox(height: Space.xl),
                    SizedBox(
                      height: photos.clamp(130, 420),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(Radii.xl),
                        child: const AppAsset('welcome.png', fit: BoxFit.cover, fallback: _PhotoWall()),
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.xl),
                  Text('Trusted pet care,\nall in one place.', style: t.headlineLarge),
                  const SizedBox(height: Space.sm),
                  Text(
                    'Book verified groomers, vets and sitters near you, and keep every visit in one place.',
                    style: t.bodyLarge?.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: Space.xl),
                  PrimaryButton(label: 'Create an account', onPressed: () => context.push(Routes.register)),
                  const SizedBox(height: Space.md),
                  PrimaryButton(label: 'Log in', secondary: true, onPressed: () => context.push(Routes.login)),
                  const SizedBox(height: Space.xs),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.push(Routes.adminLogin),
                      style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
                      icon: const Icon(PhosphorIconsRegular.lockKey, size: 16),
                      label: const Text('Admin console'),
                    ),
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

/// Four labelled photos, one per kind of care, used until a welcome image is added.
class _PhotoWall extends StatelessWidget {
  const _PhotoWall();

  @override
  Widget build(BuildContext context) {
    Widget tile(String category, int flex) => Expanded(flex: flex, child: _PhotoLabel(category: category));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            children: [
              tile(ProviderCategory.grooming, 6),
              const SizedBox(height: Space.sm),
              tile(ProviderCategory.sitting, 5),
            ],
          ),
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Column(
            children: [
              tile(ProviderCategory.daycare, 5),
              const SizedBox(height: Space.sm),
              tile(ProviderCategory.vet, 6),
            ],
          ),
        ),
      ],
    );
  }
}

class _PhotoLabel extends StatelessWidget {
  const _PhotoLabel({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(Radii.md),
        child: Stack(
          fit: StackFit.expand,
          children: [
            StockPhoto(AppPhotos.category(category)),
            Positioned(
              left: Space.sm,
              bottom: Space.sm,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
                child: Text(
                  ProviderCategory.label(category),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      );
}
