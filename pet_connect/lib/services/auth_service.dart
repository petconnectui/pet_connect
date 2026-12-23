import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/app_user.dart';
import 'portal_gate.dart';

/// An error whose message can be shown to the user as it is.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AdminOnlyException implements Exception {
  @override
  String toString() => 'This account does not have admin access.';
}

/// Login, register, Google sign-in, role selection and logout (Supabase Auth).
class AuthService {
  SupabaseClient get _db => Supabase.instance.client;
  GoTrueClient get _auth => _db.auth;

  User? get currentUser => _auth.currentUser;
  String? get currentUserId => _auth.currentUser?.id;

  /// Emits the signed-in user's profile row (or null when signed out) and
  /// updates live when it changes (e.g. after the role is chosen).
  Stream<AppUser?> watchAppUser() {
    late final StreamController<AppUser?> controller;
    StreamSubscription<AuthState>? authSub;
    StreamSubscription<List<Map<String, dynamic>>>? profileSub;
    String? watchingId;

    void watch(User? user) {
      if (user?.id == watchingId) return; // token refresh etc.
      profileSub?.cancel();
      profileSub = null;
      watchingId = user?.id;
      if (user == null) {
        controller.add(null);
        return;
      }
      profileSub = _db.from('profiles').stream(primaryKey: ['id']).eq('id', user.id).listen(
            (rows) {
              // An admin blocked this account: sign it out.
              if (rows.isNotEmpty && rows.first['status'] == 'blocked') {
                _auth.signOut();
                return;
              }
              controller.add(
                rows.isNotEmpty
                    ? AppUser.fromMap(rows.first)
                    : AppUser(
                        id: user.id,
                        name: (user.userMetadata?['name'] as String?) ?? '',
                        email: user.email ?? '',
                      ),
              );
            },
            onError: controller.addError,
          );
    }

    controller = StreamController<AppUser?>(
      onListen: () {
        watch(_auth.currentUser);
        if (_auth.currentUser == null) controller.add(null);
        authSub = _auth.onAuthStateChange.listen(
          (state) => watch(state.session?.user),
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await profileSub?.cancel();
        await authSub?.cancel();
      },
    );
    return controller.stream;
  }

  Future<void> signIn({required String email, required String password}) async {
    final res = await _auth.signInWithPassword(email: email.trim(), password: password);
    final row = await _db.from('profiles').select('status').eq('id', res.user!.id).maybeSingle();
    if (row?['status'] == 'blocked') {
      await signOut();
      throw const AuthException('This account has been blocked. Contact PetConnect support.');
    }
  }

  /// Returns true if Supabase wants the email confirmed first
  /// (no session yet). The profile row is created by a database trigger.
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    LoginPortal? portal,
  }) async {
    PortalGate.checking = portal != null;
    try {
      final res = await _auth.signUp(
        email: email.trim(),
        password: password,
        data: {'name': name.trim(), 'phone': phone.trim()},
        emailRedirectTo: SupabaseConfig.authRedirect,
      );
      // Signed up from the Pet Owner / Service Provider tab: that tab sets the role.
      if (res.session != null && portal != null) await enforcePortal(portal);
      return res.session == null;
    } finally {
      PortalGate.checking = false;
    }
  }

  /// Pet Owner / Service Provider login. The password is checked by Supabase,
  /// then the database checks the account's role ([enforcePortal]). A wrong
  /// role is signed out straight away, so it never reaches the other dashboard.
  Future<void> signInAs(LoginPortal portal, {required String email, required String password}) async {
    await PortalGate.setPendingGoogle(null);
    PortalGate.checking = true;
    try {
      await _auth.signInWithPassword(email: email.trim(), password: password);
      await enforcePortal(portal);
    } finally {
      PortalGate.checking = false;
    }
  }

  /// Asks the database whether the signed-in account may use [portal].
  /// Signs out and throws if not.
  Future<void> enforcePortal(LoginPortal portal) async {
    String result;
    try {
      result = (await _db.rpc('login_portal', params: {'p_portal': portal.value})) as String;
    } on PostgrestException catch (e) {
      // Database not updated yet (migration 004): do the same check from the app.
      if (e.code != 'PGRST202' && !e.message.toLowerCase().contains('login_portal')) rethrow;
      result = await _portalCheckFallback(portal);
    }
    if (result == 'ok') return;
    await signOut();
    if (result == 'blocked') {
      throw const AuthException('This account has been blocked. Contact PetConnect support.');
    }
    throw PortalMismatchException(tried: portal, actualRole: result.replaceFirst('wrong:', ''));
  }

  Future<String> _portalCheckFallback(LoginPortal portal) async {
    final row = await _db.from('profiles').select('role, status').eq('id', currentUserId!).maybeSingle();
    if (row?['status'] == 'blocked') return 'blocked';
    final role = row?['role'] as String?;
    if (role == null) {
      await _db.from('profiles').update({'role': portal.value}).eq('id', currentUserId!);
      return 'ok';
    }
    return role == portal.value ? 'ok' : 'wrong:$role';
  }

  /// Opens Google; the app gets the session back through SupabaseConfig.authRedirect.
  /// [portal]: which login form the Google button was on (null = any).
  Future<void> signInWithGoogle({LoginPortal? portal}) async {
    await PortalGate.setPendingGoogle(portal);
    await _auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.authRedirect,
      // Web: open Google in the same tab and come back. Phone: open the browser.
      authScreenLaunchMode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
    );
  }

  /// The database only allows this once, to owner or provider.
  Future<void> setRole(UserRole role) async {
    await _db.from('profiles').update({'role': role.name}).eq('id', currentUserId!);
  }

  /// Signs in, then checks the user is an admin.
  Future<void> adminSignIn({required String email, required String password}) async {
    final res = await _auth.signInWithPassword(email: email.trim(), password: password);
    final row = await _db.from('profiles').select('role').eq('id', res.user!.id).maybeSingle();
    if (row?['role'] != UserRole.admin.name) {
      await signOut();
      throw AdminOnlyException();
    }
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.resetPasswordForEmail(email.trim(), redirectTo: SupabaseConfig.resetRedirect);

  /// Fires when the user opens a password-reset email link.
  Stream<void> get onPasswordRecovery =>
      _auth.onAuthStateChange.where((s) => s.event == AuthChangeEvent.passwordRecovery).map((_) {});

  /// Reset password screen: sets the new password for the recovery session.
  Future<void> updatePassword(String newPassword) async {
    await _auth.updateUser(UserAttributes(password: newPassword));
  }

  /// After a reset: log out on EVERY device, so anyone who had the old
  /// password is kicked out. The user then logs in with the new password.
  Future<void> signOutEverywhere() => _auth.signOut(scope: SignOutScope.global);

  Future<void> updateProfile({String? name, String? phone, String? photoUrl, String? coverUrl}) async {
    await _db.from('profiles').update({
      if (name != null) 'name': name.trim(),
      if (phone != null) 'phone': phone.trim(),
      if (photoUrl != null) 'photo_url': photoUrl,
      if (coverUrl != null) 'cover_url': coverUrl,
    }).eq('id', currentUserId!);
  }

  Future<void> signOut() => _auth.signOut();

  /// Deletes the login and everything that belongs to it. The login no longer exists afterwards,
  /// so only this device is signed out.
  Future<void> deleteAccount() async {
    await _db.rpc('delete_my_account');
    await _auth.signOut(scope: SignOutScope.local);
  }

  // ---------------------------------------------------------------- forgot email

  /// A hidden hint of the email linked to [phone], like "sa****@gmail.com",
  /// or null if no account has that phone number.
  Future<String?> emailHint(String phone) async {
    final result = await _db.rpc('email_hint', params: {'p_phone': phone.trim()});
    return result is String && result.isNotEmpty ? result : null;
  }
}

