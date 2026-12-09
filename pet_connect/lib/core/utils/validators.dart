/// Form validators. Each returns an error message, or null when valid.
class Validators {
  Validators._();

  static String? required(String? value, [String field = 'This field']) =>
      (value == null || value.trim().isEmpty) ? '$field is required' : null;

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    final ok = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(value.trim());
    return ok ? null : 'Enter a valid email';
  }

  /// Bangladesh mobile: 01XXXXXXXXX or +880 1XXXXXXXXX (spaces/dashes allowed).
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Phone is required';
    final digits = value.replaceAll(RegExp(r'[\s-]'), '');
    // 01XXXXXXXXX, or +880 / 880 followed by 1XXXXXXXXX (the leading 0 is dropped).
    final ok = RegExp(r'^(?:(?:\+?880)0?|0)1[3-9]\d{8}$').hasMatch(digits);
    return ok ? null : 'Enter a valid Bangladeshi mobile number';
  }

  /// Stronger rule for a NEW password: 8+ characters with a letter and a number.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(value) || !RegExp(r'\d').hasMatch(value)) {
      return 'Use letters and at least one number';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Use at least 6 characters';
    return null;
  }
}
