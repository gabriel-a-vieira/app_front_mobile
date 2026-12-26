import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Light and dark themes of the app. Without these, Flutter falls back to
/// its default purple palette.
class AppTheme {
  AppTheme._();

  static final ThemeData light = _build(
    const ColorScheme.light(
      primary: AppColors.brand,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD1FAE5),
      onPrimaryContainer: Color(0xFF064E3B),
      secondary: Color(0xFF475569),
      onSecondary: Colors.white,
      // Selected chips, segmented buttons
      secondaryContainer: Color(0xFFD1FAE5),
      onSecondaryContainer: Color(0xFF064E3B),
      tertiary: Color(0xFF1D4ED8),
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFDBEAFE),
      onTertiaryContainer: Color(0xFF1E3A8A),
      error: Color(0xFFC81E1E),
      onError: Colors.white,
      errorContainer: Color(0xFFFEE2E2),
      onErrorContainer: Color(0xFF7F1D1D),
      surface: Colors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: Color(0xFF475569),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Colors.white,
      surfaceContainerHighest: AppColors.lightFill,
      outline: AppColors.inkMuted,
      outlineVariant: AppColors.lightBorder,
      inverseSurface: Color(0xFF1E293B),
      onInverseSurface: AppColors.lightBackground,
      inversePrimary: AppColors.brandLight,
      surfaceTint: Colors.transparent,
    ),
    AppColors.lightBackground,
  );

  static final ThemeData dark = _build(
    const ColorScheme.dark(
      primary: AppColors.brandLight,
      onPrimary: Color(0xFF022C22),
      primaryContainer: Color(0xFF065F46),
      onPrimaryContainer: Color(0xFFD1FAE5),
      secondary: Color(0xFFCBD5E1),
      onSecondary: AppColors.ink,
      secondaryContainer: Color(0xFF065F46),
      onSecondaryContainer: Color(0xFFD1FAE5),
      tertiary: Color(0xFF60A5FA),
      onTertiary: AppColors.ink,
      tertiaryContainer: Color(0xFF1E3A8A),
      onTertiaryContainer: Color(0xFFDBEAFE),
      error: Color(0xFFF87171),
      onError: Color(0xFF2A0A0A),
      errorContainer: Color(0xFF7F1D1D),
      onErrorContainer: Color(0xFFFEE2E2),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
      onSurfaceVariant: Color(0xFFCBD5E1),
      surfaceContainerLowest: AppColors.darkBackground,
      surfaceContainerLow: AppColors.darkSurface,
      surfaceContainer: AppColors.darkSurfaceElevated,
      surfaceContainerHigh: AppColors.darkSurfaceElevated,
      surfaceContainerHighest: AppColors.darkInputFill,
      outline: AppColors.darkTextMuted,
      outlineVariant: AppColors.darkBorder,
      inverseSurface: AppColors.darkText,
      onInverseSurface: AppColors.ink,
      inversePrimary: AppColors.brand,
      surfaceTint: Colors.transparent,
    ),
    AppColors.darkBackground,
  );

  static ThemeData _build(ColorScheme colorScheme, Color background) {
    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      dividerTheme: DividerThemeData(color: colorScheme.outlineVariant),
      // Only matters on phones: leaves dialogs as wide as the screen allows.
      dialogTheme: const DialogThemeData(
        insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      ),
    );
  }
}
