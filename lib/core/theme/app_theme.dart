import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';

export '../utils/app_colors.dart';
export '../utils/app_text_styles.dart';

/// Compatibility palette wrapper backed by [AppColors] so existing screens
/// immediately adopt the updated Dynovas Data copper/mahogany brand theme.
class DynovasColors {
  DynovasColors._();

  static const Color royalBlue = AppColors.richMahogany;
  static const Color royalBlueMid = AppColors.burntCopper;
  static const Color skyCyan = AppColors.ctaCopper;
  static const Color oceanCyan = AppColors.burntCopper;
  static const Color brandGreen = AppColors.success;
  static const Color brandGreenLight = Color(0xFF43A047);
  static const Color goldenAmber = AppColors.warmCaramel;
  static const Color goldenAmberLight = Color(0xFFE8A474);
  static const Color charcoal = AppColors.textPrimary;
  static const Color charcoalMuted = AppColors.textSecondary;

  static const Color scaffoldBackground = AppColors.warmSurfaceTint;
  static const Color surfaceWhite = AppColors.pureWhite;
  static const Color surfaceTint = AppColors.warmCream;
  static const Color borderSubtle = AppColors.warmBorder;

  static const Color success = AppColors.success;
  static const Color warning = AppColors.warning;
  static const Color error = AppColors.error;

  static const LinearGradient brandGradient = AppColors.heroGradient;
  static const LinearGradient spectrumGradient = AppColors.accentBarGradient;
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.richMahogany,
      onPrimary: Colors.white,
      primaryContainer: AppColors.warmContainer,
      onPrimaryContainer: AppColors.deepEspresso,
      secondary: AppColors.ctaCopper,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.warmCream,
      onSecondaryContainer: AppColors.darkChocolate,
      tertiary: AppColors.warmCaramel,
      onTertiary: AppColors.deepEspresso,
      tertiaryContainer: Color(0xFFFBE9DC),
      onTertiaryContainer: AppColors.darkChocolate,
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: Color(0xFFFDE8E8),
      onErrorContainer: Color(0xFF6B1414),
      surface: AppColors.pureWhite,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.pureWhite,
      surfaceContainerLow: AppColors.warmSurfaceTint,
      surfaceContainer: AppColors.warmCream,
      surfaceContainerHigh: Color(0xFFF2E8E3),
      surfaceContainerHighest: Color(0xFFEADCD5),
      onSurfaceVariant: AppColors.textSecondary,
      outline: Color(0xFFD5C3B9),
      outlineVariant: AppColors.warmBorder,
      shadow: Color(0x1F491903),
      scrim: Colors.black54,
      inverseSurface: AppColors.deepEspresso,
      onInverseSurface: Colors.white,
      inversePrimary: AppColors.warmCaramel,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: AppTextStyles.baseTextTheme,
      scaffoldBackgroundColor: AppColors.warmSurfaceTint,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.warmSurfaceTint,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.pureWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.warmBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.richMahogany,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.richMahogany,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: AppColors.richMahogany, width: 1.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.pureWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.warmBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.warmBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.richMahogany,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.pureWhite,
        indicatorColor: AppColors.warmContainer,
        elevation: 6,
        shadowColor: const Color(0x18491903),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected
                ? AppColors.richMahogany
                : AppColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected
                ? AppColors.richMahogany
                : AppColors.textSecondary,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.deepEspresso,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
