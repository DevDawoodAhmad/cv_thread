import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'cv_typography.dart';

abstract final class AppTheme {
  static const double horizontalScreenInset = 20;
  static const double rowPadding = 16;
  static const double cardRadius = 14;
  static const double buttonRadius = 999;

  static OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        borderSide: BorderSide(color: color, width: width),
      );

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
      error: AppColors.error,
      onError: AppColors.background,
      outline: AppColors.outline,
    ),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: CvTypography.defaultBodyFamily,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.raisedSurface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: _border(AppColors.outline),
      enabledBorder: _border(AppColors.outline),
      disabledBorder: _border(AppColors.outline),
      focusedBorder: _border(AppColors.primary, 1.6),
      errorBorder: _border(AppColors.error),
      focusedErrorBorder: _border(AppColors.error, 1.6),
      hintStyle: const TextStyle(color: AppColors.hintText, fontSize: 13),
      labelStyle: const TextStyle(color: AppColors.secondaryText, fontSize: 14),
      floatingLabelStyle: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.w600,
      ),
      helperStyle: const TextStyle(color: AppColors.hintText, fontSize: 12),
      errorStyle: const TextStyle(color: AppColors.error, fontSize: 12),

      errorMaxLines: 2,
      prefixIconColor: AppColors.hintText,
      suffixIconColor: AppColors.hintText,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.primary,
      selectionHandleColor: AppColors.primary,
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
