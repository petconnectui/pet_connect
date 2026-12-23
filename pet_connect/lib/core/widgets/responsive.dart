import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/theme.dart';
import '../../models/provider_profile.dart';
import 'app_logo.dart';
import 'app_photos.dart';

/// Screen-size breakpoints.
class Breakpoints {
  Breakpoints._();
  static const tablet = 720.0;
  static const desktop = 1080.0;

  static bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= tablet;
  static bool isDesktop(BuildContext c) => MediaQuery.sizeOf(c).width >= desktop;
}

/// The user chose large text: cards then stack what normally sits side by side.
bool hasLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) > 1.3;

/// Keeps a full-screen page at a readable width on tablets and desktops:
/// the page sits in a centred column with hairline edges.
class ResponsiveFrame extends StatelessWidget {
  const ResponsiveFrame({super.key, required this.child, this.maxWidth = 760});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth <= maxWidth + 32) return child;
      return ColoredBox(
        color: AppColors.surfaceMuted,
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            decoration: const BoxDecoration(
              border: Border.symmetric(vertical: BorderSide(color: AppColors.border)),
            ),
            child: child,
          ),
        ),
      );
    });
  }
}

/// Sign-in pages on large screens: brand panel on the left, the form on the right.
/// On phones it is just the page.
class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < Breakpoints.desktop) {
        return c.maxWidth <= 560 ? child : ResponsiveFrame(maxWidth: 520, child: child);
      }
      return Row(
        children: [
          const Expanded(flex: 5, child: _BrandPanel()),
          Expanded(
            flex: 6,
            child: ColoredBox(
              color: AppColors.background,
              child: Center(
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: child),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    const points = [
      (PhosphorIconsRegular.sealCheck, 'Verified providers', 'Every groomer, vet and sitter is checked by our team.'),
      (PhosphorIconsRegular.calendarCheck, 'Book in minutes', 'Pick a service, a time and your pet. Done.'),
      (PhosphorIconsRegular.qrCode, 'Check in with a QR code', 'No paperwork at the counter.'),
    ];
    // Material gives the text its theme style (this panel sits outside a Scaffold).
    return Material(
      color: AppColors.lavender,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(56, 48, 56, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppLogo(size: 36, showName: true, nameSize: 19, onTint: true),
            const Expanded(child: _PhotoRow()),
            const Text(
              'Trusted care for\nthe pets you love.',
              style: TextStyle(
                fontFamily: AppTheme.titleFont,
                color: AppColors.text,
                fontSize: 40,
                height: 1.12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Find, book and manage grooming, vet visits, sitting and daycare in one place.',
              style: TextStyle(color: AppColors.text.withValues(alpha: 0.8), fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 40),
            for (final (icon, title, body) in points)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(Radii.md),
                      ),
                      child: Icon(icon, color: AppColors.accent, size: 18),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(body,
                              style: TextStyle(
                                  color: AppColors.text.withValues(alpha: 0.75), fontSize: 13.5, height: 1.45)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text('PetConnect · University project',
                style: TextStyle(color: AppColors.text.withValues(alpha: 0.7), fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

/// Three small photos. Hidden when the window is too short for them.
class _PhotoRow extends StatelessWidget {
  const _PhotoRow();

  @override
  Widget build(BuildContext context) {
    final photos = [
      AppPhotos.category(ProviderCategory.grooming),
      AppPhotos.category(ProviderCategory.vet),
      AppPhotos.category(ProviderCategory.daycare),
    ];
    return LayoutBuilder(builder: (context, box) {
      if (box.maxHeight < 150) return const SizedBox();
      return Center(
        child: SizedBox(
          height: (box.maxHeight - 48).clamp(0, 210).toDouble(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < photos.length; i++) ...[
                if (i > 0) const SizedBox(width: Space.md),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.lg),
                    child: StockPhoto(photos[i]),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}
