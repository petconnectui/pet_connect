import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pet_connect/app/routes.dart';
import 'package:pet_connect/app/theme.dart';
import 'package:pet_connect/core/utils/format.dart';
import 'package:pet_connect/features/owner/book_service_screen.dart';
import 'package:pet_connect/features/owner/booking_success_screen.dart';
import 'package:pet_connect/features/owner/confirm_booking_screen.dart';
import 'package:pet_connect/features/owner/filters_screen.dart';
import 'package:pet_connect/features/owner/find_providers_screen.dart';
import 'package:pet_connect/features/owner/my_bookings_screen.dart';
import 'package:pet_connect/features/owner/owner_state.dart';
import 'package:pet_connect/features/owner/provider_profile_screen.dart';
import 'package:pet_connect/models/app_user.dart';
import 'package:pet_connect/models/booking.dart';
import 'package:pet_connect/models/chat_message.dart';
import 'package:pet_connect/models/pet.dart';
import 'package:pet_connect/models/pet_service.dart';
import 'package:pet_connect/models/provider_profile.dart';
import 'package:pet_connect/services/database_service.dart';
import 'package:pet_connect/services/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _salon = ProviderProfile(
    id: 'p1', userId: 'x', businessName: 'Test Salon', ownerName: 'X', category: 'grooming', phone: '+880 1700');
const _daycare =
    ProviderProfile(id: 'p2', userId: 'y', businessName: 'Test Daycare', ownerName: 'Y', category: 'daycare');
const _rex = Pet(id: 'pet1', name: 'Rex', breed: 'Beagle');
const _bath = PetService(id: 's1', providerId: 'p1', name: 'Bath', price: 500, durationMin: 30);

Booking _booking(BookingStatus status, {DateTime? date}) => Booking(
      id: 'b1',
      code: '#PC-1',
      ownerName: 'Test Owner',
      providerId: 'p1',
      providerName: 'Test Salon',
      petId: 'pet1',
      petName: 'Rex',
      serviceId: 's1',
      serviceName: 'Bath',
      price: 500,
      date: date ?? DateTime.now(),
      time: '10:00 AM',
      status: status,
    );

/// Records writes instead of calling Supabase.
class _FakeDb extends DatabaseService {
  _FakeDb(this.status);

  String bookedTime = '12:00 PM';

  final BookingStatus status;
  Booking? created;
  String? chatWith;
  (DateTime, String)? rescheduledTo;

  @override
  Stream<List<ProviderProfile>> watchVerifiedProviders() => Stream.value(const [_salon, _daycare]);
  @override
  Stream<ProviderProfile?> watchProvider(String id) => Stream.value(_salon);
  @override
  Stream<List<PetService>> watchServices(String providerId, {bool activeOnly = false}) => Stream.value(const [_bath]);
  @override
  Stream<List<Pet>> watchMyPets() => Stream.value(const [_rex]);
  @override
  Stream<List<Booking>> watchMyBookings() => Stream.value([_booking(status)]);
  @override
  Stream<Booking?> watchBooking(String id) => Stream.value(_booking(status));
  @override
  Future<List<Map<String, dynamic>>> fetchSlots(String providerId, DateTime date) async => [
        {'time': bookedTime, 'status': 'booked'}
      ];
  @override
  Future<Booking> createBooking(Booking b) async {
    created = b;
    return _booking(status);
  }

  @override
  Future<void> rescheduleBooking(Booking b, DateTime date, String time) async => rescheduledTo = (date, time);

