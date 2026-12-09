import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../models/provider_profile.dart';
import 'owner_state.dart';

/// Screen 10: Nearby map (OpenStreetMap, no API key needed).
class NearbyMapScreen extends ConsumerStatefulWidget {
  const NearbyMapScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<NearbyMapScreen> createState() => _NearbyMapScreenState();
}

class _NearbyMapScreenState extends ConsumerState<NearbyMapScreen> {
  static const _dhaka = LatLng(23.7808, 90.4000);
  ProviderProfile? _selected;

  @override
  Widget build(BuildContext context) {
    final providers = ref.watch(filteredProvidersProvider).valueOrNull ?? const <ProviderProfile>[];
    final me = ref.watch(myLocationProvider).valueOrNull;
    final withLocation = providers.where((p) => p.hasLocation).toList();
    final center = me != null ? LatLng(me.latitude, me.longitude) : _dhaka;
    final selected = _selected ?? withLocation.firstOrNull;

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: center,
              initialZoom: 12.5,
              onTap: (_, __) => setState(() => _selected = null),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'io.petconnect.app',
              ),
              MarkerLayer(
                markers: [
                  if (me != null)
                    Marker(
                      point: LatLng(me.latitude, me.longitude),
                      width: 22,
                      height: 22,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
                  for (final p in withLocation)
                    Marker(
                      point: LatLng(p.lat, p.lng),
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onTap: () => setState(() => _selected = p),
                        child: Icon(
                          Icons.location_on,
                          size: 44,
                          color: selected?.id == p.id ? AppColors.accent : AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const RichAttributionWidget(
                attributions: [TextSourceAttribution('OpenStreetMap contributors')],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _RoundButton(icon: Icons.arrow_back, onTap: () => context.pop()),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
                      ),
                      child: Text(
                        me == null ? 'Dhaka  ·  location off' : 'Near you  ·  ${withLocation.length} providers',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _RoundButton(icon: Icons.tune, onTap: () => context.push(Routes.filters)),
                ],
              ),
            ),
          ),
          if (selected != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: SafeArea(
                child: AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          PhotoTile(url: selected.photoUrl, size: 64, seed: selected.businessName.length),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(selected.businessName,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                                Text(
                                  [
                                    '★ ${selected.rating.toStringAsFixed(1)} (${selected.reviewCount})',
                                    if (distanceTo(me, selected) != null) Fmt.km(distanceTo(me, selected)!),
                                  ].join('  ·  '),
                                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                ),
                                if (selected.acceptingBookings)
                                  const Text('Open today',
                                      style: TextStyle(
                                          fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => context.push(Routes.providerProfile(selected.id)),
                          child: const Text('View profile'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        child: IconButton(icon: Icon(icon), onPressed: onTap),
      );
}
