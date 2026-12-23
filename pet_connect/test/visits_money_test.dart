import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_connect/app/theme.dart';
import 'package:pet_connect/core/widgets/profile_widgets.dart';
import 'package:pet_connect/features/owner/service_option.dart';
import 'package:pet_connect/features/owner/visit_answer.dart';
import 'package:pet_connect/features/owner/visit_record_screen.dart';
import 'package:pet_connect/features/provider/manage_services_screen.dart';
import 'package:pet_connect/features/provider/money_screen.dart';
import 'package:pet_connect/features/provider/money_summary.dart';
import 'package:pet_connect/features/provider/visit_status.dart';
import 'package:pet_connect/models/booking.dart';
import 'package:pet_connect/models/expense.dart';
import 'package:pet_connect/models/pet_service.dart';
import 'package:pet_connect/models/provider_profile.dart';
import 'package:pet_connect/services/auth_service.dart';
import 'package:pet_connect/services/database_service.dart';
import 'package:pet_connect/services/providers.dart';
import 'package:pet_connect/services/reminder_service.dart';
import 'package:pet_connect/services/storage_service.dart';

/// A booking whose visit starts [minutes] from now (negative = already started), in Bangladesh time.
Booking visitIn(int minutes,
    {BookingStatus status = BookingStatus.accepted, int? late, bool confirm = false, int price = 800}) {
  final t = DateTime.now().toUtc().add(Duration(hours: 6, minutes: minutes));
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return Booking(
    id: 'b1',
    ownerName: 'Test Owner',
    providerId: 'p1',
    providerName: 'Test Salon',
    petId: 'x',
    petName: 'Rex',
    serviceId: 's',
    serviceName: 'Bath',
    price: price,
    date: DateTime(t.year, t.month, t.day),
    time: '${'$h'.padLeft(2, '0')}:${'${t.minute}'.padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}',
    status: status,
    durationMin: 45,
    lateMinutes: late,
    needsConfirmation: confirm,
  );
}

Booking on(DateTime date, BookingStatus status, [int price = 800]) => Booking(
      ownerName: 'O',
      providerId: 'p1',
      providerName: 'P',
      petId: null,
      petName: '',
      serviceId: null,
      serviceName: 'Bath',
      price: price,
      date: date,
      time: '10:00 AM',
      status: status,
    );

class _FakeDb extends DatabaseService {
  final writes = <String>[];
  List<Booking> bookings = [];
  List<Expense> expenses = [];
  List<PetService> services = [];

  @override
  Stream<List<PetService>> watchServices(String providerId, {bool activeOnly = false}) => Stream.value(services);
  @override
  Future<void> saveService(PetService s) async => writes.add('service ${s.id} ${s.price} ${s.description}');

  @override
  Stream<ProviderProfile?> watchMyProvider() => Stream.value(const ProviderProfile(id: 'p1', businessName: 'Salon'));
  @override
  Stream<List<Booking>> watchProviderBookings(String providerId) => Stream.value(bookings);
  @override
  Future<List<Expense>> fetchExpenses() async => expenses;
  @override
  Future<void> addExpense(Expense e) async {
    writes.add('expense ${e.type.name} ${e.amount} ${e.repeats}');
    expenses = [...expenses, Expense(id: 'new', type: e.type, amount: e.amount, date: e.date, note: e.note)];
  }

  @override
  Future<void> answerVisit(String bookingId, int lateMinutes) async => writes.add('answer $lateMinutes');
  @override
  Future<void> updateBookingStatus(Booking booking, BookingStatus status) async => writes.add(status.value);
}

class _FakeAuth extends AuthService {
  bool deleted = false;
  @override
  Future<void> deleteAccount() async => deleted = true;
}

class _FakeStorage extends StorageService {
  bool cleared = false;
  @override
  Future<void> deleteMyFiles() async => cleared = true;
}

