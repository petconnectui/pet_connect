import 'package:flutter/material.dart';

/// PetConnect colours: the teal from the original designs plus warm,
/// friendly extras (sunny yellow, peach, mint, bubblegum) for a playful feel.
class AppColors {
  AppColors._();

  static const primary = Color(0xFF005C59); // teal: buttons, selected tabs
  static const primaryLight = Color(0xFFDDF1EE); // teal tint: chips, icon bubbles
  static const background = Color(0xFFFFFAF4); // warm cream screen background
  static const surface = Colors.white; // cards, inputs
  static const lavender = Color(0xFFEDEBFF); // secondary button
  static const border = Color(0xFFEFE7DD); // soft warm border

  static const text = Color(0xFF1E2230);
  static const textMuted = Color(0xFF6E7280);

  static const accent = Color(0xFFFF7A45); // friendly orange
  static const accentLight = Color(0xFFFFEADF);

  // Playful extras
  static const sunny = Color(0xFFFFC542); // stars, highlights
  static const sunnyLight = Color(0xFFFFF4D6);
  static const mint = Color(0xFF3CC9A0);
  static const mintLight = Color(0xFFDDF7EE);
  static const bubblegum = Color(0xFFFF7BAC);
  static const bubblegumLight = Color(0xFFFFE6F0);
  static const sky = Color(0xFF5B8DEF);
  static const skyLight = Color(0xFFE3ECFF);

  static const success = Color(0xFF1E9E6A); // Confirmed, Verified, Active
  static const successLight = Color(0xFFE3F5EC);
  static const warning = Color(0xFFE0A21B); // Pending
  static const warningLight = Color(0xFFFDF3DE);
  static const danger = Color(0xFFE05252); // Cancelled, Blocked, Reject
  static const dangerLight = Color(0xFFFDE8E8);

  /// Card shadow: soft and warm instead of hard borders.
  static const softShadow = [
    BoxShadow(color: Color(0x14A0643C), blurRadius: 18, offset: Offset(0, 6)),
  ];

  /// A colour pair per service category, used on chips, tiles and banners.
  static ({Color fg, Color bg}) category(String c) => switch (c) {
        'grooming' => (fg: bubblegum, bg: bubblegumLight),
        'vet' => (fg: sky, bg: skyLight),
        'sitting' => (fg: const Color(0xFFD99A00), bg: sunnyLight),
        'daycare' => (fg: mint, bg: mintLight),
        _ => (fg: primary, bg: primaryLight),
      };
}
