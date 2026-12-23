import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../models/provider_profile.dart';
import '../utils/format.dart';
import 'common.dart';
import 'playful.dart';

/// Provider list card. [compact] = the smaller home-screen row.
class ProviderCard extends StatelessWidget {
  const ProviderCard({
    super.key,
    required this.provider,
    required this.onView,
    this.distanceMeters,
    this.compact = false,
    this.actionLabel = 'View profile',
  });

  final ProviderProfile provider;
  final VoidCallback onView;
  final double? distanceMeters;
  final bool compact;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    final meta = [
      if (p.rating > 0) '${p.rating.toStringAsFixed(1)} (${p.reviewCount})',
      if (distanceMeters != null) Fmt.km(distanceMeters!),
    ].join('  ·  ');

    if (compact) {
      return AppCard(
        onTap: onView,
        padding: const EdgeInsets.all(Space.md),
        child: Row(
          children: [
            LogoBadge(
              url: p.avatarUrl,
              name: p.businessName,
              size: 52,
              color: AppColors.category(p.category).bg,
            ),
            const SizedBox(width: Space.md),
            Expanded(child: _Details(p: p, meta: meta)),
            const SizedBox(width: Space.sm),
            if (p.startingPrice > 0)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('From', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  Text(Fmt.tk(p.startingPrice), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
            const SizedBox(width: Space.xs),
            const Icon(PhosphorIconsRegular.caretRight, size: 16, color: AppColors.textSubtle),
          ],
        ),
      );
    }

    return AppCard(
      onTap: onView,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 152,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CoverBanner(url: p.bannerUrl, height: 124, category: p.category),
                Positioned(
                  left: Space.lg,
                  bottom: 0,
                  child: LogoBadge(
                      url: p.avatarUrl, name: p.businessName, size: 56, color: AppColors.category(p.category).bg),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Details(p: p, meta: meta),
                const SizedBox(height: Space.sm),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    _Tag(ProviderCategory.label(p.category)),
                    for (final t in p.specialistFor) _Tag('${t.single} specialist', tone: AppColors.accent),
                    if (p.acceptingBookings) const _Tag('Taking bookings', tone: AppColors.success),
                  ],
                ),
                const SizedBox(height: Space.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.startingPrice > 0 ? 'From ${Fmt.tk(p.startingPrice)}' : '',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    _SmallButton(label: actionLabel, onTap: onView),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.tone = AppColors.textMuted});

  final String text;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(text, style: TextStyle(color: tone, fontWeight: FontWeight.w500, fontSize: 12)),
      );
}

class _Details extends StatelessWidget {
  const _Details({required this.p, required this.meta});

  final ProviderProfile p;
  final String meta;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(p.businessName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            if (p.isVerified) ...[
              const SizedBox(width: 4),
              const Icon(PhosphorIconsFill.sealCheck, size: 15, color: AppColors.primaryText),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          p.description.isEmpty ? ProviderCategory.label(p.category) : p.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              if (p.rating > 0) const Icon(PhosphorIconsFill.star, size: 14, color: AppColors.rating),
              const SizedBox(width: 4),
              Expanded(
                child: Text(meta,
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
        ),
        child: Text(label),
      ),
    );
  }
}
