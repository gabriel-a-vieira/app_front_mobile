import 'package:flutter/material.dart';

/// Raw color tokens of the app. Widgets should read `Theme.of(context)`
/// (built from these in `app_theme.dart`) and, for status colors, the
/// [StatusColors] getters - never a new hex literal.
///
/// The brand green comes from the Softix logo and is kept for actions
/// (buttons, links, selection); everything else is a neutral gray.
class AppColors {
  AppColors._();

  static const Color brand = Color(0xFF047857);
  static const Color brandLight = Color(0xFF34D399);

  static const Color ink = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightFill = Color(0xFFEEF2F7);
  static const Color lightBorder = Color(0xFFE2E8F0);

  static const Color darkText = Color(0xFFF1F5F9);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkBackground = Color(0xFF0F1419);

  /// Dark-mode equivalent of `colorScheme.surface` - card/list container
  /// backgrounds.
  static const Color darkSurface = Color(0xFF161B22);

  /// Dark-mode equivalent of `colorScheme.surfaceContainerHighest` - dialog
  /// backgrounds and grid header rows (slightly lighter than [darkSurface]).
  static const Color darkSurfaceElevated = Color(0xFF1D232C);

  /// Dark-mode fill color for filled text fields.
  static const Color darkInputFill = Color(0xFF232A34);

  static const Color darkBorder = Color(0xFF2D3540);

  /// Snackbar backgrounds: same in both themes, always under white text.
  static const Color messageSuccess = brand;
  static const Color messageError = Color(0xFFB91C1C);
  static const Color messageInfo = Color(0xFF1D4ED8);
}

/// Colors with a fixed meaning, readable both as text and as an icon on the
/// surfaces of the current theme. For a badge background, use the same color
/// with a low opacity.
extension StatusColors on ColorScheme {
  bool get _isDark => brightness == Brightness.dark;

  /// Active, available, confirmed, linked.
  Color get success =>
      _isDark ? const Color(0xFF4ADE80) : const Color(0xFF166534);

  /// Scheduled: blue so it isn't mistaken for confirmed or for a button.
  Color get info =>
      _isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);

  /// Needs attention, e.g. a no-show.
  Color get warning =>
      _isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E);

  /// Chart fills. Checked for color blindness as a pair, on both surfaces;
  /// never use them for text.
  Color get chartRealized => const Color(0xFF059669);

  Color get chartExpected =>
      _isDark ? const Color(0xFF3B82F6) : const Color(0xFF1D4ED8);

  Color get favorite => const Color(0xFFE5484D);

  Color get rating => const Color(0xFFF59E0B);
}
