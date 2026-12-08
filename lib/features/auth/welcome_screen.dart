import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/primary_button.dart';

/// Screen 02.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const AppLogo(size: 40, showName: true),
              const SizedBox(height: 24),
              // Illustration area. Swap in an image from assets/ later.
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.accentLight,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Icon(Icons.person, size: 110, color: AppColors.primary),
                      Icon(Icons.pets, size: 90, color: AppColors.accent),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Trusted pet care,\nall in one place',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.25),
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
