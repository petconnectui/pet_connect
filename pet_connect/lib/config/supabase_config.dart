import 'package:flutter/foundation.dart' show kIsWeb;

/// Supabase project: pet-connect (organization PetConnect).
/// Dashboard: https://supabase.com/dashboard/project/yoeudvkckagqdjqdgspe
///
/// The publishable key is safe to ship in the app: every table is protected
/// by Row Level Security (see supabase/schema.sql). Never put the
/// secret key (sb_secret_...) in the app.
class SupabaseConfig {
  SupabaseConfig._();

  static const url = 'https://yoeudvkckagqdjqdgspe.supabase.co';
  static const publishableKey = 'sb_publishable_lthMNzNKe11Z-_Xjehl39g_EF8ZQUgz';

  /// Android/iOS deep link for Google sign-in, email confirmation and
  /// password reset. Must match the intent filter in AndroidManifest.xml and
  /// Supabase > Authentication > URL Configuration > Redirect URLs.
  static const mobileRedirect = 'io.petconnect.app://login-callback';

  /// Folder the web app is served from. '/' locally; the GitHub Pages build
  /// passes --dart-define=APP_BASE=/pet_connect/ (see .github/workflows/deploy.yml).
  static const appBase = String.fromEnvironment('APP_BASE', defaultValue: '/');

  /// Where Supabase email links return to: the phone app's deep link, or,
  /// when running in a browser, the address the app is open at
  /// (e.g. http://localhost:8080/). That address must also be in Redirect URLs.
  static String get authRedirect => kIsWeb ? '${Uri.base.origin}$appBase' : mobileRedirect;

  /// Password-reset links open the "Set a new password" screen directly.
  static String get resetRedirect => kIsWeb ? '${Uri.base.origin}${appBase}reset-password' : mobileRedirect;
}
