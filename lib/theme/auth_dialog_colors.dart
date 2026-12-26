import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Palette of the auth modals (login, cadastro, "recuperar senha"), which
/// are dark in both themes.
class AuthDialogColors {
  AuthDialogColors._();

  static const Color modal = AppColors.darkSurface;
  static const Color header = AppColors.darkSurfaceElevated;
  static const Color border = AppColors.darkBorder;
  static const Color inputFill = AppColors.darkInputFill;
  static const Color socialButton = AppColors.darkBackground;
  static const Color primary = AppColors.brand;
  static const Color primaryDisabled = Color(0xFF3F6B5C);
  static const Color whiteText = AppColors.darkText;
  static const Color softText = Color(0xFFCBD5E1);
  static const Color mutedText = AppColors.darkTextMuted;
  static const Color hintText = AppColors.darkTextMuted;
  static const Color link = AppColors.brandLight;
  static const Color dangerRed = Color(0xFFF87171);
  static const Color closeButton = Color(0xFF38414D);
  static const Color closeButtonBorder = Color(0xFF4A5563);
}
