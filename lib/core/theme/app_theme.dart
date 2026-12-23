import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'cv_typography.dart';

abstract final class AppTheme {
  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.teal,
      surface: AppColors.surface,
      error: AppColors.aiAccent,
    ),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: CvTypography.defaultBodyFamily,
  );
}
