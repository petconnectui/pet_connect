import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/colors.dart';
import '../../features/owner/owner_state.dart';
import '../../models/provider_profile.dart';
import 'common.dart';

/// Where maps open when nothing else is known.
const dhaka = LatLng(23.7808, 90.4000);

extension ProviderPoint on ProviderProfile {
  LatLng get point => LatLng(lat, lng);

  /// Google Maps can route to the pin, or to the written address without one.
  bool get hasDirections => hasLocation || address.isNotEmpty;
}

// ------------------------------------------------------------------ asking for location

/// Opens the phone setting that fixes [problem], then checks again when the user comes back.
Future<void> openLocationFix(ProviderContainer container, LocationProblem problem) async {
  late final AppLifecycleListener listener;
  listener = AppLifecycleListener(onResume: () {
    listener.dispose();
    container.invalidate(locationProvider);
  });
  final opened =
      problem == LocationProblem.off ? await Geolocator.openLocationSettings() : await Geolocator.openAppSettings();
  if (!opened) listener.dispose();
}

/// True when the app itself can open the setting (browsers do not allow it).
bool canOpenLocationFix(LocationProblem? p) => !kIsWeb && (p == LocationProblem.off || p == LocationProblem.blocked);

/// Asks for the location now. If that fails, says why and offers the fix.
Future<Position?> requestLocation(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  ref.read(mayAskLocationProvider.notifier).state = true;
  ref.invalidate(locationProvider);
  final result = await container.read(locationProvider.future);
  final problem = result.problem;
  if (problem != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(problem.message),
        action: canOpenLocationFix(problem)
            ? SnackBarAction(label: 'Open settings', onPressed: () => openLocationFix(container, problem))
            : null,
      ));
  }
  return result.position;
}

/// Opens directions to [p] in Google Maps (the app on phones, a new tab on the web).
Future<void> openDirections(BuildContext context, ProviderProfile p) async {
  final messenger = ScaffoldMessenger.of(context);
  final uri = directionsUri(p);
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) messenger.showSnackBar(const SnackBar(content: Text('Could not open Google Maps.')));
}

Uri directionsUri(ProviderProfile p) => Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': p.hasLocation ? '${p.lat},${p.lng}' : p.address,
    });

// ------------------------------------------------------------------ map pieces

/// The OpenStreetMap background (no API key needed).
class OsmTiles extends StatelessWidget {
  const OsmTiles({super.key, this.onError, this.reset});

  final VoidCallback? onError;
  final Stream<void>? reset;

  @override
  Widget build(BuildContext context) => TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'io.petconnect.app',
        maxNativeZoom: 19,
        evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
        errorTileCallback: (_, __, ___) => onError?.call(),
        reset: reset,
      );
}

/// Credit required by OpenStreetMap. Keep it visible on every map.
class OsmCredit extends StatelessWidget {
  const OsmCredit({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        link: true,
        child: GestureDetector(
          onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('© OpenStreetMap contributors',
                textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 11, color: AppColors.text)),
          ),
        ),
      );
}

/// Map pin whose tip is at the bottom centre. Purple when selected.
class MapPin extends StatelessWidget {
  const MapPin({super.key, this.category, this.selected = false, this.size = 48});

  final String? category;
  final bool selected;
  final double size;

  static IconData icon(String? category) => switch (category) {
        ProviderCategory.grooming => PhosphorIconsFill.scissors,
        ProviderCategory.vet => PhosphorIconsFill.firstAidKit,
        ProviderCategory.sitting => PhosphorIconsFill.house,
        ProviderCategory.daycare => PhosphorIconsFill.sun,
        ProviderCategory.walking => PhosphorIconsFill.personSimpleWalk,
        ProviderCategory.training => PhosphorIconsFill.graduationCap,
        _ => PhosphorIconsFill.pawPrint,
      };

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.primaryText;
    return SizedBox.square(
      dimension: size,
      child: Transform.translate(
        offset: Offset(0, size * 0.07), // the glyph has a small gap under its tip
        child: Stack(
          alignment: const Alignment(0, -0.3),
          children: [
            Icon(PhosphorIconsFill.mapPin,
                size: size, color: color, shadows: const [Shadow(color: Colors.white, blurRadius: 8)]),
            Container(
              width: size * 0.5,
              height: size * 0.5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon(category), size: size * 0.34, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

/// Blue dot for the user, with a "You" label.
Marker youMarker(LatLng point) => Marker(
      point: point,
      width: 60,
      height: 64,
      child: Semantics(
        label: 'Your location',
        excludeSemantics: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: const Color(0xFF1D6FE0),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: AppColors.softShadow,
              ),
            ),
            const SizedBox(
              height: 20,
              child: _MapLabel('You', color: Color(0xFF1D6FE0)),
            ),
          ],
        ),
      ),
    );

/// A pin, with the business name above it when selected.
Marker providerMarker(ProviderProfile p, {required bool selected, required VoidCallback onTap}) => Marker(
      point: p.point,
      width: selected ? 190 : 48,
      height: selected ? 80 : 48,
      alignment: Alignment.topCenter,
      child: Semantics(
        button: true,
        selected: selected,
        label: p.businessName,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (selected) SizedBox(height: 24, child: _MapLabel(p.businessName, color: AppColors.accent)),
              MapPin(category: p.category, selected: selected, size: selected ? 56 : 48),
            ],
          ),
        ),
      ),
    );

