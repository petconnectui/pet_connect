import 'package:shared_preferences/shared_preferences.dart';

/// "Gate lock" for the login screen: after 5 wrong passwords for the same
/// email, that email is locked on this device for 5 minutes.
///
/// Supabase also limits login attempts on its server, so this is an extra,
/// friendlier layer on top - it tells people how long to wait.
class LoginGuard {
  LoginGuard._();

  static const maxTries = 5;
  static const lockFor = Duration(minutes: 5);

  static String _k(String email) => email.trim().toLowerCase();

  static Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  /// Time left on the lock, or null if this email may try now.
  static Future<Duration?> lockedFor(String email) async {
    final p = await _prefs();
    final until = p?.getInt('login_lock_until_${_k(email)}');
    if (until == null) return null;
    final left = DateTime.fromMillisecondsSinceEpoch(until).difference(DateTime.now());
    if (left.isNegative) {
      await p?.remove('login_lock_until_${_k(email)}');
      await p?.remove('login_fails_${_k(email)}');
      return null;
    }
    return left;
  }

  /// Counts a wrong password. Returns how many tries are left (0 = now locked).
  static Future<int> recordFailure(String email) async {
    final p = await _prefs();
    final fails = (p?.getInt('login_fails_${_k(email)}') ?? 0) + 1;
    await p?.setInt('login_fails_${_k(email)}', fails);
    if (fails >= maxTries) {
      await p?.setInt('login_lock_until_${_k(email)}', DateTime.now().add(lockFor).millisecondsSinceEpoch);
      return 0;
    }
    return maxTries - fails;
  }

  /// Successful login: forget the wrong tries.
  static Future<void> reset(String email) async {
    final p = await _prefs();
    await p?.remove('login_fails_${_k(email)}');
    await p?.remove('login_lock_until_${_k(email)}');
  }

  static String format(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