void main() {
  late _FakeDb db;
  late _FakeAuth auth;
  late _FakeStorage storage;

  setUp(() {
    db = _FakeDb();
    auth = _FakeAuth();
    storage = _FakeStorage();
  });

  Future<void> pump(WidgetTester tester, Widget child, {double width = 360, double height = 1800}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, height);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(db),
        authServiceProvider.overrideWithValue(auth),
        storageServiceProvider.overrideWithValue(storage),
      ],
      child: MaterialApp(theme: AppTheme.light, home: Scaffold(body: child)),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  group('visit times', () {
    test('are Bangladesh time on any phone', () {
      final b = on(DateTime(2026, 12, 23), BookingStatus.accepted);
      expect(b.startsAt.toUtc(), DateTime.utc(2026, 12, 23, 4));
      expect(b.lateLimit.toUtc(), DateTime.utc(2026, 12, 23, 4, 15));
    });

    test('reminders come 1 day, 2 hours and 30 minutes before, only for confirmed visits', () {
      final now = DateTime.now();
      expect(remindersFor([visitIn(60 * 48)], now), hasLength(3));
      expect(remindersFor([visitIn(90)], now).single.title, 'Your visit is in 30 minutes');
      expect(remindersFor([visitIn(10)], now), isEmpty);
      expect(remindersFor([visitIn(60 * 48, status: BookingStatus.pending)], now), isEmpty);
    });
  });

  group('late and missed visits', () {
    testWidgets('an owner can answer that they are coming or late', (tester) async {
      await pump(tester, VisitAnswer(booking: visitIn(60)));
      await tap(tester, find.text("I'm coming"));
      await tap(tester, find.text('Running late'));
      await tap(tester, find.text('10 min late'));
      await tap(tester, find.text('Tell the provider'));
      expect(db.writes, ['answer 0', 'answer 10']);
    });

    testWidgets('the question is not shown too early or after the limit', (tester) async {
      await pump(
          tester, Column(children: [VisitAnswer(booking: visitIn(60 * 30)), VisitAnswer(booking: visitIn(-16))]));
      expect(find.text('Running late'), findsNothing);
    });

    testWidgets('"Did not come" works only after 15 minutes', (tester) async {
      await pump(tester, VisitActions(booking: visitIn(-10)));
      expect(find.textContaining('min late'), findsOneWidget);
      expect(find.textContaining('mark it as missed in'), findsOneWidget);
      await tap(tester, find.text('Did not come'));
      expect(db.writes, isEmpty);

      await pump(tester, VisitActions(key: const ValueKey('late'), booking: visitIn(-16)));
      await tap(tester, find.text('Did not come'));
      expect(db.writes, isEmpty);
      await tap(tester, find.text('Mark as missed'));
      expect(db.writes, ['missed']);
    });

    testWidgets('a mistake can be corrected', (tester) async {
      await pump(tester, VisitActions(booking: visitIn(-30, status: BookingStatus.missed)));
      await tap(tester, find.text('Marked by mistake: they arrived'));
      expect(db.writes, ['checked_in']);
    });

    test('providers see the answer', () {
      final now = DateTime.now();
      expect(visitChip(visitIn(30, late: 0), now)!.label, 'Coming');
      expect(visitChip(visitIn(30, late: 10), now)!.label, 'Will be 10 min late');
      expect(visitChip(visitIn(30, confirm: true), now)!.label, 'Not confirmed yet');
      expect(visitChip(visitIn(30), now), isNull);
    });

    test('three missed visits pause booking for 7 days after the last one', () {
      final now = DateTime(2026, 12, 23, 12);
      Booking missed(int day) => on(DateTime(2026, 12, day), BookingStatus.missed);
      final r =
          VisitRecord([missed(1), missed(5), missed(20), on(DateTime(2026, 12, 2), BookingStatus.completed)], now);
      expect((r.came, r.missed, r.pausedUntil), (1, 3, DateTime(2026, 12, 27)));
      expect(VisitRecord([missed(1), missed(5), missed(10)], now).pausedUntil, isNull);
      expect(VisitRecord([on(DateTime(2026, 8, 1), BookingStatus.missed)], now).missed, 0);
    });
  });

  group('money', () {
    test('monthly costs repeat on the same day, also in short months', () {
      final rent = Expense(type: ExpenseType.rent, amount: 1000, date: DateTime(2026, 1, 31), repeats: true);
      expect(rent.datesBetween(DateTime(2026), DateTime(2026, 4, 30)),
          [DateTime(2026, 1, 31), DateTime(2026, 2, 28), DateTime(2026, 3, 31), DateTime(2026, 4, 30)]);
      final stopped = Expense(
          type: ExpenseType.rent,
          amount: 1000,
          date: DateTime(2026, 1, 31),
          repeats: true,
          repeatUntil: DateTime(2026, 3, 1));
      expect(stopped.datesBetween(DateTime(2026), DateTime(2026, 12, 31)), hasLength(2));
    });

    test('income is completed visits only, and costs that are not due yet do not count', () {
      final s = MoneySummary.month([
        on(DateTime(2026, 12, 3), BookingStatus.completed, 1500),
        on(DateTime(2026, 12, 4), BookingStatus.accepted, 900),
        on(DateTime(2026, 12, 5), BookingStatus.missed, 700),
        on(DateTime(2026, 11, 30), BookingStatus.completed, 5000),
      ], [
        Expense(type: ExpenseType.supplies, amount: 200, date: DateTime(2026, 12, 3)),
        Expense(type: ExpenseType.rent, amount: 400, date: DateTime(2026, 10, 1), repeats: true),
        Expense(type: ExpenseType.staff, amount: 300, date: DateTime(2026, 10, 28), repeats: true),
      ], DateTime(2026, 12), DateTime(2026, 12, 23));
      expect((s.income, s.spent, s.profit, s.missed), (1500, 600, 900, 1));
      expect(s.byType, {ExpenseType.supplies: 200, ExpenseType.rent: 400});
    });

    for (final width in [320.0, 390.0]) {
      testWidgets('all three periods fit a $width wide phone', (tester) async {
        final today = DateTime.now();
        db.bookings = [
          visitIn(-90, status: BookingStatus.completed, price: 12500),
          visitIn(-60, status: BookingStatus.missed)
        ];
        db.expenses = [
          Expense(id: 'e', type: ExpenseType.supplies, amount: 2350, date: DateTime(today.year, today.month, today.day))
        ];
        await pump(tester, const MoneyScreen(), width: width);
        expect(find.text('Where the money went'), findsOneWidget);
        await tap(tester, find.text('Today'));
        expect(find.text('Expenses today'), findsOneWidget);
        await tap(tester, find.text('6 months'));
        expect(find.text('Copy report'), findsOneWidget);
      });
    }

    testWidgets('adding an expense updates the page', (tester) async {
      await pump(tester, const MoneyScreen());
      await tap(tester, find.text('Add expense'));
      await tap(tester, find.text('Save expense'));
      expect(find.text('Enter an amount in Taka'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '850');
      await tap(tester, find.text('Bills'));
      await tap(tester, find.text('Save expense'));
      expect(db.writes, ['expense bills 850 false']);
      expect(find.text('Tk 850'), findsWidgets);
    });
  });

  group('service descriptions', () {
    Widget option(String? text) => ServiceOption(
        service: PetService(name: 'Bath', price: 800, durationMin: 45, description: text),
        selected: false,
        onTap: () {});

    testWidgets('long text opens and closes, short text has no button', (tester) async {
      await pump(tester, Column(children: [option('Short.'), option(null)]));
      expect(find.text('Short.'), findsOneWidget);
      expect(find.text('Read more'), findsNothing);

      await pump(tester, Column(children: [option('A warm bath, a blow dry and a full brush out. ' * 5)]), width: 320);
      final closed = tester.getSize(find.byType(ServiceOption)).height;
      await tap(tester, find.text('Read more'));
      expect(tester.getSize(find.byType(ServiceOption)).height, greaterThan(closed));
      await tap(tester, find.text('Show less'));
      expect(tester.getSize(find.byType(ServiceOption)).height, closed);
    });

    testWidgets('the provider can edit it', (tester) async {
      db.services = [
        const PetService(id: 's1', providerId: 'p1', name: 'Bath', price: 800, durationMin: 45, description: 'Old text')
      ];
      await pump(tester, const ManageServicesScreen(), width: 320);
      await tap(tester, find.byTooltip('Edit Bath'));
      final field = find.widgetWithText(TextFormField, 'Old text');
      await tester.enterText(field, 'Too short');
      await tap(tester, find.text('Save service'));
      expect(db.writes, isEmpty);
      await tester.enterText(find.widgetWithText(TextFormField, 'Too short'), 'Bath, blow dry and a full brush out.');
      await tap(tester, find.text('Save service'));
      expect(db.writes, ['service s1 800 Bath, blow dry and a full brush out.']);
    });

    test('services without the column can still be saved', () {
      const old = PetService(name: 'Bath', price: 800, durationMin: 45);
      expect(old.copyWith(active: false).toMap().containsKey('description'), isFalse);
      const s = PetService(name: 'Bath', price: 800, durationMin: 45, description: 'Text');
      expect(s.copyWith(active: false).toMap()['description'], 'Text');
    });
  });

  testWidgets('deleting an account needs the word DELETE', (tester) async {
    await pump(tester, const LegalAndAccountRows());
    await tap(tester, find.text('Delete my account'));
    await tap(tester, find.text('Delete'));
    expect(auth.deleted, isFalse);
    await tester.enterText(find.byType(TextField), 'delete');
    await tester.pump();
    await tap(tester, find.text('Delete'));
    expect((storage.cleared, auth.deleted), (true, true));
  });
}
