import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_photos.dart';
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
  const _Slide(this.step, this.title, this.text, this.photo, this.points);

  final String step;
  final String title;
  final String text;
  final String photo;
  final List<(IconData, String)> points;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;

  static const _slides = [
    _Slide(
      'Discover',
      'Find trusted care nearby',
      'Browse verified groomers, vets and sitters, compare services and see them on the map.',
      AppPhotos.groomer,
      [
        (PhosphorIconsRegular.sealCheck, 'Admin-verified providers'),
        (PhosphorIconsRegular.star, 'Ratings from real bookings'),
      ],
    ),
    _Slide(
      'Book',
      'Book a visit in minutes',
      'Choose a service, a time and the pet it is for. Check in at the door with a QR code.',
      AppPhotos.vetWithCat,
      [
        (PhosphorIconsRegular.clock, 'Only free time slots'),
        (PhosphorIconsRegular.qrCode, 'QR check-in on arrival'),
      ],
    ),
    _Slide(
      'Stay in touch',
      'Every booking in one place',
      'Message your provider, get notified when a booking changes, and keep each pet\'s history together.',
      AppPhotos.walker,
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
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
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
    final art = ClipRRect(
      borderRadius: BorderRadius.circular(Radii.xl),
      child: Stack(
        fit: StackFit.expand,
        children: [
          StockPhoto(slide.photo),
          Positioned(
            left: Space.md,
            right: Space.md,
            bottom: Space.md,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(Radii.lg),
              ),
              child: Column(
                children: [
                  for (final p in slide.points)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.sm),
                      child: Row(
                        children: [
                          Icon(p.$1, size: 18, color: AppColors.primaryText),
                          const SizedBox(width: Space.md),
                          Expanded(child: Text(p.$2, style: text.bodyMedium?.copyWith(color: AppColors.text))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        // The photo takes what the text leaves over; without room it is dropped and the page scrolls.
        final photo = box.maxHeight - MediaQuery.textScalerOf(context).scale(180) - 50;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: Space.lg),
              if (photo >= 170)
                Center(
                  child: SizedBox(
                    width: 420,
                    height: photo.clamp(170, 400),
                    child: AppAsset('onboarding_$number.png', fallback: art),
                  ),
                ),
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