class _MapLabel extends StatelessWidget {
  const _MapLabel(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Radii.pill),
          boxShadow: AppColors.softShadow,
        ),
        // widthFactor 1: the pill is only as wide as its text.
        child: Center(
          widthFactor: 1,
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w700, color: color)),
        ),
      );
}

/// Small still map with one pin. Tap to open the full map.
class MapPreview extends StatelessWidget {
  const MapPreview({super.key, required this.point, this.category, this.onTap, this.height = 160});

  final LatLng point;
  final String? category;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        label: onTap == null ? 'Map' : 'Open map',
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              FlutterMap(
                key: ValueKey(point),
                options: MapOptions(
                  initialCenter: point,
                  initialZoom: 15,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [
                  const OsmTiles(),
                  MarkerLayer(markers: [
                    Marker(
                      point: point,
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: MapPin(category: category),
                    ),
                  ]),
                ],
              ),
              if (onTap != null)
                Positioned.fill(child: Material(type: MaterialType.transparency, child: InkWell(onTap: onTap))),
              const Positioned(right: 6, bottom: 6, child: OsmCredit()),
            ],
          ),
        ),
      );
}

/// White round button that floats over a map.
class MapButton extends StatelessWidget {
  const MapButton({super.key, required this.label, required this.icon, required this.onTap, this.busy = false});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        child: IconButton(
          tooltip: label,
          icon: busy
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
              : Icon(icon),
          onPressed: busy ? null : onTap,
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
      );
}

// ------------------------------------------------------------------ choosing a place

/// Opens a full-screen map to place a pin. Null when the user goes back.
Future<LatLng?> pickLocation(BuildContext context, {LatLng? initial}) =>
    Navigator.of(context, rootNavigator: true).push<LatLng>(
      MaterialPageRoute(builder: (_) => LocationPickerScreen(initial: initial)),
    );

/// The pin stays in the middle; the user moves the map under it.
class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({super.key, this.initial});

  final LatLng? initial;

  @override
  ConsumerState<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  final _map = MapController();
  bool _chosen = false; // stops someone saving the default map centre by accident
  bool _locating = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final pos = await requestLocation(context, ref);
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (pos != null) _chosen = true;
    });
    if (pos != null) _map.move(LatLng(pos.latitude, pos.longitude), 17);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set business location')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: widget.initial ?? dhaka,
              initialZoom: widget.initial == null ? 12.5 : 17,
              minZoom: 3,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              onTap: (_, point) {
                _map.move(point, _map.camera.zoom);
                if (!_chosen) setState(() => _chosen = true);
              },
              onPositionChanged: (_, gesture) {
                if (gesture && !_chosen) setState(() => _chosen = true);
              },
            ),
            children: const [OsmTiles()],
          ),
          // Bottom of the pin sits exactly on the map centre.
          const Center(
            child: IgnorePointer(
              child: Padding(padding: EdgeInsets.only(bottom: 56), child: MapPin(selected: true, size: 56)),
            ),
          ),
          const Positioned(left: 8, bottom: 8, child: OsmCredit()),
          Positioned(
            right: Space.lg,
            bottom: Space.lg,
            child: MapButton(
              label: 'Go to my location',
              icon: PhosphorIconsRegular.crosshair,
              busy: _locating,
              onTap: _locate,
            ),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: AppColors.surface,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.lg, Space.screen, Space.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Drag the map, or tap your business, to place the pin.',
                    textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: Space.md),
                ElevatedButton(
                  onPressed: _chosen ? () => Navigator.pop(context, _map.camera.center) : null,
                  child: const FitLabel('Use this location'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
