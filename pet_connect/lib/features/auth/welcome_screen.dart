import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';

/// Screen 02.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const AppLogo(size: 40, showName: true),
              const SizedBox(height: 24),
              // Illustration: put your picture at assets/images/welcome.png
              Expanded(
                child: PopIn(
                  child: Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: Stack(
                      children: [
                        const Positioned.fill(child: PawPattern(color: AppColors.accent, opacity: 0.12)),
                        const Positioned.fill(
                          child: AppAsset(
                            'welcome.png',
                            fit: BoxFit.cover,
                            fallback: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Icon(Icons.emoji_people_rounded, size: 120, color: AppColors.primary),
                                Padding(
                                  padding: EdgeInsets.only(bottom: 18),
                                  child: BobbingPaw(size: 72, color: AppColors.accent),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 16,
                          left: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: AppColors.softShadow,
                            ),
                            child: const Text('🐶 🐱 🐰  Hello, pet lovers!',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Trusted pet care,\nall in one place',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.2),
              ),
              const SizedBox(height: 10),
              const Text(
                "Connect with trusted providers and\nmanage your pet's care.",
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 28),
              PrimaryButton(label: 'Log in', onPressed: () => context.push(Routes.login)),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Create account',
                secondary: true,
                onPressed: () => context.push(Routes.register),
              ),
              TextButton(
                onPressed: () => context.push(Routes.adminLogin),
                style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
                child: const Text('Admin login'),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}