  @override
  Future<Chat> openChat({
    required String ownerId,
    required String ownerName,
    required String providerId,
    required String providerName,
  }) async {
    chatWith = providerId;
    return Chat(id: 'c1', ownerId: ownerId, providerId: providerId, ownerName: ownerName, providerName: providerName);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late ProviderContainer container;
  late _FakeDb db;

  Future<void> pump(WidgetTester tester, String start,
      {BookingStatus status = BookingStatus.pending, BookingDraft draft = const BookingDraft()}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox()); // start clean when a test pumps twice
    db = _FakeDb(status);
    container = ProviderContainer(overrides: [
      databaseServiceProvider.overrideWithValue(db),
      appUserProvider.overrideWith((ref) =>
          Stream.value(const AppUser(id: 'u', name: 'Test Owner', email: 't@example.com', role: UserRole.owner))),
      myLocationProvider.overrideWith((ref) async => null),
      bookingDraftProvider.overrideWith((ref) => draft),
    ]);
    addTearDown(container.dispose);
    await container.read(appUserProvider.future);
    GoRoute page(String path, Widget child) => GoRoute(path: path, builder: (_, __) => child);
    final router = GoRouter(initialLocation: start, routes: [
      page('/blank', const Scaffold()),
      page(Routes.ownerExplore, const FindProvidersScreen()),
      page(Routes.filters, const FiltersScreen()),
      page(Routes.ownerBookings, const MyBookingsScreen()),
      page(Routes.confirmBooking, const ConfirmBookingScreen()),
      page(Routes.bookingSuccess, const BookingSuccessScreen()),
      page(Routes.providerProfile('p1'), const ProviderProfileScreen(id: 'p1')),
      page(Routes.bookService('p1'), const BookServiceScreen(id: 'p1')),
      page(Routes.chat('c1'), const Scaffold(body: Text('chat open'))),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  testWidgets('profile to request: every step works and saves the right booking', (tester) async {
    await pump(tester, Routes.providerProfile('p1'));
    await tap(tester, find.text('Book service'));
    // The service chosen on the profile is kept; it is not asked for again.
    expect(find.text('Step 1 of 2  ·  Date, time and pet'), findsOneWidget);
    expect(find.text('Bath'), findsOneWidget);
    expect(find.text('Test Salon · ${Fmt.duration(30)}'), findsOneWidget);
    expect(find.text(Fmt.tk(500)), findsOneWidget);

    final tomorrow = Fmt.day(DateTime.now()).add(const Duration(days: 1));
    await tap(tester, find.bySemanticsLabel(Fmt.date(tomorrow)));
    await tap(tester, find.text('12:00 PM')); // booked: must be ignored
    expect(container.read(bookingDraftProvider).time, isNull);
    await tap(tester, find.text('10:30 AM'));
    await tap(tester, find.text('Review booking'));
    expect(find.text('Step 2 of 2  ·  Review'), findsOneWidget);
    await tap(tester, find.text('Send booking request'));

    expect(db.created!.serviceName, 'Bath');
    expect(db.created!.price, 500);
    expect(db.created!.petName, 'Rex (Beagle)');
    expect(db.created!.date, tomorrow);
    expect(db.created!.time, '10:30 AM');
    expect(find.text('Request sent'), findsOneWidget);
  });

  testWidgets('success screen follows the real status', (tester) async {
    const draft = BookingDraft(provider: _salon, service: _bath, pet: _rex, createdBookingId: 'b1');
    await pump(tester, Routes.bookingSuccess, draft: draft);
    expect(find.text('Request sent'), findsOneWidget);
    expect(find.text('Booking confirmed'), findsNothing);
    await pump(tester, Routes.bookingSuccess, draft: draft, status: BookingStatus.accepted);
    expect(find.text('Booking confirmed'), findsOneWidget);
    await pump(tester, Routes.bookingSuccess, draft: draft, status: BookingStatus.declined);
    expect(find.text('Booking declined'), findsOneWidget);
  });

  testWidgets('filters include daycare', (tester) async {
    await pump(tester, '/blank');
    GoRouter.of(tester.element(find.byType(Scaffold))).push(Routes.filters);
    await tester.pumpAndSettle();
    expect(find.text('Show 2 results'), findsOneWidget);
    await tap(tester, find.text('Daycare'));
    await tap(tester, find.text('Show 1 result'));
    expect(container.read(providerFilterProvider).category, ProviderCategory.daycare);
  });

  testWidgets('a booking card opens the chat with its provider', (tester) async {
    await pump(tester, Routes.ownerBookings);
    await tap(tester, find.byTooltip('Message Test Salon'));
    expect(db.chatWith, 'p1');
    expect(find.text('chat open'), findsOneWidget);
  });

  testWidgets('an expired request leaves Upcoming, has its own tab and can be booked again', (tester) async {
    await pump(tester, Routes.ownerBookings, status: BookingStatus.expired);
    expect(find.text('No upcoming visits'), findsOneWidget);
    await tap(tester, find.text('Cancelled'));
    expect(find.text('No cancelled bookings'), findsOneWidget);
    await tap(tester, find.text('Expired'));
    expect(find.text('Bath'), findsOneWidget);
    expect(find.text('Looking for more care?'), findsNothing);
    await tap(tester, find.text('Rebook'));
    expect(find.text('Book service'), findsOneWidget);
  });

  testWidgets('the details sheet closes when it opens the chat', (tester) async {
    await pump(tester, Routes.ownerBookings);
    await tap(tester, find.text('Details'));
    await tap(tester, find.text('Message provider'));
    expect(db.chatWith, 'p1');
    expect(find.text('chat open'), findsOneWidget);
    expect(find.text('Message provider'), findsNothing);
  });

  testWidgets('reschedule saves the new day and time and hides booked times', (tester) async {
    await pump(tester, Routes.ownerBookings);
    await tap(tester, find.text('Reschedule'));
    final tomorrow = Fmt.day(DateTime.now()).add(const Duration(days: 1));
    await tap(tester, find.text(Fmt.shortDate(tomorrow)));
    expect(find.text('12:00 PM'), findsNothing);
    await tap(tester, find.text('03:00 PM'));
    await tap(tester, find.text('Save new time'));
    expect(db.rescheduledTo, (tomorrow, '03:00 PM'));
  });

  testWidgets('a time taken by someone else meanwhile is not booked twice', (tester) async {
    await pump(tester, Routes.providerProfile('p1'));
    await tap(tester, find.text('Book service'));
    final tomorrow = Fmt.day(DateTime.now()).add(const Duration(days: 1));
    await tap(tester, find.bySemanticsLabel(Fmt.date(tomorrow)));
    await tap(tester, find.text('10:30 AM'));
    await tap(tester, find.text('Review booking'));

    db.bookedTime = '10:30 AM';
    await tap(tester, find.text('Send booking request'));
    expect(db.created, isNull);
    expect(find.textContaining('10:30 AM was just booked'), findsOneWidget);
    expect(find.text('Step 1 of 2  ·  Date, time and pet'), findsOneWidget);
    expect(container.read(bookingDraftProvider).time, isNull);
  });

  testWidgets('rescheduling to a time that was just taken changes nothing', (tester) async {
    await pump(tester, Routes.ownerBookings);
    await tap(tester, find.text('Reschedule'));
    await tap(tester, find.text(Fmt.shortDate(Fmt.day(DateTime.now()).add(const Duration(days: 1)))));
    await tap(tester, find.text('03:00 PM'));
    db.bookedTime = '03:00 PM';
    await tap(tester, find.text('Save new time'));
    expect(db.rescheduledTo, isNull);
    expect(find.text('Save new time'), findsOneWidget);
  });

  testWidgets('favourites are kept on the device and filter Explore', (tester) async {
    await pump(tester, Routes.providerProfile('p1'));
    await tap(tester, find.byTooltip('Favourite'));
    expect(find.byTooltip('Remove favourite'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getStringList('favourites_u'), ['p1']);

    // Open the app again: the heart is still there.
    await pump(tester, Routes.providerProfile('p1'));
    expect(find.byTooltip('Remove favourite'), findsOneWidget);

    await pump(tester, Routes.ownerExplore);
    expect(find.text('2 providers'), findsOneWidget);
    await tap(tester, find.text('Favourites'));
    expect(find.text('1 provider'), findsOneWidget);
    expect(find.text('Test Daycare'), findsNothing);
  });
}
