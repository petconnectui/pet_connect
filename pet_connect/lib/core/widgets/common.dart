import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../services/auth_service.dart';
import 'doodles.dart';
import 'motion.dart';
import 'playful.dart';

/// Shows loading / error / data for a Riverpod AsyncValue.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder, this.loading, this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;

  /// Placeholder while loading (default: a small spinner).
  final Widget? loading;

  /// Adds a "Try again" button to the error state.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => value.when(
        data: builder,
        loading: () => loading ?? const LoadingView(),
        error: (e, _) => EmptyState(
          icon: PhosphorIconsRegular.cloudSlash,
          illustration: PetFriends.asset,
          title: 'Could not load',
          message: authErrorMessage(e),
          action: onRetry == null ? null : OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ),
      );
}

/// Empty lists, errors and "nothing here yet" states.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action, this.illustration});

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  /// A drawing such as [PetFriends.asset]; without it the [icon] is shown.
  final String? illustration;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 64,
                children: [
                  Pop(delay: 1, child: DoodleMark(Doodle.heart, size: 18, turn: -0.3)),
                  Pop(delay: 3, child: DoodleMark(Doodle.star, size: 18, color: AppColors.rating)),
                  Pop(delay: 5, child: DoodleMark(Doodle.squiggle, color: AppColors.accent)),
                ],
              ),
              const SizedBox(height: Space.xs),
              AppAsset(
                'empty.png',
                height: 120,
                fallback: illustration != null
                    ? SvgPicture.asset(illustration!, height: 132, excludeFromSemantics: true)
                    : IconTile(icon, size: 64),
              ),
              const SizedBox(height: Space.lg),
              Text(title, textAlign: TextAlign.center, style: t.titleMedium),
              if (message != null) ...[
                const SizedBox(height: Space.xs),
                Text(message!, textAlign: TextAlign.center, style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
              ],
              if (action != null) ...[const SizedBox(height: Space.lg), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Nearby providers ........ See all"
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl, bottom: Space.md),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(action!),
            ),
        ],
      ),
    );
  }
}

/// Surface card: white, soft shadow, 20px radius. Tappable when [onTap] is set.
class AppCard extends StatelessWidget {
  const AppCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.onTap,
      this.color,
      this.borderColor});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final filled = color != null && color != AppColors.surface;
    return Press(
        enabled: onTap != null,
        scale: 0.975,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.lg),
            boxShadow: filled ? null : AppColors.softShadow,
          ),
          child: Material(
            color: color ?? AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.lg),
              side: BorderSide(color: borderColor ?? AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              hoverColor: AppColors.surfaceMuted.withValues(alpha: 0.6),
              child: Padding(padding: padding, child: child),
            ),
          ),
        ));
  }
}

/// Metric tile: label, big number, optional icon.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, this.icon, this.color});

  final String value;
  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.labelMedium?.copyWith(color: AppColors.textMuted)),
              ),
              if (icon != null) Icon(icon, size: 16, color: color ?? AppColors.textSubtle),
            ],
          ),
          const SizedBox(height: Space.sm),
          // Shrinks rather than cuts off: "1..." would be a wrong number.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                maxLines: 1,
                style: t.headlineSmall?.copyWith(fontSize: 22, color: color ?? AppColors.text, letterSpacing: -0.4)),
          ),
        ],
      ),
    );
  }
}

/// Filter / segment chip.
class PillChip extends StatelessWidget {
  const PillChip({super.key, required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Press(
        scale: 0.93,
        child: Material(
          color: selected ? AppColors.text : AppColors.surface,
          shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.text : AppColors.borderStrong)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              tapFeedback();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 15, color: selected ? Colors.white : AppColors.text),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: selected ? Colors.white : AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ));
  }
}

/// Horizontal row of [PillChip]s.
class PillTabs extends StatelessWidget {
  const PillTabs({super.key, required this.labels, required this.index, required this.onChanged});

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: PillChip(label: labels[i], selected: i == index, onTap: () => onChanged(i)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Square photo, or a neutral icon tile when there is no photo.
class PhotoTile extends StatelessWidget {
  const PhotoTile({super.key, this.url, this.size = 64, this.seed = 0, this.icon = PhosphorIconsRegular.pawPrint});

  final String? url;
  final double size;
  final int seed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: SizedBox(
        width: size,
        height: size,
        child: url != null && url!.isNotEmpty
            ? Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallback())
            : _fallback(),
      ),
    );
  }

  Widget _fallback() => ColoredBox(
        color: AppColors.primaryLight,
        child: Icon(icon, color: AppColors.primaryText, size: size * 0.42),
      );
}

/// One-line button text that shrinks on narrow phones instead of breaking mid-word.
class FitLabel extends StatelessWidget {
  const FitLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, softWrap: false));
}

/// Bottom bar with a total on the left and a button on the right.
class TotalBar extends StatelessWidget {
  const TotalBar({super.key, required this.caption, required this.total, required this.button});

  final String caption;
  final String total;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                // Shrinks rather than cuts off: the price must always be readable.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(total,
                      maxLines: 1,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(flex: 3, child: button),
        ],
      ),
    );
  }
}

/// Label / value row used in summaries.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.value, this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: bold ? AppColors.text : AppColors.textMuted,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right,
                style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, fontSize: bold ? 17 : 14)),
          ),
        ],
      ),
    );
  }
}

/// Step progress bar: "Step 1 of 2 · Date, time and pet".
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.of, required this.label});

  final int step;
  final int of;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: step / of,
            minHeight: 6,
            backgroundColor: AppColors.surfaceMuted,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Text('Step $step of $of  ·  $label',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
      ],
    );
  }
}

/// Runs [action], shows a SnackBar with [success] or the error. Returns true on success.
Future<bool> runWithSnack(WidgetRef ref, BuildContext context, Future<void> Function() action,
    {String? success}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    if (success != null) messenger.showSnackBar(SnackBar(content: Text(success)));
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    return false;
  }
}

/// Asks before something that is hard to undo. Returns true when the user agrees.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool danger = true,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(
          style: danger ? TextButton.styleFrom(foregroundColor: AppColors.danger) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Quiet centred spinner for loading screens and lists.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
          if (label != null) ...[
            const SizedBox(height: Space.md),
            Text(label!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// Square icon tile used at the top of single-purpose screens
/// (reset password, email sent, link expired). [fg] sets the tone.
class IconTile extends StatelessWidget {
  const IconTile(this.icon,
      {super.key, this.fg = AppColors.primaryText, this.bg = AppColors.primaryLight, this.size = 56});

  final IconData icon;
  final Color fg;
  final Color bg;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Radii.lg)),
        child: Icon(icon, size: size * 0.46, color: fg),
      );
}