/// Turns Supabase errors into short messages for a SnackBar.
String authErrorMessage(Object error) {
  if (error is AppException) return error.message;
  if (error is AdminOnlyException) return error.toString();
  if (error is PortalMismatchException) return error.toString();
  if (error is AuthException) {
    final m = error.message.toLowerCase();
    if (error.code == 'same_password' || m.contains('different from the old password')) {
      return 'Your new password must be different from your old one.';
    }
    if (error.code == 'weak_password') return 'That password is too weak. Use 8+ characters with letters and numbers.';
    if (m.contains('only request this after')) {
      final secs = RegExp(r'(\d+) seconds?').firstMatch(m)?.group(1);
      return 'For security, wait ${secs ?? 'a few'} seconds before asking for another link.';
    }
    if (m.contains('auth session missing') || m.contains('session_not_found')) {
      return 'This reset link has expired. Please ask for a new one.';
    }
    if (m.contains('invalid login')) return 'Wrong email or password.';
    if (m.contains('email not confirmed')) {
      return 'Please confirm your email first. Check your inbox.';
    }
    if (m.contains('already registered')) return 'An account already exists for that email.';
    if (m.contains('password')) return error.message;
    if (error.code == 'over_email_send_rate_limit' || m.contains('email rate limit')) {
      return 'Supabase email limit reached (about 2 emails per hour on the free plan). '
          'Try again later, or ask the admin to turn off email confirmation for testing.';
    }
    if (m.contains('rate limit')) return 'Too many attempts. Try again in a few minutes.';
    if (m.contains('provider is not enabled') || m.contains('unsupported provider')) {
      return 'Google sign-in is not switched on yet. The admin must enable it in Supabase.';
    }
    return error.message;
  }
  if (error is PostgrestException) {
    final m = error.message.toLowerCase();
    if (m.contains('bookings_one_per_time')) {
      return 'That time was just booked by someone else. Please pick another time.';
    }
    if (m.contains('reviews_booking_id_key')) return 'You have already reviewed this visit.';
    if (error.code == '42501') return 'You do not have permission to do that.';
    if (error.code == 'PGRST204' ||
        error.code == 'PGRST202' ||
        error.code == 'PGRST205' ||
        (m.contains('does not exist') && (m.contains('column') || m.contains('function') || m.contains('relation')))) {
      return 'The database needs an update: run the files in supabase/migrations/ '
          'in the Supabase SQL Editor, then try again.';
    }
    return error.message;
  }
  if (error is StorageException) return 'Upload failed: ${error.message}';
  final text = error.toString();
  if (text.contains('SocketException') || text.contains('Failed host lookup')) {
    return 'No internet connection.';
  }
  return 'Something went wrong. Please try again.';
}
