import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/onboarding_store.dart';
import '../../services/providers.dart';

/// First-time intro: a welcome page, three feature slides, then
/// Create account / Log in / Google. Shown once per device.
///
/// Your own pictures (optional): assets/images/onboarding_1.png ... onboarding_4.png
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Slide {
  const _Slide(this.title, this.text, this.icon, this.color, this.light);

  final String title;
  final String text;
  final IconData icon;
  final Color color;
  final Color light;
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;
  bool _googleLoading = false;

  static const _slides = [
    _Slide('Welcome to\nPetConnect', 'Trusted pet care, all in one happy place.', Icons.pets,
        AppColors.accent, AppColors.accentLight),
    _Slide('Find trusted care nearby', 'Verified groomers, vets and sitters around you, right on the map.',
        Icons.location_on_rounded, AppColors.primary, AppColors.primaryLight),
    _Slide('Book in a few taps', 'Pick a service, a time and your pet. Check in with a QR code.',
        Icons.event_available_rounded, AppColors.sky, AppColors.skyLight),
    _Slide('Chat & keep track', 'Message your provider and follow every booking, all in one place.',
        Icons.chat_bubble_rounded, AppColors.bubblegum, AppColors.bubblegumLight),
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

  Future<void> _google() async {
    setState(() => _googleLoading = true);
    try {
      await OnboardingStore.finish();
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        color: slide.light.withValues(alpha: 0.55),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    const AppLogo(size: 34, showName: true, nameSize: 18),
                    const Spacer(),
                    if (!_last)
                      TextButton(
                        onPressed: () => _pages.animateToPage(_slides.length - 1,
                            duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic),
                        child: const Text('Skip'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => _SlideView(slide: _slides[i], number: i + 1, big: i == 0),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? slide.color : AppColors.border,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _last
                      ? Column(
                          key: const ValueKey('auth'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PrimaryButton(label: 'Create account', onPressed: () => _go(Routes.register)),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: _googleLoading ? null : _google,
                                child: _googleLoading
                                    ? const SizedBox(
                                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text('G',
                                              style: TextStyle(
                                                  fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF4285F4))),
                                          SizedBox(width: 10),
                                          Text('Continue with Google'),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text('Already have an account?'),
                                TextButton(onPressed: () => _go(Routes.login), child: const Text('Log in')),
                              ],
                            ),
                          ],
                        )
                      : PrimaryButton(
                          key: const ValueKey('next'),
                          label: _index == 0 ? "Let's go!" : 'Next',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: () => _pages.nextPage(
                              duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.number, required this.big});

  final _Slide slide;
  final int number;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final art = Container(
      decoration: BoxDecoration(color: slide.light, shape: BoxShape.circle),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: ClipOval(child: PawPattern(color: slide.color, opacity: 0.14, count: 10))),
          Container(
            width: 150,
            height: 150,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: AppColors.softShadow),
            child: big
                ? const Center(child: AppLogo(size: 96))
                : Icon(slide.icon, size: 72, color: slide.color),
          ),
          const Positioned(top: 30, right: 40, child: BobbingPaw(size: 34, color: AppColors.sunny)),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Expanded(
            child: PopIn(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: AppAsset('onboarding_$number.png', fallback: art),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(height: 1.15, color: AppColors.text),
          ),
          const SizedBox(height: 10),
          Text(
            slide.text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
