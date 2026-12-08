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

  /// Bangladesh mobile: 01XXXXXXXXX or +8801XXXXXXXXX (spaces/dashes allowed).
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Phone is required';
    final digits = value.replaceAll(RegExp(r'[\s-]'), '');
    final ok = RegExp(r'^(\+?880)?01[3-9]\d{8}$').hasMatch(digits);
    return ok ? null : 'Enter a valid Bangladeshi mobile number';
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Use at least 6 characters';
    return null;
  }
}
