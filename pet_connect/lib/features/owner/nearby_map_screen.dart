import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/location_widgets.dart';
import '../../core/widgets/playful.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'owner_state.dart';

/// Screen 10: Nearby map. Open it with [Routes.mapOf] to start on one provider.
class NearbyMapScreen extends ConsumerStatefulWidget {
  const NearbyMapScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<NearbyMapScreen> createState() => _NearbyMapScreenState();
}

class _NearbyMapScreenState extends ConsumerState<NearbyMapScreen> {
  final _map = MapController();
  final _resetTiles = StreamController<void>.broadcast();
  String? _selectedId;
  bool _cardClosed = false;
  bool _ready = false;
  bool _userMoved = false;
  bool _locating = false;
  int _tileErrors = 0;
  String _framed = '';

  @override
  void dispose() {
    _resetTiles.close();
    _map.dispose();
    super.dispose();
  }

  /// Shows everything that matters, until the user moves the map themself.
  void _frame(List<ProviderProfile> pins, Position? me, ProviderProfile? focus) {
    if (!_ready || _userMoved) return;
    final key = '${focus?.id}|${me?.latitude},${me?.longitude}|${pins.map((p) => p.id).join(',')}';
    if (key == _framed) return;
    _framed = key;

    // A provider far away (e.g. another city) would zoom the map out too far.
    bool near(ProviderProfile p) => (distanceTo(me, p) ?? 0) < 50000;
    final here = me == null ? null : LatLng(me.latitude, me.longitude);
    final points = focus != null
        ? [focus.point, if (here != null && near(focus)) here]
        : here != null
            ? [here, ...pins.where(near).take(3).map((p) => p.point)]
            : [for (final p in pins) p.point];
    if (points.isEmpty) return;
    if (points.toSet().length == 1) {
      _map.move(points.first, 15);
      return;
    }
    final h = _map.camera.nonRotatedSize.y;
    _map.fitCamera(CameraFit.coordinates(
      coordinates: points,
      maxZoom: 15,
      padding: EdgeInsets.fromLTRB(56, math.min(190, h * 0.25), 56, math.min(290, h * 0.42)),
    ));
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final pos = await requestLocation(context, ref);
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos == null) return;
    _userMoved = true;
    _map.move(LatLng(pos.latitude, pos.longitude), 15);
  }

  void _tileFailed() => WidgetsBinding.instance.addPostFrameCallback((_) {
        // One missing tile is normal; several mean there is no connection.
        if (mounted && _tileErrors < 4) setState(() => _tileErrors++);
      });

  void _retryTiles() {
    setState(() => _tileErrors = 0);
    _resetTiles.add(null);
  }

  @override
  Widget build(BuildContext context) {
    final focusId = GoRouterState.of(context).uri.queryParameters['provider'];
    final focus = focusId == null ? null : ref.watch(providerByIdProvider(focusId)).valueOrNull;
    final results = ref.watch(filteredProvidersProvider);
    final location = ref.watch(locationProvider);
    final me = location.valueOrNull?.position;

    final list = results.valueOrNull ?? const <ProviderProfile>[];
    // The provider we came from is always shown, even if a filter hides it.
    final pins = [
      if (focus != null && focus.hasLocation && list.every((p) => p.id != focus.id)) focus,
      ...list.where((p) => p.hasLocation),
    ];
    final unplaced = list.where((p) => !p.hasLocation).length;
    final selected = pins.where((p) => p.id == _selectedId).firstOrNull ??
        pins.where((p) => p.id == focusId).firstOrNull ??
        pins.firstOrNull;
    final open = _cardClosed ? null : selected;

    // Wait for the focused provider, so the map does not jump twice.
    if (focusId == null || focus != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _frame(pins, me, focus != null && focus.hasLocation ? focus : null);
      });
    }

    final problem = location.isLoading ? null : location.valueOrNull?.problem;
    final notice = results.hasError
        ? _Notice(
            icon: PhosphorIconsRegular.warningCircle,
            text: 'Could not load the providers.',
            action: 'Try again',
            onTap: () => ref.invalidate(verifiedProvidersProvider),
          )
        : _tileErrors >= 4
            ? _Notice(
                icon: PhosphorIconsRegular.wifiSlash,
                text: 'The map picture could not load. Check your internet.',
                action: 'Try again',
                onTap: _retryTiles,
              )
            : results.hasValue && pins.isEmpty
                ? _Notice(
                    icon: PhosphorIconsRegular.magnifyingGlassMinus,
                    text: list.isEmpty
                        ? 'No providers match your search or filters.'
                        : 'These providers have not added a map location yet.',
                    action: list.isEmpty ? 'Clear' : null,
                    onTap: () => ref.read(providerFilterProvider.notifier).state = const ProviderFilter(),
                  )
                : problem != null
                    ? _Notice(
                        icon: PhosphorIconsRegular.gpsSlash,
                        text: problem.message,
                        action: canOpenLocationFix(problem)
                            ? 'Open settings'
                            : problem == LocationProblem.denied
                                ? 'Allow'
                                : 'Try again',
                        onTap: () => canOpenLocationFix(problem)
                            ? openLocationFix(ProviderScope.containerOf(context, listen: false), problem)
                            : _locate(),
                      )
                    : null;

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: focus != null && focus.hasLocation ? focus.point : dhaka,
              initialZoom: 12.5,
              minZoom: 3,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              onMapReady: () => setState(() => _ready = true),
              onPositionChanged: (_, gesture) {
                if (gesture) _userMoved = true;
              },
              onTap: (_, __) => setState(() => _cardClosed = true),
            ),
            children: [
              OsmTiles(onError: _tileFailed, reset: _resetTiles.stream),
              if (me != null)
                CircleLayer(circles: [
                  CircleMarker(
                    point: LatLng(me.latitude, me.longitude),
                    radius: math.min(me.accuracy, 2000),
                    useRadiusInMeter: true,
                    color: const Color(0x221D6FE0),
                    borderColor: const Color(0x661D6FE0),
                    borderStrokeWidth: 1,
                  ),
                ]),
              MarkerLayer(
                markers: [
                  if (me != null) youMarker(LatLng(me.latitude, me.longitude)),
                  // The selected pin is last, so it is drawn on top.
                  for (final p in [...pins.where((p) => p.id != open?.id), if (open != null) open])
                    providerMarker(
                      p,
                      selected: p.id == open?.id,
                      onTap: () => setState(() {
                        _selectedId = p.id;
                        _cardClosed = false;
                      }),
                    ),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                children: [
                  Row(
                    children: [
                      MapButton(
                        label: 'Back',
                        icon: PhosphorIconsRegular.arrowLeft,
                        onTap: () => context.canPop() ? context.pop() : context.go(Routes.ownerExplore),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Header(
                          title: location.isLoading && me == null
                              ? 'Finding your location...'
                              : '${pins.length} ${pins.length == 1 ? 'provider' : 'providers'} '
                                  '${me == null ? 'on the map' : 'near you'}',
                          subtitle: unplaced == 0 ? null : '$unplaced more without a map location',
                        ),
                      ),
                      const SizedBox(width: 10),
                      MapButton(
                        label: 'Filters',
                        icon: PhosphorIconsRegular.slidersHorizontal,
                        onTap: () async {
                          await context.push(Routes.filters);
                          _userMoved = false; // show the new results
                          if (mounted) setState(() {});
                        },
                      ),
                    ],
                  ),
                  if (notice != null) ...[const SizedBox(height: Space.md), notice],
                ],
              ),
            ),
          ),
          Positioned(
            left: Space.lg,
            right: Space.lg,
            bottom: Space.lg,
            child: SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: 1,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Expanded(
                          child: Align(alignment: Alignment.bottomLeft, child: OsmCredit()),
                        ),
                        const SizedBox(width: Space.sm),
                        MapButton(
                          label: 'Go to my location',
                          icon: me == null ? PhosphorIconsRegular.crosshair : PhosphorIconsFill.crosshair,
                          busy: _locating,
                          onTap: _locate,
                        ),
                      ],
                    ),
                    if (open != null) ...[
                      const SizedBox(height: Space.md),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: _ProviderPanel(provider: open, distance: distanceTo(me, open)),
                      ),
                    ],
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

class _Header extends StatelessWidget {
  const _Header({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: Space.lg, vertical: subtitle == null ? 14 : 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Radii.xl),
          boxShadow: AppColors.floatingShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (subtitle != null)
              Text(subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      );
}

/// One message under the header, with the button that fixes it.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, this.action, required this.onTap});

  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primaryText),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
              if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
            ],
          ),
        ),
      );
}

class _ProviderPanel extends StatelessWidget {
  const _ProviderPanel({required this.provider, required this.distance});

  final ProviderProfile provider;
  final double? distance;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              LogoBadge(url: p.avatarUrl, name: p.businessName, size: 60, color: AppColors.category(p.category).bg),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.businessName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        ProviderCategory.label(p.category),
                        if (!p.acceptingBookings) 'bookings paused',
                        if (p.address.isNotEmpty) p.address,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    RatingLine(rating: p.rating, count: p.reviewCount, distanceMeters: distance),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => openDirections(context, p),
                  icon: const Icon(PhosphorIconsRegular.navigationArrow, size: 18),
                  label: const FitLabel('Directions'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => context.push(Routes.providerProfile(p.id)),
                  child: const FitLabel('View profile'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
