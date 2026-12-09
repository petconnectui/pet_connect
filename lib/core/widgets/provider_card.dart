import 'package:flutter/material.dart';

import '../../app/colors.dart';
import '../../models/provider_profile.dart';
import '../utils/format.dart';
import 'common.dart';
import 'playful.dart';

/// Provider list card (screens 06, 07). [compact] = the smaller home-screen row.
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

    final cat = AppColors.category(p.category);
    if (compact) {
      return Bounce(
        onTap: onView,
        child: AppCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              LogoBadge(url: p.avatarUrl, name: p.businessName, size: 56, color: cat.fg),
              const SizedBox(width: 12),
              Expanded(child: _Details(p: p, meta: meta)),
              const SizedBox(width: 8),
              _SmallButton(label: actionLabel, onTap: onView),
            ],
          ),
        ),
      );
    }

    return Bounce(
      onTap: onView,
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 128,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CoverBanner(url: p.bannerUrl, height: 96, seed: p.businessName.length),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: cat.bg, borderRadius: BorderRadius.circular(20)),
                      child: Text(ProviderCategory.label(p.category),
                          style: TextStyle(color: cat.fg, fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                  ),
                  if (p.acceptingBookings)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: const Text('● Open today',
                            style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w800, fontSize: 11)),
                      ),
                    ),
                  Positioned(
                    left: 14,
                    bottom: 0,
                    child: LogoBadge(url: p.avatarUrl, name: p.businessName, size: 64, color: cat.fg),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Details(p: p, meta: meta),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.startingPrice > 0 ? 'From ${Fmt.tk(p.startingPrice)}' : '',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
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
      ),
    );
  }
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
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            if (p.isVerified) ...[
              const SizedBox(width: 4),
              const Icon(Icons.verified_rounded, size: 17, color: AppColors.mint),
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
              if (p.rating > 0) const Icon(Icons.star_rounded, size: 17, color: AppColors.sunny),
              const SizedBox(width: 2),
              Expanded(
                child: Text(meta,
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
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
      height: 36,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(label),
      ),
    );
  }
}
