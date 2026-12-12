import 'package:flutter_test/flutter_test.dart';
import 'package:pet_connect/core/utils/validators.dart';
import 'package:pet_connect/services/auth_service.dart';
import 'package:pet_connect/services/login_guard.dart';
import 'package:pet_connect/services/portal_gate.dart';
import 'package:pet_connect/services/recovery_link.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

void main() {
  group('Login gate lock', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('locks after 5 wrong passwords, counts down tries', () async {
      const email = 'Someone@Example.com';
      expect(await LoginGuard.lockedFor(email), isNull);
      expect(await LoginGuard.recordFailure(email), 4);
      expect(await LoginGuard.recordFailure(email), 3);
      expect(await LoginGuard.recordFailure(email), 2);
      expect(await LoginGuard.recordFailure(email), 1);
      expect(await LoginGuard.lockedFor(email), isNull);
      expect(await LoginGuard.recordFailure(email), 0);
      final left = await LoginGuard.lockedFor('someone@example.com'); // case-insensitive
      expect(left, isNotNull);
      expect(left!.inMinutes, greaterThanOrEqualTo(4));
    });

    test('a successful login clears the count', () async {
      const email = 'a@b.com';
      await LoginGuard.recordFailure(email);
      await LoginGuard.recordFailure(email);
      await LoginGuard.reset(email);
      expect(await LoginGuard.recordFailure(email), 4);
    });

    test('locks are per email', () async {
      for (var i = 0; i < 5; i++) {
        await LoginGuard.recordFailure('x@y.com');
      }
      expect(await LoginGuard.lockedFor('x@y.com'), isNotNull);
      expect(await LoginGuard.lockedFor('other@y.com'), isNull);
    });
  });

  group('Login tabs', () {
    test('parse portal names', () {
      expect(LoginPortal.parse('owner'), LoginPortal.owner);
      expect(LoginPortal.parse('provider'), LoginPortal.provider);
      expect(LoginPortal.parse('admin'), isNull);
    });

    test('wrong-tab messages point to the right login', () {
      final p = PortalMismatchException(tried: LoginPortal.owner, actualRole: 'provider');
      expect(p.correct, LoginPortal.provider);
      expect(p.toString(), contains('Service Provider login'));
      final o = PortalMismatchException(tried: LoginPortal.provider, actualRole: 'owner');
      expect(o.correct, LoginPortal.owner);
      expect(o.toString(), contains('Pet Owner login'));
      final a = PortalMismatchException(tried: LoginPortal.owner, actualRole: 'admin');
      expect(a.correct, isNull);
      expect(a.toString(), contains('Admin login'));
    });
  });

  group('Password reset link', () {
    setUp(RecoveryLink.clear);

    test('valid link with a code', () {
      RecoveryLink.capture(Uri.parse('http://localhost:8080/reset-password?code=abc123'));
      expect(RecoveryLink.hasCode, isTrue);
      expect(RecoveryLink.errorCode, isNull);
    });

    test('expired link from Supabase', () {
      RecoveryLink.capture(Uri.parse(
          'http://localhost:8080/reset-password#error=access_denied&error_code=otp_expired&error_description=Email+link+is+invalid+or+has+expired'));
      expect(RecoveryLink.hasCode, isFalse);
      expect(RecoveryLink.expired, isTrue);
    });

    test('other pages are ignored', () {
      RecoveryLink.capture(Uri.parse('http://localhost:8080/login?code=abc'));
      expect(RecoveryLink.hasCode, isFalse);
    });

    test('new password rules', () {
      expect(Validators.newPassword('short1'), isNotNull);
      expect(Validators.newPassword('onlyletters'), isNotNull);
      expect(Validators.newPassword('12345678'), isNotNull);
      expect(Validators.newPassword('goodpass1'), isNull);
    });
  });

  test('database refusals are shown as clear messages', () {
    String message(String text, String code) => authErrorMessage(PostgrestException(message: text, code: code));
    expect(message('duplicate key value violates unique constraint "bookings_one_per_time"', '23505'),
        contains('just booked by someone else'));
    expect(message('duplicate key value violates unique constraint "reviews_booking_id_key"', '23505'),
        'You have already reviewed this visit.');
    expect(message('new row violates row-level security policy for table "reviews"', '42501'),
        'You do not have permission to do that.');
    expect(message('This service is no longer available', 'P0001'), 'This service is no longer available');
  });
}
