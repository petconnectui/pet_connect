import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';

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
            final roomy = c.maxHeight >= 620;
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: AppLogo(size: 32, showName: true, nameSize: 18)),
                  const SizedBox(height: 24),
                  // Your own picture: assets/images/welcome.png
                  if (roomy)
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(Radii.xl),
                        child: const AppAsset('welcome.png', fit: BoxFit.cover, fallback: _Showcase()),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(height: 28),
                  Text('Trusted pet care,\nall in one place.', style: t.headlineLarge),
                  const SizedBox(height: 10),
                  Text(
                    'Book verified groomers, vets and sitters near you, and keep every visit in one place.',
                    style: t.bodyLarge?.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(label: 'Log in', onPressed: () => context.push(Routes.login)),
                  const SizedBox(height: 10),
                  PrimaryButton(label: 'Create an account', secondary: true, onPressed: () => context.push(Routes.register)),
                  const SizedBox(height: 4),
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

/// Product preview used until a welcome image is added: three service rows
/// in a quiet card, so the first screen explains what the app does.
class _Showcase extends StatelessWidget {
  const _Showcase();

  @override
  Widget build(BuildContext context) {
    const rows = [
      (PhosphorIconsRegular.scissors, 'Grooming', 'Bath, trim and nails'),
      (PhosphorIconsRegular.firstAidKit, 'Vet visits', 'Check-ups and vaccines'),
      (PhosphorIconsRegular.house, 'Sitting & daycare', 'Care while you are away'),
    ];
    return Container(
      color: AppColors.primaryLight,
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.floatingShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 64),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(Radii.md)),
                      child: Icon(rows[i].$1, size: 18, color: AppColors.primaryText),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rows[i].$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          Text(rows[i].$3, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    const Icon(PhosphorIconsRegular.caretRight, size: 16, color: AppColors.textSubtle),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
