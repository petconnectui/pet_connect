import 'package:flutter/material.dart';

import '../../app/colors.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/playful.dart';

/// Screen 01. Shown while Supabase checks if someone is logged in;
/// the router moves on automatically.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
          const Positioned.fill(child: PawPattern(opacity: 0.06, count: 20)),
          SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              const Spacer(flex: 3),
              const AppLogo(size: 96),
              const SizedBox(height: 20),
              const Text(
                'PetConnect',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.text),
              ),
              const SizedBox(height: 6),
              const Text(
                'Trusted pet care, all in one place',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  "Find verified sitters, groomers and vets,\nand manage your pet's care easily.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ),
              const Spacer(flex: 2),
              SizedBox(
                width: 140,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(
                    minHeight: 5,
                    backgroundColor: AppColors.primaryLight,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const BobbingPaw(size: 28),
              const Spacer(flex: 3),
              const Text(
                'Your pet  ·  Your care  ·  One place',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
          ],
        ),
      ),
    );
  }
}
