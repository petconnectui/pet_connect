import 'package:flutter/material.dart';

/// Colours taken from the PetConnect UI designs (design/ folder).
class AppColors {
  AppColors._();

  static const primary = Color(0xFF005C59); // dark teal: buttons, selected tabs
  static const primaryLight = Color(0xFFE6F0EF); // teal tint: logo tile, chips
  static const background = Color(0xFFF7F8FD); // screen background
  static const surface = Colors.white; // cards, inputs
  static const lavender = Color(0xFFEBEEFF); // secondary button, role toggle
  static const border = Color(0xFFE2E3E8); // input and card borders

  static const text = Color(0xFF14181F);
  static const textMuted = Color(0xFF6B7280);

  static const accent = Color(0xFFF26B3A); // orange: avatars, "Forgot password?", Rebook
  static const accentLight = Color(0xFFFCEEE3);

  static const success = Color(0xFF1E9E6A); // Confirmed, Verified, Active
  static const successLight = Color(0xFFE3F5EC);
  static const warning = Color(0xFFE0A21B); // Pending
  static const warningLight = Color(0xFFFDF3DE);
  static const danger = Color(0xFFD64545); // Cancelled, Blocked, Reject
  static const dangerLight = Color(0xFFFBE7E7);
}
