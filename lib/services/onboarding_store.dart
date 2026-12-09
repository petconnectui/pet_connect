import 'package:shared_preferences/shared_preferences.dart';

/// Remembers (on this phone / browser) that the onboarding slides were seen,
/// so they only show the first time. Logging out later goes to the
/// Log in / Create account screen instead.
class OnboardingStore {
  OnboardingStore._();

  static const _key = 'onboarding_done';
  static bool done = false;

  /// Called once in main() before the app starts.
  static Future<void> load() async {
    try {
      done = (await SharedPreferences.getInstance()).getBool(_key) ?? false;
    } catch (_) {
      done = false; // storage unavailable: just show onboarding
    }
  }

  static Future<void> finish() async {
    done = true;
    try {
      await (await SharedPreferences.getInstance()).setBool(_key, true);
    } catch (_) {}
  }
}
