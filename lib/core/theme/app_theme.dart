import 'package:flutter/material.dart';

/// Official Dynovas Data brand palette sampled directly from the
/// DYNOVAS INTEGRATED LIMITED parent logo.
class DynovasColors {
  DynovasColors._();

  /// Deep royal blue sampled from the "D" and rising emblem base.
  static const Color royalBlue = Color(0xFF25588F);
  static const Color royalBlueMid = Color(0xFF29619B);

  /// Sky / cyan blue sampled from the rising arrow and "N".
  static const Color skyCyan = Color(0xFF3F9BBB);
  static const Color oceanCyan = Color(0xFF2B81AD);

  /// Vibrant brand green sampled from the interlocking gears and "OV".
  static const Color brandGreen = Color(0xFF66A157);
  static const Color brandGreenLight = Color(0xFF7BAD63);

  /// Warm golden amber sampled from the "V" pillar and "AS".
  static const Color goldenAmber = Color(0xFFCE982F);
  static const Color goldenAmberLight = Color(0xFFD8A03E);

  /// Dark charcoal gray sampled from "INTEGRATED LIMITED".
  static const Color charcoal = Color(0xFF3F3E40);
  static const Color charcoalMuted = Color(0xFF64666B);

  /// Clean fintech light neutral surfaces.
  static const Color scaffoldBackground = Color(0xFFF5F8FC);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFEAF2FA);
  static const Color borderSubtle = Color(0xFFE1E8F0);

  /// Semantic status colors.
  static const Color success = brandGreen;
  static const Color warning = goldenAmber;
  static const Color error = Color(0xFFD14343);

  /// Signature Dynovas hero gradient.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [royalBlue, royalBlueMid, oceanCyan],
  );

  /// Signature tri-color brand accent bar gradient.
  static const LinearGradient spectrumGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [royalBlue, skyCyan, brandGreen, goldenAmber],
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: DynovasColors.royalBlue,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFD9E8F7),
      onPrimaryContainer: const Color(0xFF103054),
      secondary: DynovasColors.brandGreen,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE1F0DC),
      onSecondaryContainer: const Color(0xFF1F4218),
      tertiary: DynovasColors.goldenAmber,
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFFAF0D7),
      onTertiaryContainer: const Color(0xFF523805),
      error: DynovasColors.error,
      onError: Colors.white,
      errorContainer: const Color(0xFFFDE8E8),
      onErrorContainer: const Color(0xFF6B1414),
      surface: DynovasColors.surfaceWhite,
      onSurface: DynovasColors.charcoal,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF9FBFD),
      surfaceContainer: DynovasColors.scaffoldBackground,
      surfaceContainerHigh: const Color(0xFFEDF3F9),
      surfaceContainerHighest: const Color(0xFFE3ECF5),
      onSurfaceVariant: DynovasColors.charcoalMuted,
      outline: const Color(0xFFCBD5E1),
      outlineVariant: DynovasColors.borderSubtle,
      shadow: const Color(0x1A25588F),
      scrim: Colors.black54,
      inverseSurface: DynovasColors.charcoal,
      onInverseSurface: Colors.white,
      inversePrimary: DynovasColors.skyCyan,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: DynovasColors.scaffoldBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: DynovasColors.scaffoldBackground,
        foregroundColor: DynovasColors.charcoal,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: DynovasColors.charcoal,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: DynovasColors.surfaceWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: DynovasColors.borderSubtle),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: DynovasColors.royalBlue,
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
          foregroundColor: DynovasColors.royalBlue,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: DynovasColors.royalBlue, width: 1.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DynovasColors.surfaceWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: DynovasColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: DynovasColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: DynovasColors.royalBlue,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: DynovasColors.error),
        ),
        labelStyle: const TextStyle(
          color: DynovasColors.charcoalMuted,
          fontWeight: FontWeight.w500,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: DynovasColors.surfaceWhite,
        indicatorColor: const Color(0xFFD9E8F7),
        elevation: 6,
        shadowColor: const Color(0x1825588F),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected
                ? DynovasColors.royalBlue
                : DynovasColors.charcoalMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected
                ? DynovasColors.royalBlue
                : DynovasColors.charcoalMuted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: DynovasColors.charcoal,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
