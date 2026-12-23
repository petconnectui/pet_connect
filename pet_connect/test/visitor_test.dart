import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pet_connect/app/router.dart';
import 'package:pet_connect/app/routes.dart';
import 'package:pet_connect/app/theme.dart';
import 'package:pet_connect/features/owner/owner_state.dart';
import 'package:pet_connect/models/app_notification.dart';
import 'package:pet_connect/models/app_user.dart';
import 'package:pet_connect/models/booking.dart';
import 'package:pet_connect/models/pet.dart';
import 'package:pet_connect/models/pet_service.dart';
import 'package:pet_connect/models/pet_type.dart';
import 'package:pet_connect/models/provider_profile.dart';
import 'package:pet_connect/services/auth_service.dart';
import 'package:pet_connect/services/database_service.dart';
import 'package:pet_connect/services/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProviderProfile _shop(String id, String name, List<PetType> pets, [List<PetType> specialist = const []]) =>
    ProviderProfile(
      id: id,
      businessName: name,
      petTypes: pets,
      specialistFor: specialist,
      verified: VerificationStatus.verified,
      startingPrice: 500,
    );

final _shops = [
  _shop('p1', 'All Pets Salon', [PetType.dog, PetType.cat]),
  _shop('p2', 'Cat Corner', [PetType.cat], [PetType.cat]),
  _shop('p3', 'Dog House', [PetType.dog]),
];

class _FakeAuth extends AuthService {
  @override
  Stream<void> get onPasswordRecovery => const Stream.empty();
}

class _FakeDb extends DatabaseService {
  @override
  Stream<List<ProviderProfile>> watchVerifiedProviders() => Stream.value(_shops);
  @override
  Stream<ProviderProfile?> watchProvider(String id) => Stream.value(_shops.firstWhere((p) => p.id == id));
  @override
  Stream<List<PetService>> watchServices(String providerId, {bool activeOnly = false}) =>
      Stream.value([PetService(id: 's1', providerId: providerId, name: 'Bath', price: 650, durationMin: 45)]);
  @override
  Future<List<Map<String, dynamic>>> fetchSlots(String providerId, DateTime day) async => const [];
  @override
  Stream<List<Pet>> watchMyPets() => Stream.value(const [Pet(id: 'rex', name: 'Rex', breed: 'Beagle')]);
  @override
  Stream<List<Booking>> watchMyBookings() => Stream.value(const []);
  @override
  Stream<List<AppNotification>> watchMyNotifications() => Stream.value(const []);
}

void main() {
  late StreamController<AppUser?> user;
  late GoRouter router;

  Future<void> pump(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1800);
    addTearDown(tester.view.reset);
    user = StreamController<AppUser?>();
    addTearDown(user.close);
    final container = ProviderContainer(overrides: [
      authServiceProvider.overrideWithValue(_FakeAuth()),
      databaseServiceProvider.overrideWithValue(_FakeDb()),
      appUserProvider.overrideWith((ref) => user.stream),
      myLocationProvider.overrideWith((ref) async => null),
    ]);
    addTearDown(container.dispose);
    router = container.read(routerProvider);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ));
    user.add(null);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  String path() => router.routerDelegate.currentConfiguration.uri.path;

  testWidgets('the app opens on home, with services and no login wall', (tester) async {
    await pump(tester);
    expect(path(), Routes.ownerHome);
    expect(find.text('Choose your pet'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);
    expect(find.text('All Pets Salon'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('My pets'), findsNothing);
  });

  testWidgets('visitors cannot open private pages', (tester) async {
    await pump(tester);
    for (final private in [
      Routes.myPets,
      Routes.confirmBooking,
      Routes.notifications,
      Routes.chat('c1'),
      Routes.providerDashboard,
      Routes.adminDashboard,
    ]) {
      router.go(private);
      await tester.pumpAndSettle();
      expect(path(), Routes.ownerHome, reason: private);
    }
  });

  testWidgets('bookings and account tabs invite visitors to join', (tester) async {
    await pump(tester);
    await tap(tester, find.text('Bookings'));
    expect(find.text('Your bookings will be here'), findsOneWidget);
    await tap(tester, find.text('Profile'));
    expect(find.text('I have a pet'), findsOneWidget);
    await tap(tester, find.text('Register my business'));
    expect(find.text('Create a Service Provider account'), findsOneWidget);
  });

  testWidgets('choosing a pet shows its specialists first and hides the rest', (tester) async {
    await pump(tester);
    await tap(tester, find.bySemanticsLabel('Cats'));
    expect(path(), Routes.ownerExplore);
    expect(find.text('Dog House'), findsNothing);
    expect(find.text('Cat specialist'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Cat Corner')).dy, lessThan(tester.getTopLeft(find.text('All Pets Salon')).dy));
  });

  testWidgets('a booking started without an account continues after signing up', (tester) async {
    await pump(tester);
    await tap(tester, find.text('All Pets Salon'));
    await tap(tester, find.text('Book service'));
    expect(find.text('Booking for'), findsNothing);
    await tap(tester, find.text('Continue'));
    await tap(tester, find.text('${DateTime.now().add(const Duration(days: 1)).day}').first);
    await tap(tester, find.text('10:30 AM'));
    await tap(tester, find.text('Continue'));
    expect(find.text('Almost booked'), findsOneWidget);
    await tap(tester, find.text('Create free account'));
    expect(find.text('Create a Pet Owner account'), findsOneWidget);

    user.add(const AppUser(id: 'u', name: 'New Owner', email: 'n@example.com', role: UserRole.owner));
    await tester.pumpAndSettle();
    expect(path(), Routes.bookService('p1'));
    expect(find.text('Rex'), findsOneWidget);
    await tap(tester, find.text('Review booking'));
    expect(find.text('Send booking request'), findsOneWidget);
    expect(find.textContaining('10:30 AM'), findsWidgets);
    expect(find.textContaining('Rex'), findsWidgets);
  });

  testWidgets('logging in without a booking opens the normal home', (tester) async {
    await pump(tester);
    await tap(tester, find.text('Log in'));
    user.add(const AppUser(id: 'u', name: 'Test Owner', email: 't@example.com', role: UserRole.owner));
    await tester.pumpAndSettle();
    expect(path(), Routes.ownerHome);
    expect(find.text('Hello, Test'), findsOneWidget);
    expect(find.text('My pets'), findsOneWidget);
  });

  testWidgets('logging out returns to the open home page', (tester) async {
    await pump(tester);
    user.add(const AppUser(id: 'u', name: 'Test Owner', email: 't@example.com', role: UserRole.owner));
    await tester.pumpAndSettle();
    router.go(Routes.myPets);
    await tester.pumpAndSettle();
    user.add(null);
    await tester.pumpAndSettle();
    expect(path(), Routes.ownerHome);
    expect(find.text('Choose your pet'), findsOneWidget);
  });
}
