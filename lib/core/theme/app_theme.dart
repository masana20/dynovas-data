import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';

export '../utils/app_colors.dart';
export '../utils/app_text_styles.dart';

/// Compatibility palette wrapper backed by [AppColors].
class DynovasColors {
  DynovasColors._();

  static const Color royalBlue = AppColors.richMahogany;
  static const Color royalBlueMid = AppColors.burntCopper;
  static const Color skyCyan = AppColors.ctaCopper;
  static const Color oceanCyan = AppColors.burntCopper;
  static const Color brandGreen = AppColors.success;
  static const Color brandGreenLight = Color(0xFF22C55E);
  static const Color goldenAmber = AppColors.warmCaramel;
  static const Color goldenAmberLight = Color(0xFFE8A474);
  static const Color charcoal = AppColors.textPrimary;
  static const Color charcoalMuted = AppColors.textSecondary;

  static const Color scaffoldBackground = AppColors.pureWhite;
  static const Color surfaceWhite = AppColors.pureWhite;
  static const Color surfaceTint = AppColors.warmCream;
  static const Color borderSubtle = AppColors.hairlineBorder;

  static const Color success = AppColors.success;
  static const Color warning = AppColors.warning;
  static const Color error = AppColors.error;

  static const LinearGradient brandGradient = AppColors.walletGradient;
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
      tertiaryContainer: Color(0xFFFBECE0),
      onTertiaryContainer: AppColors.darkChocolate,
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: AppColors.errorBg,
      onErrorContainer: Color(0xFF991B1B),
      surface: AppColors.pureWhite,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.pureWhite,
      surfaceContainerLow: AppColors.pureWhite,
      surfaceContainer: AppColors.warmCream,
      surfaceContainerHigh: Color(0xFFF5EFEA),
      surfaceContainerHighest: Color(0xFFEDE6E1),
      onSurfaceVariant: AppColors.textSecondary,
      outline: Color(0xFFD1D5DB),
      outlineVariant: AppColors.hairlineBorder,
      shadow: Color(0x14000000),
      scrim: Colors.black54,
      inverseSurface: AppColors.deepEspresso,
      onInverseSurface: Colors.white,
      inversePrimary: AppColors.warmCaramel,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: AppTextStyles.baseTextTheme,
      scaffoldBackgroundColor: AppColors.pureWhite,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.pureWhite,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.4,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.pureWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.hairlineBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.richMahogany,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.05,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.richMahogany,
          minimumSize: const Size.fromHeight(46),
          side: const BorderSide(color: AppColors.hairlineBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFAFAFA),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.hairlineBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.hairlineBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.richMahogany,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairlineBorder,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
