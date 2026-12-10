import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/playful.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';

/// "Make it yours": a provider (or an admin, for demo businesses) sets the
/// logo, cover banner and photo gallery. Every change saves right away.
Future<void> showBrandingEditor(BuildContext context, ProviderProfile provider) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      builder: (_) => _BrandingEditor(providerId: provider.id, initial: provider),
    );

class _BrandingEditor extends ConsumerStatefulWidget {
  const _BrandingEditor({required this.providerId, required this.initial});

  final String providerId;
  final ProviderProfile initial;

  @override
  ConsumerState<_BrandingEditor> createState() => _BrandingEditorState();
}

class _BrandingEditorState extends ConsumerState<_BrandingEditor> {
  static const maxGallery = 10;
  String? _busy; // 'logo' | 'cover' | 'gallery'

  Future<void> _upload(String what, ProviderProfile p) async {
    final file = await pickPhoto(maxWidth: what == 'logo' ? 600 : 1600);
    if (file == null || !mounted) return;
    setState(() => _busy = what);
    await runWithSnack(ref, context, () async {
      final url = await ref.read(storageServiceProvider).uploadMedia(file, folder: 'brand');
      final db = ref.read(databaseServiceProvider);
      await db.updateProvider(
          p.id,
          switch (what) {
            'logo' => {'logo_url': url},
            'cover' => {'cover_url': url},
            _ => {
                'gallery': [...p.gallery, url]
              },
          });
    },
        success: switch (what) {
          'logo' => 'Logo updated',
          'cover' => 'Cover updated',
          _ => 'Photo added',
        });
    if (mounted) setState(() => _busy = null);
  }

  Future<void> _remove(ProviderProfile p, String url) async {
    await runWithSnack(
      ref,
      context,
      () => ref
          .read(databaseServiceProvider)
          .updateProvider(p.id, {'gallery': p.gallery.where((u) => u != url).toList()}),
      success: 'Photo removed',
    );
  }

  Future<void> _clear(ProviderProfile p, String column) => runWithSnack(
        ref,
        context,
        () => ref.read(databaseServiceProvider).updateProvider(p.id, {column: null}),
        success: 'Removed',
      );

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(providerByIdProvider(widget.providerId)).valueOrNull ?? widget.initial;
    final canAdd = p.gallery.length < maxGallery && _busy == null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).padding.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Brand your business', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('Pet owners see these on your business page and in search.',
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 16),

            // Cover + logo preview, exactly like the business page.
            SizedBox(
              height: 200,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CoverBanner(url: p.bannerUrl, height: 160, radius: 22, seed: p.businessName.length),
                  if (_busy == 'cover')
                    const Positioned.fill(
                      bottom: 40,
                      child: Center(child: CircularProgressIndicator(color: Colors.white)),
                    ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: EditBubble(
                      label: p.coverUrl == null ? 'Add cover' : 'Change cover',
                      onTap: () => _busy == null ? _upload('cover', p) : null,
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: 0,
                    child: _busy == 'logo'
                        ? const SizedBox(width: 84, height: 84, child: Center(child: CircularProgressIndicator()))
                        : LogoBadge(
                            url: p.avatarUrl,
                            name: p.businessName,
                            size: 84,
                            color: AppColors.category(p.category).fg,
                            onEdit: () => _busy == null ? _upload('logo', p) : null,
                          ),
                  ),
                  Positioned(
                    left: 112,
                    right: 0,
                    bottom: 8,
                    child: Text(p.businessName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (p.logoUrl != null)
                  TextButton.icon(
                    onPressed: () => _clear(p, 'logo_url'),
                    icon: const Icon(PhosphorIconsRegular.trash, size: 18),
                    label: const Text('Remove logo'),
                  ),
                if (p.coverUrl != null)
                  TextButton.icon(
                    onPressed: () => _clear(p, 'cover_url'),
                    icon: const Icon(PhosphorIconsRegular.trash, size: 18),
                    label: const Text('Remove cover'),
                  ),
              ],
            ),
            SectionHeader(title: 'Photo gallery  ${p.gallery.length}/$maxGallery'),
            const Text('Show your shop, your team and happy pets. Tap a photo to see it big.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 12),
            if (_busy == 'gallery') const LinearProgressIndicator(),
            GalleryStrip(
              urls: p.gallery,
              onAdd: canAdd ? () => _upload('gallery', p) : null,
              onRemove: (u) => _remove(p, u),
            ),
            const SizedBox(height: 18),
            const AppCard(
              color: AppColors.surfaceMuted,
              borderColor: AppColors.surfaceMuted,
              child: Row(
                children: [
                  Icon(PhosphorIconsRegular.lightbulb, color: AppColors.textMuted, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tips: use a square picture for the logo and a wide, bright photo for the cover.',
                      style: TextStyle(fontSize: 13),
                    ),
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
