import 'package:flutter/material.dart';

import '../../app/colors.dart';
import 'doodles.dart';
import 'motion.dart';

/// Full-width action button.
/// Primary = solid orange with charcoal text and a paw. [secondary] = outlined neutral.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.secondary = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool secondary;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = secondary ? AppColors.text : AppColors.onPrimary;
    final child = loading
        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );
    final withPaw = Row(
      children: [
        const SizedBox(width: 40),
        Expanded(child: Center(child: child)),
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: DoodleMark(Doodle.paw,
              size: 22, color: onPressed == null ? AppColors.textSubtle : AppColors.primaryText, turn: 0.2),
        ),
      ],
    );
    final tap = onPressed == null || loading
        ? null
        : () {
            tapFeedback();
            onPressed!();
          };
    return Press(
        enabled: tap != null,
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: secondary
              ? OutlinedButton(onPressed: tap, child: child)
              : ElevatedButton(
                  onPressed: tap,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    disabledBackgroundColor: loading ? AppColors.primary.withValues(alpha: 0.7) : null,
                    disabledForegroundColor: loading ? AppColors.onPrimary : null,
                  ),
                  child: withPaw,
                ),
        ));
  }
}
