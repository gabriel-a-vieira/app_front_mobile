import 'dart:math';

import 'package:schedule_app_front/theme/app_colors.dart';
import 'package:schedule_app_front/theme/app_theme.dart';
import 'package:schedule_app_front/theme/auth_dialog_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Contrast ratio from WCAG 2.1; 4.5 is the minimum for normal text.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void _expectReadable(String name, Color text, Color background) {
  expect(
    _contrast(text, background),
    greaterThanOrEqualTo(4.5),
    reason: '$name is hard to read',
  );
}

void main() {
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    final colors = theme.colorScheme;

    test('${colors.brightness.name} theme keeps text readable', () {
      _expectReadable('button', colors.onPrimary, colors.primary);
      _expectReadable('error button', colors.onError, colors.error);
      _expectReadable(
        'selected chip',
        colors.onSecondaryContainer,
        colors.secondaryContainer,
      );

      for (final background in [
        theme.scaffoldBackgroundColor,
        colors.surface,
        colors.surfaceContainerHighest,
      ]) {
        _expectReadable('text', colors.onSurface, background);
        _expectReadable('secondary', colors.onSurfaceVariant, background);
        _expectReadable('link', colors.primary, background);
      }

      // Status badges: the color on top of itself at 14%, over a card
      for (final status in [
        colors.success,
        colors.info,
        colors.warning,
        colors.error,
      ]) {
        final badge = Color.alphaBlend(
          status.withValues(alpha: 0.14),
          colors.surface,
        );
        _expectReadable('badge $status', status, badge);
      }
    });
  }

  test('messages and auth modals keep text readable', () {
    for (final background in [
      AppColors.messageSuccess,
      AppColors.messageError,
      AppColors.messageInfo,
    ]) {
      _expectReadable('message', Colors.white, background);
    }

    _expectReadable(
      'auth button',
      AuthDialogColors.whiteText,
      AuthDialogColors.primary,
    );
    _expectReadable('auth link', AuthDialogColors.link, AuthDialogColors.modal);
    _expectReadable(
      'auth hint',
      AuthDialogColors.hintText,
      AuthDialogColors.inputFill,
    );
  });
}
