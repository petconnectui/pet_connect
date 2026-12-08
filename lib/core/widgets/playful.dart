import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/colors.dart';
import '../../services/storage_service.dart';

// Playful building blocks: images people upload (logo, cover, gallery),
// images the team drops into assets/images/, paw patterns and bouncy taps.

/// Pick one photo from the gallery. Returns null if the user cancels.
Future<PickedUpload?> pickPhoto({double maxWidth = 1600, int quality = 80}) async {
  final x = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    imageQuality: quality,
    maxWidth: maxWidth,
  );
  if (x == null) return null;
  return PickedUpload(bytes: await x.readAsBytes(), name: x.name);
}

/// An image from assets/images/. If the team hasn't added the file yet,
/// [fallback] is shown instead, so the app never breaks.
///
///   AppAsset('welcome.png', fallback: ...)  ->  assets/images/welcome.png
class AppAsset extends StatelessWidget {
  const AppAsset(this.name, {super.key, required this.fallback, this.fit = BoxFit.contain, this.width, this.height});

  final String name;
  final Widget fallback;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/$name',
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => fallback,
      );
}

/// A wide banner: the uploaded cover, or a cheerful colour with paw prints.
class CoverBanner extends StatelessWidget {
  const CoverBanner({super.key, this.url, this.height = 170, this.seed = 0, this.radius = 0});

  final String? url;
  final double height;
  final int seed;
  final double radius;

  static const _gradients = [
    [Color(0xFF1F8A80), AppColors.primary],
    [Color(0xFFFF9A6B), AppColors.accent],
    [Color(0xFF8DB4FF), AppColors.sky],
    [Color(0xFFFF9EC4), AppColors.bubblegum],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _gradients[seed.abs() % _gradients.length];
    final pattern = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      child: const PawPattern(color: Colors.white, opacity: 0.16),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: url == null || url!.isEmpty
            ? pattern
            : Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => pattern),
      ),
    );
  }
}

/// Round logo / profile photo with a white ring, or a coloured first letter.
class LogoBadge extends StatelessWidget {
  const LogoBadge({super.key, this.url, required this.name, this.size = 84, this.color, this.onEdit});

  final String? url;
  final String name;
  final double size;
  final Color? color;

  /// Shows a small camera button when set.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final initial = ColoredBox(
      color: color ?? AppColors.accent,
      child: Center(
        child: Text(letter,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.42)),
      ),
    );
    final circle = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.045),
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: AppColors.softShadow),
      child: ClipOval(
        child: url == null || url!.isEmpty
            ? initial
            : Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => initial),
      ),
    );
    if (onEdit == null) return circle;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        Positioned(right: -2, bottom: -2, child: EditBubble(onTap: onEdit!)),
      ],
    );
  }
}

/// Small orange camera button.
class EditBubble extends StatelessWidget {
  const EditBubble({super.key, required this.onTap, this.icon = Icons.photo_camera_rounded, this.label});

  final VoidCallback onTap;
  final IconData icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Bounce(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: label == null ? 7 : 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: AppColors.softShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            if (label != null) ...[
              const SizedBox(width: 6),
              Text(label!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Scales down a little while pressed, then springs back. Makes taps feel fun.
class Bounce extends StatefulWidget {
  const Bounce({super.key, required this.child, required this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<Bounce> createState() => _BounceState();
}

class _BounceState extends State<Bounce> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.94 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Scattered paw prints, used behind banners and empty screens.
class PawPattern extends StatelessWidget {
  const PawPattern({super.key, this.color = AppColors.primary, this.opacity = 0.08, this.count = 14});

  final Color color;
  final double opacity;
  final int count;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final rnd = math.Random(7);
      final w = c.maxWidth.isFinite ? c.maxWidth : 300.0;
      final h = c.maxHeight.isFinite ? c.maxHeight : 200.0;
      return Stack(
        children: [
          for (var i = 0; i < count; i++)
            Positioned(
              left: rnd.nextDouble() * w - 10,
              top: rnd.nextDouble() * h - 10,
              child: Transform.rotate(
                angle: rnd.nextDouble() * 1.2 - 0.6,
                child: Icon(Icons.pets, size: 18 + rnd.nextDouble() * 22, color: color.withValues(alpha: opacity)),
              ),
            ),
        ],
      );
    });
  }
}

/// A paw that gently bobs up and down (splash, empty screens).
class BobbingPaw extends StatefulWidget {
  const BobbingPaw({super.key, this.size = 40, this.color = AppColors.accent});

  final double size;
  final Color color;

  @override
  State<BobbingPaw> createState() => _BobbingPawState();
}

class _BobbingPawState extends State<BobbingPaw> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -8 * Curves.easeInOut.transform(_c.value)),
          child: Transform.rotate(angle: 0.25 * (_c.value - 0.5), child: child),
        ),
        child: Icon(Icons.pets, size: widget.size, color: widget.color),
      );
}

/// Fades and slides a child in once, with an optional delay (lists, headers).
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.delay = 0});

  final Widget child;

  /// Position in a list; each step adds a small delay.
  final int delay;

  @override
  Widget build(BuildContext context) {
    final ms = 280 + 60 * delay.clamp(0, 8);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// Full-screen photo viewer with swipe between photos.
Future<void> showPhotoViewer(BuildContext context, List<String> urls, {int initial = 0}) {
  return showDialog(
    context: context,
    barrierColor: Colors.black87,
    builder: (c) => Stack(
      children: [
        PageView(
          controller: PageController(initialPage: initial),
          children: [
            for (final u in urls)
              InteractiveViewer(child: Center(child: Image.network(u, fit: BoxFit.contain))),
          ],
        ),
        Positioned(
          top: 16,
          right: 16,
          child: IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white24),
            onPressed: () => Navigator.pop(c),
            icon: const Icon(Icons.close, color: Colors.white),
          ),
        ),
      ],
    ),
  );
}

/// Horizontal strip of rounded photos. Tap to view full screen.
class GalleryStrip extends StatelessWidget {
  const GalleryStrip({super.key, required this.urls, this.size = 110, this.onRemove, this.onAdd});

  final List<String> urls;
  final double size;

  /// When set, each photo gets a small remove button (owner of the page).
  final ValueChanged<String>? onRemove;

  /// When set, an "Add photo" tile comes first.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (onAdd != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Bounce(
                onTap: onAdd,
                child: Container(
                  width: size,
                  decoration: BoxDecoration(
                    color: AppColors.accentLight,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.4), width: 1.5),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_rounded, color: AppColors.accent),
                      SizedBox(height: 6),
                      Text('Add photo', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          for (var i = 0; i < urls.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Stack(
                children: [
                  Bounce(
                    onTap: () => showPhotoViewer(context, urls, initial: i),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.network(urls[i], width: size, height: size, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                              width: size, height: size, color: AppColors.primaryLight,
                              child: const Icon(Icons.broken_image_outlined, color: AppColors.primary))),
                    ),
                  ),
                  if (onRemove != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () => onRemove!(urls[i]),
                        child: const CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.close_rounded, size: 16, color: AppColors.danger),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
