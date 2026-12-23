import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../utils/format.dart';
import 'motion.dart';

/// Selectable box: dates, times, service types. Orange when selected,
/// struck through by the caller when disabled.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.disabled = false,
    this.semanticLabel,
    this.padding = const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 13),
  });

  final bool selected;
  final bool disabled;
  final VoidCallback onTap;
  final Widget child;
  final String? semanticLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tap = disabled
        ? null
        : () {
            tapFeedback();
            onTap();
          };
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: !disabled,
      label: semanticLabel,
      onTap: semanticLabel == null ? null : tap,
      excludeSemantics: semanticLabel != null,
      child: Press(
          enabled: !disabled,
          scale: 0.93,
          child: Material(
            color: selected
                ? AppColors.primary
                : disabled
                    ? AppColors.surfaceMuted
                    : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.md),
              side: BorderSide(
                color: selected
                    ? AppColors.primary
                    : disabled
                        ? AppColors.surfaceMuted
                        : AppColors.borderStrong,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: tap,
              child: Padding(padding: padding, child: Center(widthFactor: 1, heightFactor: 1, child: child)),
            ),
          )),
    );
  }
}

/// Radio mark used in selectable rows.
class RadioMark extends StatelessWidget {
  const RadioMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) => Icon(
        selected ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle,
        color: selected ? AppColors.primaryText : AppColors.textSubtle,
        size: 24,
      );
}

/// Small calendar block: month over day.
class DateBlock extends StatelessWidget {
  const DateBlock({super.key, required this.date, this.color = AppColors.primaryLight});

  final DateTime date;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 56),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(Radii.md)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(Fmt.month(date),
                style: const TextStyle(
                    fontSize: 12, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.primaryText)),
            Text('${date.day}',
                style: const TextStyle(fontSize: 22, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.text)),
          ],
        ),
      );
}

/// Star and score, or "No reviews yet" instead of a misleading 0.0.
class RatingLine extends StatelessWidget {
  const RatingLine({super.key, required this.rating, required this.count, this.distanceMeters});

  final double rating;
  final int count;
  final double? distanceMeters;

  @override
  Widget build(BuildContext context) {
    final rated = rating > 0;
    return Row(
      children: [
        if (rated) ...[
          const Icon(PhosphorIconsFill.star, size: 15, color: AppColors.rating),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            [
              rated ? '${rating.toStringAsFixed(1)} ($count)' : 'No reviews yet',
              if (distanceMeters != null) Fmt.km(distanceMeters!),
            ].join('  ·  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

/// Lays [children] out in equal columns: as many as fit at [minWidth], up to
/// [maxColumns]. One column on phones when [minWidth] is large.
class ColumnsWrap extends StatelessWidget {
  const ColumnsWrap({
    super.key,
    required this.children,
    required this.minWidth,
    this.maxColumns = 2,
    this.spacing = Space.md,
  });

  final List<Widget> children;
  final double minWidth;
  final int maxColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final cols = ((box.maxWidth + spacing) / (minWidth + spacing)).floor().clamp(1, maxColumns);
          final width = (box.maxWidth - spacing * (cols - 1)) / cols;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [for (final c in children) SizedBox(width: width, child: c)],
          );
        },
      );
}
