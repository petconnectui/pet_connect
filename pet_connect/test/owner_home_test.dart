import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pet_connect/app/routes.dart';
import 'package:pet_connect/app/theme.dart';
import 'package:pet_connect/features/owner/owner_home_screen.dart';
import 'package:pet_connect/features/owner/owner_state.dart';
import 'package:pet_connect/models/app_user.dart';
import 'package:pet_connect/models/booking.dart';
import 'package:pet_connect/models/pet.dart';
import 'package:pet_connect/models/provider_profile.dart';
import 'package:pet_connect/services/providers.dart';

Booking _booking(String service, DateTime date, BookingStatus status) => Booking(
      ownerName: 'Test Owner',
      providerId: 'p1',
      providerName: 'Test Salon',
      petId: null,
      petName: 'Rex',
      serviceId: null,
      serviceName: service,
      price: 100,
      date: date,
      time: '10:00 AM',
      status: status,
    );

void main() {
  late ProviderContainer container;
  late GoRouter router;

  Future<void> pumpHome(WidgetTester tester, {List<Booking> bookings = const [], List<Pet> pets = const []}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2400);
    addTearDown(tester.view.reset);
    container = ProviderContainer(overrides: [
      appUserProvider.overrideWith((ref) =>
          Stream.value(const AppUser(id: 'u', name: 'Test Owner', email: 't@example.com', role: UserRole.owner))),
      verifiedProvidersProvider.overrideWith((ref) => Stream.value(const [
            ProviderProfile(
                id: 'p1',
                userId: 'x',
                businessName: 'Test Salon',
                ownerName: 'X',
                category: 'grooming',
                description: 'Baths'),
          ])),
      myLocationProvider.overrideWith((ref) async => null),
      myBookingsProvider.overrideWith((ref) => Stream.value(bookings)),
      myPetsProvider.overrideWith((ref) => Stream.value(pets)),
    ]);
    addTearDown(container.dispose);
    GoRoute stub(String path) => GoRoute(path: path, builder: (_, __) => Scaffold(body: Text('at $path')));
    router = GoRouter(initialLocation: Routes.ownerHome, routes: [
      GoRoute(path: Routes.ownerHome, builder: (_, __) => const OwnerHomeScreen()),
      stub(Routes.ownerExplore),
      stub(Routes.ownerBookings),
      stub(Routes.ownerProfile),
      stub(Routes.myPets),
      stub(Routes.ownerSearch),
      stub(Routes.notifications),
      stub(Routes.providerProfile('p1')),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tapExpect(WidgetTester tester, Finder target, String path) async {
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(find.text('at $path'), findsOneWidget);
    router.go(Routes.ownerHome);
    await tester.pumpAndSettle();
  }

  testWidgets('every Home control opens its screen', (tester) async {
    await pumpHome(tester);
    expect(find.text('Hello, Test'), findsOneWidget);
    await tapExpect(tester, find.byTooltip('Notifications'), Routes.notifications);
    await tapExpect(tester, find.bySemanticsLabel('Your profile'), Routes.ownerProfile);
    await tapExpect(tester, find.text('Search providers by name'), Routes.ownerSearch);
    await tapExpect(tester, find.text('Book a visit'), Routes.ownerExplore);
    await tapExpect(tester, find.text('Manage'), Routes.myPets);
    await tapExpect(tester, find.text('Bookings'), Routes.ownerBookings);
    await tapExpect(tester, find.text('See all'), Routes.ownerExplore);
    await tapExpect(tester, find.text('Test Salon'), Routes.providerProfile('p1'));
  });

  testWidgets('screen readers can use the profile, search and pet buttons', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester, pets: const [Pet(id: 'a', name: 'Rex', breed: '')]);
    for (final label in ['Your profile', 'Search providers', 'Rex']) {
      expect(tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true));
    }
    handle.dispose();
  });

  testWidgets('service tiles set the Explore filter', (tester) async {
    await pumpHome(tester);
    for (final c in ProviderCategory.all) {
      await tapExpect(tester, find.text(ProviderCategory.label(c)), Routes.ownerExplore);
      expect(container.read(providerFilterProvider).category, c);
    }
    container.read(providerFilterProvider.notifier).state = const ProviderFilter();
    await tapExpect(tester, find.text('Vets and vaccines'), Routes.ownerExplore);
    expect(container.read(providerFilterProvider).category, ProviderCategory.vet);
  });

  testWidgets('shows the soonest real visit, not past or closed ones', (tester) async {
    final now = DateTime.now();
    await pumpHome(tester, pets: const [
      Pet(id: 'a', name: 'Rex', breed: '')
    ], bookings: [
      _booking('Later visit', now.add(const Duration(days: 9)), BookingStatus.pending),
      _booking('Soonest visit', now.add(const Duration(days: 2)), BookingStatus.accepted),
      _booking('Old request', now.subtract(const Duration(days: 4)), BookingStatus.pending),
      _booking('Cancelled visit', now.add(const Duration(days: 1)), BookingStatus.cancelled),
    ]);
    expect(find.text('Soonest visit'), findsOneWidget);
    expect(find.text('Cancelled visit'), findsNothing);
    expect(find.text('Old request'), findsNothing);
    await tapExpect(tester, find.text('Soonest visit'), Routes.ownerBookings);
  });
}
