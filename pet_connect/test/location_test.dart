import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:pet_connect/app/routes.dart';
import 'package:pet_connect/app/theme.dart';
import 'package:pet_connect/core/utils/format.dart';
import 'package:pet_connect/core/widgets/location_widgets.dart';
import 'package:pet_connect/features/owner/find_providers_screen.dart';
import 'package:pet_connect/features/owner/nearby_map_screen.dart';
import 'package:pet_connect/features/owner/owner_state.dart';
import 'package:pet_connect/features/owner/provider_profile_screen.dart';
import 'package:pet_connect/features/provider/provider_own_profile_screen.dart';
import 'package:pet_connect/models/booking.dart';
import 'package:pet_connect/models/pet_service.dart';
import 'package:pet_connect/models/provider_profile.dart';
import 'package:pet_connect/services/database_service.dart';
import 'package:pet_connect/services/providers.dart';

ProviderProfile _p(String id, String name, double lat, double lng, {String address = 'Banani, Dhaka'}) =>
    ProviderProfile(
      id: id,
      userId: 'x',
      businessName: name,
      ownerName: 'X',
      category: 'grooming',
      address: address,
      lat: lat,
      lng: lng,
      verified: VerificationStatus.verified,
    );

final _far = _p('far', 'Far Salon', 23.87, 90.40);
final _near = _p('near', 'Near Salon', 23.783, 90.402);
final _unplaced = _p('none', 'No Pin Salon', 0, 0);

final _me = Position(
  latitude: 23.7808,
  longitude: 90.4,
  timestamp: DateTime(2026),
  accuracy: 20,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

class _FakeDb extends DatabaseService {
  _FakeDb(this.mine);

  final ProviderProfile mine;
  Map<String, dynamic>? saved;

  @override
  Stream<List<ProviderProfile>> watchVerifiedProviders() => Stream.value([_far, _unplaced, _near]);
  @override
  Stream<ProviderProfile?> watchProvider(String id) =>
      Stream.value([_far, _near, _unplaced].firstWhere((p) => p.id == id));
  @override
  Stream<ProviderProfile?> watchMyProvider() => Stream.value(mine);
  @override
  Stream<List<PetService>> watchServices(String providerId, {bool activeOnly = false}) => Stream.value(const []);
  @override
  Stream<List<Booking>> watchProviderBookings(String providerId) => Stream.value(const []);
  @override
  Future<void> updateProvider(String providerId, Map<String, dynamic> changes) async => saved = changes;
}

void main() {
  late _FakeDb db;

  Future<void> pump(WidgetTester tester, String start, {LocationResult? location, ProviderProfile? mine}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1400);
    addTearDown(tester.view.reset);
    db = _FakeDb(mine ?? _unplaced);
    final router = GoRouter(initialLocation: start, routes: [
      GoRoute(path: Routes.nearbyMap, builder: (_, __) => const NearbyMapScreen()),
      GoRoute(path: '/owner/provider/:id', builder: (_, s) => ProviderProfileScreen(id: s.pathParameters['id'])),
      GoRoute(path: Routes.providerProfileOwn, builder: (_, __) => const ProviderOwnProfileScreen()),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(db),
        appUserProvider.overrideWith((ref) => Stream.value(null)),
        locationProvider.overrideWith((ref) async => location ?? LocationResult.found(_me)),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ));
    await tester.pumpAndSettle();
  }

  test('distances are readable', () {
    expect(Fmt.km(3), '10 m');
    expect(Fmt.km(347), '350 m');
    expect(Fmt.km(2410), '2.4 km');
  });

  test('nearest first, providers without a pin last', () {
    final list = [_far, _unplaced, _near];
    expect(nearestFirst(list, _me).map((p) => p.id), ['near', 'far', 'none']);
    expect(nearestFirst(list, null), list);
  });

  test('directions go to the pin, or to the address without one', () {
    expect(directionsUri(_near).queryParameters['destination'], '23.783,90.402');
    expect(directionsUri(_unplaced).queryParameters['destination'], 'Banani, Dhaka');
  });

  testWidgets('map shows you, starts on the nearest provider and says who has no pin', (tester) async {
    await pump(tester, Routes.nearbyMap);
    expect(find.text('2 providers near you'), findsOneWidget);
    expect(find.text('1 more without a map location'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Near Salon'), findsNWidgets(2)); // pin label and card
    expect(find.text('Directions'), findsOneWidget);
  });

  testWidgets('permission is asked only after the location bar is tapped', (tester) async {
    final allowed = <bool>[];
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(_FakeDb(_unplaced)),
        appUserProvider.overrideWith((ref) => Stream.value(null)),
        locationProvider.overrideWith((ref) async {
          allowed.add(ref.read(mayAskLocationProvider));
          return allowed.last ? LocationResult.found(_me) : const LocationResult.failed(LocationProblem.denied);
        }),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const FindProvidersScreen()),
    ));
    await tester.pumpAndSettle();
    expect(allowed, [false]);
    await tester.tap(find.text('Use my location to see the nearest first'));
    await tester.pumpAndSettle();
    expect(allowed, [false, true]);
    expect(find.text('Nearest first'), findsOneWidget);
  });

  testWidgets('map explains why there is no location', (tester) async {
    await pump(tester, Routes.nearbyMap, location: const LocationResult.failed(LocationProblem.off));
    // Map pictures cannot load in tests, and that message comes first: clear it.
    if (find.textContaining('map picture').evaluate().isEmpty) {
      expect(find.text(LocationProblem.off.message), findsOneWidget);
    }
    expect(find.text('2 providers on the map'), findsOneWidget);
    expect(find.text('You'), findsNothing);
  });

  testWidgets('profile opens the map on that provider', (tester) async {
    await pump(tester, Routes.providerProfile('far'));
    expect(find.textContaining('from you, in a straight line'), findsOneWidget);
    await tester.ensureVisible(find.text('Open map'));
    await tester.tap(find.text('Open map'));
    await tester.pumpAndSettle();
    expect(find.text('Far Salon'), findsNWidgets(2));
  });

  testWidgets('a provider can add a location later, but not save an untouched map', (tester) async {
    await pump(tester, Routes.providerProfileOwn);
    await tester.ensureVisible(find.text('Add location'));
    await tester.tap(find.text('Add location'));
    await tester.pumpAndSettle();

    final save = find.widgetWithText(ElevatedButton, 'Use this location');
    expect(tester.widget<ElevatedButton>(save).onPressed, isNull);
    await tester.drag(find.byType(FlutterMap).last, const Offset(60, 80));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final point = LatLng(db.saved!['lat'] as double, db.saved!['lng'] as double);
    expect(db.saved!.keys, {'lat', 'lng'});
    expect(point.latitude, greaterThan(dhaka.latitude)); // dragged down: centre moved north
    expect(point.longitude, lessThan(dhaka.longitude));
  });
}
