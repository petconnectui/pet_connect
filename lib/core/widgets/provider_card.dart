import 'package:flutter/material.dart';

import '../../app/colors.dart';
import '../../models/provider_profile.dart';
import '../utils/format.dart';
import 'common.dart';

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

    return AppCard(
      onTap: onView,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              PhotoTile(url: p.photoUrl, size: compact ? 56 : 72, seed: p.businessName.length),
              if (!compact && p.acceptingBookings) ...[
                const SizedBox(height: 6),
                const Text('Open today',
                    style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(p.businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                    if (p.isVerified)
                      const Icon(Icons.verified_user, size: 16, color: AppColors.primary),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  p.description.isEmpty ? ProviderCategory.label(p.category) : p.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (p.rating > 0) const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF5A623)),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(meta, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      ),
                    ],
                  ),
                ],
                if (!compact) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.startingPrice > 0 ? 'From ${Fmt.tk(p.startingPrice)}' : '',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      _SmallButton(label: actionLabel, onTap: onView),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (compact) ...[
            const SizedBox(width: 8),
            Align(alignment: Alignment.center, child: _SmallButton(label: actionLabel, onTap: onView)),
          ],
        ],
      ),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(label),
      ),
    );
  }
}
