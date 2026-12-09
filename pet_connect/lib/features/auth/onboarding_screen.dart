import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/google_button.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/onboarding_store.dart';

/// First-time intro: three short feature pages, then Create account /
/// Log in / Google. Shown once per device.
///
/// Your own pictures (optional): assets/images/onboarding_1.png ... onboarding_3.png
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Slide {
  const _Slide(this.step, this.title, this.text, this.icon, this.points);

  final String step;
  final String title;
  final String text;
  final IconData icon;
  final List<(IconData, String)> points;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;

  static const _slides = [
    _Slide(
      'Discover',
      'Find trusted care nearby',
      'Browse verified groomers, vets, trainers and sitters, compare services and see them on the map.',
      PhosphorIconsRegular.mapPin,
      [
        (PhosphorIconsRegular.sealCheck, 'Admin-verified providers'),
        (PhosphorIconsRegular.star, 'Ratings from real bookings'),
      ],
    ),
    _Slide(
      'Book',
      'Book a visit in minutes',
      'Choose a service, a time and the pet it is for. Check in at the door with a QR code.',
      PhosphorIconsRegular.calendarCheck,
      [
        (PhosphorIconsRegular.clock, 'Live time slots'),
        (PhosphorIconsRegular.qrCode, 'QR check-in on arrival'),
      ],
    ),
    _Slide(
      'Stay in touch',
      'Every booking in one place',
      'Message your provider, get notified when a booking changes, and keep each pet\'s history together.',
      PhosphorIconsRegular.chatCircle,
      [
        (PhosphorIconsRegular.bell, 'Booking status alerts'),
        (PhosphorIconsRegular.pawPrint, 'Profiles for each pet'),
      ],
    ),
  ];

  bool get _last => _index == _slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _go(String route) async {
    await OnboardingStore.finish();
    if (mounted) context.go(route);
  }

  void _next() => _pages.nextPage(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.md, Space.md, 0),
              child: Row(
                children: [
                  const AppLogo(size: 30, showName: true, nameSize: 17),
                  const Spacer(),
                  if (!_last) TextButton(onPressed: () => _go(Routes.welcome), child: const Text('Skip')),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _SlideView(slide: _slides[i], number: i + 1),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.md, Space.xl, Space.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < _slides.length; i++)
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: EdgeInsets.only(right: i == _slides.length - 1 ? 0 : 6),
                            height: 3,
                            decoration: BoxDecoration(
                              color: i <= _index ? AppColors.primary : AppColors.border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.xl),
                  if (_last) ...[
                    PrimaryButton(label: 'Create account', onPressed: () => _go(Routes.register)),
                    const SizedBox(height: Space.sm),
                    const GoogleSignInButton(beforeSignIn: OnboardingStore.finish),
                    const SizedBox(height: Space.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Already have an account?', style: TextStyle(color: AppColors.textMuted)),
                        TextButton(onPressed: () => _go(Routes.login), child: const Text('Log in')),
                      ],
                    ),
                  ] else
                    PrimaryButton(label: 'Continue', icon: PhosphorIconsRegular.arrowRight, onPressed: _next),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.number});

  final _Slide slide;
  final int number;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final art = Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(Radii.lg)),
            child: Icon(slide.icon, size: 30, color: AppColors.primaryText),
          ),
          const SizedBox(height: Space.xl),
          for (final p in slide.points)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.md),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: Row(
                  children: [
                    Icon(p.$1, size: 18, color: AppColors.primaryText),
                    const SizedBox(width: Space.md),
                    Expanded(child: Text(p.$2, style: text.bodyMedium?.copyWith(color: AppColors.text))),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxHeight >= 440;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: Space.lg),
              if (roomy)
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380, maxHeight: 340),
                      child: AppAsset('onboarding_$number.png', fallback: art),
                    ),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(height: Space.xl),
              Text(slide.step.toUpperCase(),
                  style: text.labelSmall?.copyWith(color: AppColors.primaryText, letterSpacing: 0.8)),
              const SizedBox(height: Space.sm),
              Text(slide.title, style: text.headlineMedium?.copyWith(color: AppColors.text)),
              const SizedBox(height: Space.sm),
              Text(slide.text, style: text.bodyLarge?.copyWith(color: AppColors.textMuted, height: 1.5)),
              const SizedBox(height: Space.md),
            ],
          ),
        );
      },
    );
  }
}
