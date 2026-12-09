import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../services/storage_service.dart';
import 'app_photos.dart';

// Media and motion building blocks: uploaded images (logo, cover, gallery),
// team images from assets/images/, and a few subtle interaction helpers.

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

/// An image from assets/images/. If the file isn't there yet, [fallback] is shown.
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

/// Wide banner: the uploaded cover, else a stock photo of the [category] of
/// care (if given), else a quiet neutral placeholder.
class CoverBanner extends StatelessWidget {
  const CoverBanner(
      {super.key, this.url, this.height = 170, this.seed = 0, this.radius = 0, this.category, this.fallback});

  final String? url;
  final double height;
  final int seed;
  final double radius;
  final String? category;

  /// Shown instead of the storefront tile when there is no cover.
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final c = category;
    final icon = Container(
      color: AppColors.surfaceMuted,
      alignment: Alignment.center,
      child: Icon(PhosphorIconsRegular.storefront, size: 36, color: AppColors.primaryText.withValues(alpha: 0.45)),
    );
    final placeholder = c == null
        ? fallback ?? icon
        : Stack(
            fit: StackFit.expand,
            children: [
              StockPhoto(AppPhotos.category(c), alignment: const Alignment(0, -0.4), fallback: icon),
              // Say so: this is not the provider's own photo.
              Positioned(
                right: Space.sm,
                // Cards: top corner, clear of the faces. Profile: its buttons are up there.
                top: height < 200 ? Space.sm : null,
                bottom: height < 200 ? null : Space.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                  child: const Text('Stock photo',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.text)),
                ),
              ),
            ],
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: url == null || url!.isEmpty
            ? placeholder
            : Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder),
      ),
    );
  }
}

/// Round logo / profile photo with a white ring, or the first letter.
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
    final fill = color ?? AppColors.lavender;
    final initial = ColoredBox(
      color: fill,
      child: Center(
        child: Text(letter,
            style: TextStyle(color: AppColors.on(fill), fontWeight: FontWeight.w600, fontSize: size * 0.4)),
      ),
    );
    final circle = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size > 60 ? 3 : 2),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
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

/// Small neutral control floating over media ("Change cover", camera).
class EditBubble extends StatelessWidget {
  const EditBubble({super.key, required this.onTap, this.icon = PhosphorIconsRegular.camera, this.label});

  final VoidCallback onTap;
  final IconData icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: label == null
          ? const CircleBorder(side: BorderSide(color: AppColors.border))
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.sm),
              side: const BorderSide(color: AppColors.border),
            ),
      elevation: 1,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: onTap,
        customBorder: label == null ? const CircleBorder() : null,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: label == null ? 7 : 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppColors.text),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(label!,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.text)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tap feedback for custom tappable surfaces: a slight press-down.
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
    return MouseRegion(
      cursor: widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.985 : 1,
          duration: const Duration(milliseconds: 100),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Kept for compatibility; decorative patterns are not part of the design system.
class PawPattern extends StatelessWidget {
  const PawPattern({super.key, this.color = AppColors.primary, this.opacity = 0.08, this.count = 14});

  final Color color;
  final double opacity;
  final int count;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Kept for compatibility: a static brand mark (no looping animation).
class BobbingPaw extends StatelessWidget {
  const BobbingPaw({super.key, this.size = 40, this.color = AppColors.primary});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Icon(PhosphorIconsRegular.pawPrint, size: size, color: color);
}

/// Fades content in once, with a small upward settle.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.delay = 0});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    final ms = 220 + 40 * delay.clamp(0, 6);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 6 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// Full-screen photo viewer with swipe between photos.
Future<void> showPhotoViewer(BuildContext context, List<String> urls, {int initial = 0}) {
  return showDialog(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.9),
    builder: (c) => Stack(
      children: [
        PageView(
          controller: PageController(initialPage: initial),
          children: [
            for (final u in urls) InteractiveViewer(child: Center(child: Image.network(u, fit: BoxFit.contain))),
          ],
        ),
        Positioned(
          top: 16,
          right: 16,
          child: IconButton.filled(
            tooltip: 'Close',
            style: IconButton.styleFrom(backgroundColor: Colors.white12),
            onPressed: () => Navigator.pop(c),
            icon: const Icon(PhosphorIconsRegular.x, color: Colors.white),
          ),
        ),
      ],
    ),
  );
}

/// Horizontal strip of photos. Tap to view full screen.
class GalleryStrip extends StatelessWidget {
  const GalleryStrip({super.key, required this.urls, this.size = 110, this.onRemove, this.onAdd});

  final List<String> urls;
  final double size;
  final ValueChanged<String>? onRemove;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Radii.md);
    return SizedBox(
      height: size,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (onAdd != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Material(
                color: AppColors.surface,
                shape:
                    RoundedRectangleBorder(borderRadius: radius, side: const BorderSide(color: AppColors.borderStrong)),
                child: InkWell(
                  borderRadius: radius,
                  onTap: onAdd,
                  child: SizedBox(
                    width: size,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(PhosphorIconsRegular.plus, color: AppColors.textMuted),
                        SizedBox(height: 6),
                        Text('Add photo',
                            style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w500, fontSize: 12)),
                      ],
                    ),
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
                      borderRadius: radius,
                      child: Image.network(urls[i],
                          width: size,
                          height: size,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                              width: size,
                              height: size,
                              color: AppColors.surfaceMuted,
                              child: const Icon(PhosphorIconsRegular.imageBroken, color: AppColors.textSubtle))),
                    ),
                  ),
                  if (onRemove != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => onRemove!(urls[i]),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(PhosphorIconsRegular.x, size: 14, color: AppColors.danger),
                          ),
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
