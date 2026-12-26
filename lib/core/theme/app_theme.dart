import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'cv_typography.dart';

abstract final class AppTheme {
  static const double horizontalScreenInset = 20;
  static const double rowPadding = 16;
  static const double cardRadius = 14;
  static const double buttonRadius = 999;
  static const Color _inputBorder = Color(0x662D403D);

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.background,
      secondary: AppColors.teal,
      onSecondary: AppColors.background,
      surface: AppColors.surface,
      onSurface: AppColors.primaryText,
      error: AppColors.aiAccent,
      onError: AppColors.background,
    ),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: CvTypography.defaultBodyFamily,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.raisedSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        borderSide: const BorderSide(color: AppColors.aiAccent, width: 2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        borderSide: const BorderSide(color: AppColors.aiAccent, width: 2),
      ),
      hintStyle: const TextStyle(color: AppColors.secondaryText),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.raisedSurface,
      contentTextStyle: TextStyle(color: AppColors.primaryText),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
