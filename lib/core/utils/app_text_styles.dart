import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Calibrated responsive typography scale for clean, refined mobile fintech UI
/// across compact (320px), standard (375–390px), and large (430px+) screens.
class AppTextStyles {
  AppTextStyles._();

  static const double _baseDesignWidth = 375.0;
  static const double _minWidthScale = 0.88;
  static const double _maxWidthScale = 1.12;

  /// Returns a clamped width-based scale factor for the current viewport.
  static double widthScale(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 0) return 1.0;
    return (width / _baseDesignWidth).clamp(_minWidthScale, _maxWidthScale);
  }

  /// Scales a base font size [baseSize] responsively for the current mobile width.
  static double sp(BuildContext context, double baseSize) {
    final scaled = baseSize * widthScale(context);
    return math.max(10.0, double.parse(scaled.toStringAsFixed(2)));
  }

  /// Clamps system accessibility [TextScaler] to prevent layout breakage
  /// while honoring user font-size preferences.
  static TextScaler clampedTextScaler(BuildContext context) {
    return MediaQuery.textScalerOf(
      context,
    ).clamp(minScaleFactor: 0.85, maxScaleFactor: 1.25);
  }

  // ── Display & Wallet Balance ──────────────────────────────────────────────

  static TextStyle display(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 26),
    fontWeight: FontWeight.w700,
    height: 1.18,
    letterSpacing: -0.45,
    color: color,
  );

  static TextStyle walletBalance(
    BuildContext context, {
    Color color = AppColors.pureWhite,
  }) => TextStyle(
    fontSize: sp(context, 22),
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.3,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: color,
  );

  // ── Page & Section Headlines ──────────────────────────────────────────────

  static TextStyle headlineLarge(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 22),
    fontWeight: FontWeight.w700,
    height: 1.24,
    letterSpacing: -0.3,
    color: color,
  );

  static TextStyle headlineMedium(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 20),
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.25,
    color: color,
  );

  static TextStyle headlineSmall(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 17),
    fontWeight: FontWeight.w600,
    height: 1.28,
    letterSpacing: -0.2,
    color: color,
  );

  // ── Section & Row Titles ──────────────────────────────────────────────────

  static TextStyle titleLarge(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 15.5),
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.15,
    color: color,
  );

  static TextStyle titleMedium(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 14.5),
    fontWeight: FontWeight.w600,
    height: 1.32,
    color: color,
  );

  static TextStyle titleSmall(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 13.5),
    fontWeight: FontWeight.w500,
    height: 1.32,
    color: color,
  );

  // ── Body Copy ─────────────────────────────────────────────────────────────

  static TextStyle bodyLarge(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 14.5),
    fontWeight: FontWeight.w400,
    height: 1.48,
    color: color,
  );

  static TextStyle bodyMedium(
    BuildContext context, {
    Color color = AppColors.textSecondary,
  }) => TextStyle(
    fontSize: sp(context, 13.5),
    fontWeight: FontWeight.w400,
    height: 1.46,
    color: color,
  );

  static TextStyle bodySmall(
    BuildContext context, {
    Color color = AppColors.textSecondary,
  }) => TextStyle(
    fontSize: sp(context, 12),
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: color,
  );

  // ── Labels, Buttons, Captions & Amounts ───────────────────────────────────

  static TextStyle button(
    BuildContext context, {
    Color color = AppColors.pureWhite,
  }) => TextStyle(
    fontSize: sp(context, 14.5),
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.05,
    color: color,
  );

  static TextStyle labelLarge(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 13),
    fontWeight: FontWeight.w600,
    height: 1.25,
    color: color,
  );

  static TextStyle labelMedium(
    BuildContext context, {
    Color color = AppColors.textSecondary,
  }) => TextStyle(
    fontSize: sp(context, 12),
    fontWeight: FontWeight.w500,
    height: 1.25,
    color: color,
  );

  static TextStyle labelSmall(
    BuildContext context, {
    Color color = AppColors.textSecondary,
  }) => TextStyle(
    fontSize: sp(context, 11),
    fontWeight: FontWeight.w400,
    height: 1.22,
    color: color,
  );

  static TextStyle badge(
    BuildContext context, {
    Color color = AppColors.richMahogany,
  }) => TextStyle(
    fontSize: sp(context, 10),
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: 0.25,
    color: color,
  );

  static TextStyle price(
    BuildContext context, {
    Color color = AppColors.textPrimary,
    double baseSize = 14.5,
  }) => TextStyle(
    fontSize: sp(context, baseSize),
    fontWeight: FontWeight.w700,
    height: 1.2,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: color,
  );

  /// Base Material 3 [TextTheme] used in [AppTheme].
  static TextTheme get baseTextTheme => const TextTheme(
    displayLarge: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.45,
      color: AppColors.textPrimary,
    ),
    headlineLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      color: AppColors.textPrimary,
    ),
    headlineMedium: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.25,
      color: AppColors.textPrimary,
    ),
    headlineSmall: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    titleLarge: TextStyle(
      fontSize: 15.5,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    titleSmall: TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 14.5,
      fontWeight: FontWeight.w400,
      height: 1.48,
      color: AppColors.textPrimary,
    ),
    bodyMedium: TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w400,
      height: 1.46,
      color: AppColors.textSecondary,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.4,
      color: AppColors.textSecondary,
    ),
    labelLarge: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w400,
      color: AppColors.textSecondary,
    ),
  );
}

extension ResponsiveTextContext on BuildContext {
  double sp(double baseSize) => AppTextStyles.sp(this, baseSize);
  double get textWidthScale => AppTextStyles.widthScale(this);
}
