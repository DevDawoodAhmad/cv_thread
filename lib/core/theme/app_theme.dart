import 'package:flutter/material.dart';

import '../motion.dart';
import 'app_colors.dart';
import 'cv_typography.dart';

abstract final class AppTheme {
  static const double horizontalScreenInset = 20;
  static const double rowPadding = 16;
  static const double cardRadius = 22;
  static const double buttonRadius = 999;

  /// The one shadow used by every raised panel.
  static const softShadow = [
    BoxShadow(color: Color(0x1F7A3E1D), blurRadius: 14, offset: Offset(0, 5)),
  ];

  static OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        borderSide: BorderSide(color: color, width: width),
      );

  static final ColorScheme _scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
    surface: AppColors.surface,
    primary: AppColors.primary,
    secondary: AppColors.teal,
    error: AppColors.error,
  ).copyWith(
    onPrimary: AppColors.background,
    primaryContainer: const Color(0xFFFFDCC2),
    onPrimaryContainer: const Color(0xFF3A1500),
    secondaryContainer: const Color(0xFFFFE8D6),
    onSecondaryContainer: const Color(0xFF3A1500),
    onSecondary: AppColors.background,
    onSurface: AppColors.primaryText,
    onError: AppColors.background,
    surfaceContainerLowest: AppColors.background,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.raisedSurface,
    outline: AppColors.outline,
  );

  static ThemeData get dark => light; // old name, used by tests

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: _scheme,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    fontFamily: 'PlusJakartaSans',
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.3),
      headlineMedium: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.5),
      titleMedium: TextStyle(fontWeight: FontWeight.w700),
      titleSmall: TextStyle(fontWeight: FontWeight.w700),
      labelLarge: TextStyle(fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(height: 1.45),
      bodyMedium: TextStyle(height: 1.45),
      bodySmall: TextStyle(height: 1.45),
    ),
    visualDensity: VisualDensity.standard,
    iconTheme: const IconThemeData(color: AppColors.secondaryText),
    primaryIconTheme: const IconThemeData(color: AppColors.primary),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: AppColors.primaryText),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
    ),
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SmoothPageTransitions(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: SmoothPageTransitions(),
        TargetPlatform.linux: SmoothPageTransitions(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.primaryText,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: const Color(0x557A3E1D),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
      ),
    ),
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
        elevation: 5,
        shadowColor: const Color(0x99C2410C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 76,
      elevation: 0,
      shadowColor: const Color(0x667A3E1D),
      backgroundColor: AppColors.surface,
      indicatorColor: const Color(0xFFFFDCC2),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? AppColors.primary : AppColors.secondaryText,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        );
      }),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
      s.contains(WidgetState.selected)
          ? Colors.white
          : const Color(0xFF6B4E45)),
      trackColor: WidgetStateProperty.resolveWith((s) =>
      s.contains(WidgetState.selected)
          ? AppColors.primary
          : const Color(0xFFF3DFC3)),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
      s.contains(WidgetState.selected)
          ? AppColors.primary
          : const Color(0xFF6B4E45)),
    ),
    dialogTheme: DialogThemeData(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      elevation: 8,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    chipTheme: const ChipThemeData(shape: StadiumBorder()),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.primary,
      textColor: AppColors.primaryText,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
    ),
    snackBarTheme: const SnackBarThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
      backgroundColor: AppColors.raisedSurface,
      contentTextStyle: TextStyle(color: AppColors.primaryText),
      behavior: SnackBarBehavior.floating,
    ),
  );
}