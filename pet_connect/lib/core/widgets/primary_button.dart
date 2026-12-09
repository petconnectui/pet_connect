import 'package:flutter/material.dart';

import '../../app/colors.dart';

/// Full-width action button.
/// Primary = solid orange with charcoal text. [secondary] = outlined neutral.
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
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: secondary
          ? OutlinedButton(onPressed: loading ? null : onPressed, child: child)
          : ElevatedButton(
              onPressed: loading ? null : onPressed,
              style: loading
                  ? ElevatedButton.styleFrom(
                      disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.7),
                      disabledForegroundColor: AppColors.onPrimary,
                    )
                  : null,
              child: child,
            ),
    );
  }
}
