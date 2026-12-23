import 'package:flutter/material.dart';

/// PetConnect design tokens: colour.
///
/// Warm and photo-led: one orange for actions, lavender and purple as the
/// second voice, cream behind everything.
///
/// Orange is a light colour, so white text on it is hard to read (2.7:1).
/// Two rules keep the app readable:
/// - text and icons ON orange use [onPrimary] (charcoal)
/// - orange text, links and icons use [primaryText] (the darker orange)
class AppColors {
  AppColors._();

  // Brand
  static const primary = Color(0xFFF47B3B); // fills: buttons, selection
  static const onPrimary = Color(0xFF29252A); // text and icons on primary
  static const primaryText = Color(0xFFC2410C); // links, icons, small text
  static const primaryDark = primaryText;
  static const primaryLight = Color(0xFFFFF0E7); // tint: selected rows, icon tiles

  static const lavender = Color(0xFFDCD5F3);
  static const lavenderLight = Color(0xFFF2EFFB);
  static const blush = Color(0xFFF6E4DC);

  // Neutrals (warm)
  static const background = Color(0xFFFFF6F0); // app canvas (cream)
  static const surface = Colors.white; // cards, inputs, sheets
  static const surfaceMuted = Color(0xFFFAEDE5); // secondary surfaces, skeletons
  static const border = Color(0xFFF1E3DA); // hairlines
  static const borderStrong = Color(0xFFDCC9BE); // input and button outlines
  static const text = Color(0xFF29252A); // headings, body
  static const textMuted = Color(0xFF6B6570); // secondary text (AA on cream)
  static const textSubtle = Color(0xFF77717D); // captions, placeholders

  // Accent (badges, booked slots, secondary highlights)
  static const accent = Color(0xFF7C3AED);
  static const accentLight = lavenderLight;
  static const rating = Color(0xFFF59E0B); // stars only; the number sits next to it

  // Semantic (dark enough to be used as text)
  static const success = Color(0xFF15803D);
  static const successLight = Color(0xFFE6F6EB);
  static const warning = Color(0xFFA34A06);
  static const warningLight = Color(0xFFFFF1D9);
  static const danger = Color(0xFFB42318);
  static const dangerLight = Color(0xFFFDECEA);
  static const info = Color(0xFF1D4ED8);
  static const infoLight = Color(0xFFEAF0FD);

  /// Readable text colour for any filled shape (avatars, badges).
  static Color on(Color background) => background.computeLuminance() > 0.22 ? text : Colors.white;

  /// Soft lift for white cards on cream.
  static const softShadow = [
    BoxShadow(color: Color(0x0F7A4A2E), blurRadius: 16, offset: Offset(0, 4)),
  ];
  static const floatingShadow = [
    BoxShadow(color: Color(0x1F5A3622), blurRadius: 28, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x0A5A3622), blurRadius: 4, offset: Offset(0, 1)),
  ];

  /// Each service category has its own quiet tint.
  static ({Color fg, Color bg}) category(String c) => switch (c) {
        'vet' => (fg: const Color(0xFF5B34B5), bg: const Color(0xFFE9E4F8)),
        'sitting' => (fg: const Color(0xFF8A4327), bg: blush),
        'walking' => (fg: success, bg: successLight),
        'training' => (fg: info, bg: infoLight),
        'daycare' => (fg: const Color(0xFF8A5200), bg: const Color(0xFFFFEBC8)),
        _ => (fg: primaryText, bg: const Color(0xFFFFE6D8)),
      };
}

/// Spacing scale (4-point).
class Space {
  Space._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  /// Left and right margin of every screen.
  static const screen = 20.0;
}

/// Corner radius scale.
class Radii {
  Radii._();
  static const sm = 12.0; // small controls, tags
  static const md = 18.0; // inputs, tiles
  static const button = 26.0; // buttons and search: fully round
  static const lg = 24.0; // cards
  static const xl = 32.0; // sheets, dialogs, large media
  static const pill = 999.0; // filters, status
}
