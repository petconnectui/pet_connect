import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pet_connect/app/routes.dart';
import 'package:pet_connect/app/theme.dart';
import 'package:pet_connect/features/admin/admin_dashboard_screen.dart';
import 'package:pet_connect/features/admin/admin_state.dart';
import 'package:pet_connect/features/admin/providers_management_screen.dart';
import 'package:pet_connect/features/admin/reports_settings_screen.dart';
import 'package:pet_connect/features/admin/users_screen.dart';
import 'package:pet_connect/features/admin/verify_provider_screen.dart';
import 'package:pet_connect/features/provider/booking_requests_screen.dart';
import 'package:pet_connect/features/provider/manage_services_screen.dart';
import 'package:pet_connect/features/provider/provider_dashboard_screen.dart';
import 'package:pet_connect/models/app_user.dart';
import 'package:pet_connect/models/booking.dart';
import 'package:pet_connect/models/chat_message.dart';
import 'package:pet_connect/models/pet_service.dart';
import 'package:pet_connect/models/provider_profile.dart';
import 'package:pet_connect/services/database_service.dart';
import 'package:pet_connect/services/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProviderProfile _business(VerificationStatus status) => ProviderProfile(
    id: 'p1', userId: 'me', businessName: 'Test Salon', ownerName: 'Owner', category: 'grooming', verified: status);

Booking _booking(String id, BookingStatus status) => Booking(
      id: id,
      ownerId: 'o1',
      ownerName: 'Test Owner',
      providerId: 'p1',
      providerName: 'Test Salon',
      petId: null,
      petName: 'Rex',
      serviceId: null,
      serviceName: 'Bath $id',
      price: 500,
      date: DateTime.now(),
      time: '10:00 AM',
      status: status,
    );

/// Records writes instead of calling Supabase.
class _FakeDb extends DatabaseService {
  _FakeDb({this.business = VerificationStatus.verified, this.bookings = const [], this.fail = false});

  final VerificationStatus business;
  final List<Booking> bookings;
  final bool fail;
  final writes = <String>[];

  Stream<T> _read<T>(T data) => fail ? Stream.error('offline') : Stream.value(data);

  @override
  Stream<List<ProviderProfile>> watchAllProviders() => _read([_business(business)]);
  @override
  Stream<ProviderProfile?> watchProvider(String id) => _read(_business(business));
  @override
  Stream<List<Booking>> watchProviderBookings(String providerId) => _read(bookings);
  @override
  Stream<List<Booking>> watchAllBookings() => _read(bookings);
  @override
  Stream<List<AppUser>> watchAllUsers() => _read(const [
        AppUser(id: 'me', name: 'Me Admin', email: 'me@example.com', role: UserRole.admin),
        AppUser(id: 'o1', name: 'Test Owner', email: 'o@example.com', role: UserRole.owner),
      ]);
  @override
  Stream<List<PetService>> watchServices(String providerId, {bool activeOnly = false}) =>
      _read(const [PetService(id: 's1', providerId: 'p1', name: 'Bath', price: 500, durationMin: 30)]);

