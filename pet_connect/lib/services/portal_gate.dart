import 'package:shared_preferences/shared_preferences.dart';

/// Which login form was used.
enum LoginPortal {
  owner('owner', 'Pet Owner'),
  provider('provider', 'Service Provider');

  const LoginPortal(this.value, this.label);
  final String value;
  final String label;

  static LoginPortal? parse(String? v) => switch (v) {
        'owner' => LoginPortal.owner,
        'provider' => LoginPortal.provider,
        _ => null,
      };
}

/// The wrong login form was used for this account.
class PortalMismatchException implements Exception {
  PortalMismatchException({required this.tried, required this.actualRole});

  final LoginPortal tried;

  /// 'owner', 'provider' or 'admin'.
  final String actualRole;

  LoginPortal? get correct => LoginPortal.parse(actualRole);

  @override
  String toString() => switch (actualRole) {
        'admin' => 'This is an admin account. Please use the Admin login.',
        'provider' => 'This email belongs to a Service Provider account. '
            'Please use the Service Provider login.',
        'owner' => 'This email belongs to a Pet Owner account. Please use the Pet Owner login.',
        _ => 'This account cannot log in here.',
      };
}

/// Keeps the router still while a login is being role-checked, and remembers
/// which form started a Google login (Google leaves the app and comes back).
class PortalGate {
  PortalGate._();

  static const _key = 'pending_google_portal';

  /// True while "password OK, now checking the role" - the router stays on Login.
  static bool checking = false;

  /// Set before going to Google; checked when the app opens again.
  static LoginPortal? pendingGoogle;

  static Future<void> load() async {
    try {
      pendingGoogle = LoginPortal.parse((await SharedPreferences.getInstance()).getString(_key));
    } catch (_) {
      pendingGoogle = null;
    }
  }

  static Future<void> setPendingGoogle(LoginPortal? portal) async {
    pendingGoogle = portal;
    try {
      final p = await SharedPreferences.getInstance();
      portal == null ? await p.remove(_key) : await p.setString(_key, portal.value);
    } catch (_) {}
  }
}
