import 'package:flutter/material.dart';

import 'colors.dart';

/// PetConnect design system: one Material 3 theme built from the tokens in
/// colors.dart. The fonts are in assets/fonts (see pubspec.yaml).
class AppTheme {
  AppTheme._();

  static const font = 'Nunito';

  /// Titles, buttons and the logo name.
  static const titleFont = 'Fredoka';

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryLight,
      onPrimaryContainer: AppColors.primaryText,
      secondary: AppColors.accent,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lavender,
      onSecondaryContainer: AppColors.text,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
    );

    // Type scale: tight headings, comfortable body copy.
    const text = TextTheme(
      displaySmall: TextStyle(letterSpacing: 0, fontSize: 32, height: 1.15, fontWeight: FontWeight.w600),
      headlineLarge: TextStyle(letterSpacing: 0, fontSize: 30, height: 1.15, fontWeight: FontWeight.w600),
      headlineMedium: TextStyle(letterSpacing: 0, fontSize: 25, height: 1.2, fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(letterSpacing: 0, fontSize: 21, height: 1.3, fontWeight: FontWeight.w600),
      titleLarge: TextStyle(letterSpacing: 0, fontSize: 20, height: 1.3, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(letterSpacing: 0, fontSize: 18, height: 1.3, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(letterSpacing: 0, fontSize: 14, height: 1.4, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(letterSpacing: 0, fontSize: 16, height: 1.5, fontWeight: FontWeight.w500),
      bodyMedium: TextStyle(letterSpacing: 0, fontSize: 14.5, height: 1.45, fontWeight: FontWeight.w500),
      bodySmall: TextStyle(
          letterSpacing: 0, fontSize: 12.5, height: 1.4, fontWeight: FontWeight.w500, color: AppColors.textMuted),
      labelLarge: TextStyle(letterSpacing: 0, fontSize: 16, height: 1.2, fontWeight: FontWeight.w500),
      labelMedium: TextStyle(letterSpacing: 0, fontSize: 13, height: 1.2, fontWeight: FontWeight.w500),
      labelSmall: TextStyle(letterSpacing: 0, fontSize: 11, height: 1.2, fontWeight: FontWeight.w500),
    );
    final base = text.apply(fontFamily: font, bodyColor: AppColors.text, displayColor: AppColors.text);
    TextStyle? title(TextStyle? s) => s?.copyWith(fontFamily: titleFont);
    final textTheme = base.copyWith(
      displaySmall: title(base.displaySmall),
      headlineLarge: title(base.headlineLarge),
      headlineMedium: title(base.headlineMedium),
      headlineSmall: title(base.headlineSmall),
      titleLarge: title(base.titleLarge),
      titleMedium: title(base.titleMedium),
      labelLarge: title(base.labelLarge),
    );

    final controlRadius = BorderRadius.circular(Radii.md);
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button));
    OutlineInputBorder outline(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: controlRadius, borderSide: BorderSide(color: c, width: w));

    return ThemeData(
      useMaterial3: true,
      fontFamily: font,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.background,
      // No ripple: pressed things shrink instead (Press in motion.dart).
      splashFactory: NoSplash.splashFactory,
      highlightColor: AppColors.text.withValues(alpha: 0.05),
      // Pages slide in from the right and can be swiped back.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {for (final p in TargetPlatform.values) p: const CupertinoPageTransitionsBuilder()},
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: AppColors.text, size: 20),
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        foregroundColor: AppColors.text,
        iconTheme: const IconThemeData(color: AppColors.text, size: 22),
        titleTextStyle: textTheme.titleLarge,
        titleSpacing: Space.screen,
        toolbarHeight: 60,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textSubtle),
        labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        prefixIconColor: AppColors.textSubtle,
        suffixIconColor: AppColors.textSubtle,
        prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 20),
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.danger),
        border: outline(AppColors.border),
        enabledBorder: outline(AppColors.borderStrong),
        focusedBorder: outline(AppColors.primaryText, 1.5),
        errorBorder: outline(AppColors.danger),
        focusedErrorBorder: outline(AppColors.danger, 1.5),
        disabledBorder: outline(AppColors.border),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.surfaceMuted,
          disabledForegroundColor: AppColors.textSubtle,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          elevation: 0,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          backgroundColor: AppColors.surface,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: const BorderSide(color: AppColors.borderStrong),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.text),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primaryLight,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => textTheme.labelSmall?.copyWith(
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? AppColors.primaryText : AppColors.textMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 22,
            color: s.contains(WidgetState.selected) ? AppColors.primaryText : AppColors.textMuted,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primaryLight,
        selectedIconTheme: const IconThemeData(color: AppColors.primaryText, size: 22),
        unselectedIconTheme: const IconThemeData(color: AppColors.textMuted, size: 22),
        selectedLabelTextStyle:
            textTheme.labelMedium?.copyWith(color: AppColors.primaryText, fontWeight: FontWeight.w700),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(color: AppColors.textMuted),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primaryLight,
        labelStyle: textTheme.labelMedium,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.textMuted,
        titleTextStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: textTheme.bodySmall,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.borderStrong,
        ),
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.borderStrong,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.xl)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.primary : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.onPrimary),
        side: const BorderSide(color: AppColors.textSubtle, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.primaryText : AppColors.textSubtle,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.surfaceMuted,
        circularTrackColor: Colors.transparent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: AppColors.text, borderRadius: BorderRadius.circular(Radii.sm)),
        textStyle: textTheme.labelMedium?.copyWith(color: Colors.white),
        waitDuration: const Duration(milliseconds: 400),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.text,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        actionTextColor: const Color(0xFFFFB68F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
      ),
    );
  }
}
