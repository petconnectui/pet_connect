import 'package:flutter_test/flutter_test.dart';
import 'package:pet_connect/core/utils/validators.dart';
import 'package:pet_connect/models/booking.dart';

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email('saief@example.com'), isNull);
      expect(Validators.email('not-an-email'), isNotNull);
    });

    test('Bangladesh phone', () {
      expect(Validators.phone('01712987654'), isNull);
      expect(Validators.phone('+880 1712-987654'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('8801712987654'), isNull);
    });

    test('password length', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });

  test('booking status round-trips through its database value', () {
    for (final s in BookingStatus.values) {
      expect(BookingStatusX.parse(s.value), s);
    }
  });
}
