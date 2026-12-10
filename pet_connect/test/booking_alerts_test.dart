import 'package:flutter_test/flutter_test.dart';
import 'package:pet_connect/app/routes.dart';
import 'package:pet_connect/core/widgets/booking_alerts.dart';
import 'package:pet_connect/models/booking.dart';

Booking b(String id, BookingStatus s, {String time = '10:00 AM', DateTime? date}) => Booking(
      id: id,
      ownerName: 'Saief',
      providerId: 'p1',
      providerName: 'Happy Paws',
      petId: null,
      petName: 'Max',
      serviceId: null,
      serviceName: 'Bath & Brush',
      price: 500,
      date: date ?? DateTime(2026, 12, 12),
      time: time,
      status: s,
    );

Map<String, Booking> m(List<Booking> l) => {for (final x in l) x.id: x};

void main() {
  test('first load never pops up', () {
    expect(bookingAlertsFor(before: null, now: [b('1', BookingStatus.pending)], asProvider: true), isEmpty);
    expect(bookingAlertsFor(before: null, now: [b('1', BookingStatus.accepted)], asProvider: false), isEmpty);
  });

  test('provider: new request, cancelled, rescheduled', () {
    final before = m([b('1', BookingStatus.accepted), b('2', BookingStatus.pending)]);
    final now = [
      b('1', BookingStatus.cancelled),
      b('2', BookingStatus.pending, time: '2:00 PM'),
      b('3', BookingStatus.pending),
    ];
    final a = bookingAlertsFor(before: before, now: now, asProvider: true);
    expect(a.map((x) => x.title).toList(), ['Booking cancelled', 'Booking rescheduled', 'New booking request']);
    expect(a.every((x) => x.route == Routes.providerBookings), isTrue);
    expect(a.last.message, contains('Saief booked Bath & Brush for Max'));
  });

  test('provider: an accepted booking that is moved', () {
    final before = m([b('1', BookingStatus.accepted)]);
    final now = [b('1', BookingStatus.pending, time: '2:00 PM')];
    final a = bookingAlertsFor(before: before, now: now, asProvider: true);
    expect(a.single.title, 'Booking rescheduled');
    expect(a.single.message, contains('2:00 PM'));
  });

  test('provider: own actions (accept / complete) make no pop-up', () {
    final before = m([b('1', BookingStatus.pending)]);
    expect(bookingAlertsFor(before: before, now: [b('1', BookingStatus.accepted)], asProvider: true), isEmpty);
  });

  test('owner: confirmed, declined, checked in, completed', () {
    final before = m([
      b('1', BookingStatus.pending),
      b('2', BookingStatus.pending),
      b('3', BookingStatus.accepted),
      b('4', BookingStatus.checkedIn),
    ]);
    final now = [
      b('1', BookingStatus.accepted),
      b('2', BookingStatus.declined),
      b('3', BookingStatus.checkedIn),
      b('4', BookingStatus.completed),
    ];
    final a = bookingAlertsFor(before: before, now: now, asProvider: false);
    expect(
        a.map((x) => x.title).toList(), ['Booking confirmed', 'Booking declined', 'Checked in', 'Service completed']);
    expect(a[1].route, Routes.ownerExplore);
    expect(a[0].message, contains('Happy Paws confirmed Bath & Brush'));
  });

  test('owner: own new booking or own cancel makes no pop-up', () {
    final before = m([b('1', BookingStatus.pending)]);
    final now = [b('1', BookingStatus.cancelled), b('2', BookingStatus.pending)];
    expect(bookingAlertsFor(before: before, now: now, asProvider: false), isEmpty);
  });
}