  @override
  Future<void> updateBookingStatus(Booking booking, BookingStatus status) async =>
      writes.add('${booking.id} ${status.name}');
  @override
  Future<void> setProviderVerification(String id, VerificationStatus status) async => writes.add('$id ${status.name}');
  @override
  Future<void> deleteService(String id) async => writes.add('delete $id');
  @override
  Future<Chat> openChat({
    required String ownerId,
    required String ownerName,
    required String providerId,
    required String providerName,
  }) async {
    writes.add('chat $ownerId $providerId');
    return Chat(id: 'c1', ownerId: ownerId, providerId: providerId, ownerName: ownerName, providerName: providerName);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pump(WidgetTester tester, Widget screen, _FakeDb db, {UserRole role = UserRole.provider}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => screen),
      GoRoute(path: Routes.adminProviders, builder: (_, __) => const Scaffold(body: Text('provider list'))),
      GoRoute(path: Routes.chat('c1'), builder: (_, __) => const Scaffold(body: Text('chat open'))),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(db),
        appUserProvider.overrideWith(
            (ref) => Stream.value(AppUser(id: 'me', name: 'Me Admin', email: 'me@example.com', role: role))),
        myProviderProvider.overrideWith((ref) => Stream.value(_business(db.business))),
        helpRequestsProvider.overrideWith((ref) => Stream.value(const [])),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  group('provider', () {
    testWidgets('dashboard counts requests and shows no invented rating', (tester) async {
      await pump(
        tester,
        const ProviderDashboardScreen(),
        _FakeDb(bookings: [_booking('1', BookingStatus.pending), _booking('2', BookingStatus.completed)]),
      );
      expect(find.text('1 booking request needs your answer'), findsOneWidget);
      expect(find.text('Tk 500'), findsOneWidget);
      expect(find.text('–'), findsOneWidget);
      expect(find.text('0.0'), findsNothing);
    });

    testWidgets('dashboard offers a retry when bookings cannot load', (tester) async {
      await pump(tester, const ProviderDashboardScreen(), _FakeDb(fail: true));
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('accept saves at once, decline asks first', (tester) async {
      final db = _FakeDb(bookings: [_booking('1', BookingStatus.pending)]);
      await pump(tester, const BookingRequestsScreen(), db);
      await tap(tester, find.text('Accept'));
      expect(db.writes, ['1 accepted']);

      await tap(tester, find.text('Decline'));
      await tap(tester, find.text('Cancel'));
      expect(db.writes, ['1 accepted']);
      await tap(tester, find.text('Decline'));
      await tap(tester, find.text('Decline').last);
      expect(db.writes, ['1 accepted', '1 declined']);
    });

    testWidgets('closed tab keeps declined and cancelled bookings', (tester) async {
      await pump(
        tester,
        const BookingRequestsScreen(),
        _FakeDb(bookings: [_booking('1', BookingStatus.declined), _booking('2', BookingStatus.cancelled)]),
      );
      expect(find.text('No requests waiting'), findsOneWidget);
      await tap(tester, find.text('Closed'));
      expect(find.text('Bath 1'), findsOneWidget);
      expect(find.text('Bath 2'), findsOneWidget);
    });

    testWidgets('a booking opens the chat with its owner', (tester) async {
      final db = _FakeDb(bookings: [_booking('1', BookingStatus.pending)]);
      await pump(tester, const BookingRequestsScreen(), db);
      await tap(tester, find.byTooltip('Message Test Owner'));
      expect(db.writes, ['chat o1 p1']);
      expect(find.text('chat open'), findsOneWidget);
    });

    testWidgets('deleting a service asks first', (tester) async {
      final db = _FakeDb();
      await pump(tester, const ManageServicesScreen(), db);
      await tap(tester, find.text('Bath'));
      await tap(tester, find.byTooltip('Delete service'));
      expect(db.writes, isEmpty);
      await tap(tester, find.text('Delete'));
      expect(db.writes, ['delete s1']);
    });
  });

  group('admin', () {
    testWidgets('overview shows dashes, not zeros, when data cannot load', (tester) async {
      await pump(tester, const AdminDashboardScreen(), _FakeDb(fail: true), role: UserRole.admin);
      expect(find.text('Some numbers could not be loaded.'), findsOneWidget);
      expect(find.text('–'), findsNWidgets(4));
    });

    testWidgets('the notification switch hides the approvals badge and is remembered', (tester) async {
      final db = _FakeDb(business: VerificationStatus.pending);
      bool badge() => tester.widget<Badge>(find.byType(Badge)).isLabelVisible;
      await pump(tester, const AdminDashboardScreen(), db, role: UserRole.admin);
      expect(badge(), isTrue);
      await pump(tester, const ReportsSettingsScreen(), db, role: UserRole.admin);
      await tap(tester, find.byType(Switch));
      await pump(tester, const AdminDashboardScreen(), db, role: UserRole.admin);
      expect(badge(), isFalse);
    });

    testWidgets('suspending a provider asks first', (tester) async {
      final db = _FakeDb();
      await pump(tester, const ProvidersManagementScreen(), db, role: UserRole.admin);
      await tap(tester, find.text('Suspend'));
      expect(db.writes, isEmpty);
      await tap(tester, find.text('Suspend').last);
      expect(db.writes, ['p1 suspended']);
    });

    testWidgets('approval needs the whole checklist', (tester) async {
      final db = _FakeDb(business: VerificationStatus.pending);
      await pump(tester, const VerifyProviderScreen(id: 'p1'), db, role: UserRole.admin);
      await tap(tester, find.text('Approve provider'));
      expect(db.writes, isEmpty);
      for (final c in ['Identity verified', 'Business address confirmed', 'Pricing follows guidelines']) {
        await tap(tester, find.text(c));
      }
      await tap(tester, find.text('Approve provider'));
      expect(db.writes, ['p1 verified']);
      expect(find.text('provider list'), findsOneWidget);
    });

    testWidgets('admins cannot block themselves', (tester) async {
      await pump(tester, const UsersScreen(), _FakeDb(), role: UserRole.admin);
      await tap(tester, find.text('Me Admin'));
      expect(find.byType(AlertDialog), findsNothing);
      await tap(tester, find.text('Test Owner'));
      expect(find.text('Block Test Owner?'), findsOneWidget);
    });
  });
}
