/// Reads the password-reset link the app was opened with (web), BEFORE
/// Supabase handles it, so the reset screen knows exactly what happened:
///
///   /reset-password?code=...                 -> valid link, Supabase checks the token
///   /reset-password#error_code=otp_expired   -> link older than 2 minutes / already used
///
/// The token itself is checked by Supabase on its server (one use only,
/// expires after the time set in Supabase -> Auth -> Email OTP expiration).
class RecoveryLink {
  RecoveryLink._();

  /// The app was opened from a reset link that carries a one-time code.
  static bool hasCode = false;

  /// Supabase rejected the link: 'otp_expired', 'access_denied', ...
  static String? errorCode;
  static String? errorText;

  static void capture(Uri uri) {
    if (!uri.path.endsWith('/reset-password')) return;
    final params = <String, String>{
      ...uri.queryParameters,
      if (uri.fragment.contains('=')) ...Uri.splitQueryString(uri.fragment),
    };
    hasCode = (params['code'] ?? '').isNotEmpty;
    final err = params['error_code'] ?? params['error'];
    if (err != null && err.isNotEmpty) {
      errorCode = err;
      errorText = params['error_description']?.replaceAll('+', ' ');
    }
  }

  static bool get expired => errorCode == 'otp_expired' || (errorText ?? '').toLowerCase().contains('expired');

  /// Called after the password is changed, so the link can't be "reused" in this tab.
  static void clear() {
    hasCode = false;
    errorCode = null;
    errorText = null;
  }
}
