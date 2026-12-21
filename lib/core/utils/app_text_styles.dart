import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Responsive typography utilities for consistent, overflow-safe text across
/// compact (320px), standard (375–390px), and large (430px+) mobile screens.
class AppTextStyles {
  AppTextStyles._();

  /// Base design width used to compute responsive font scale.
  static const double _baseDesignWidth = 375.0;

  /// Safe responsive scale bounds so text stays readable on small phones
  /// without growing excessively on large phones or tablets.
  static const double _minWidthScale = 0.86;
  static const double _maxWidthScale = 1.18;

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

  /// Clamps the system accessibility [TextScaler] to prevent layout breakage
  /// while still honoring user font-size preferences.
  static TextScaler clampedTextScaler(BuildContext context) {
    return MediaQuery.textScalerOf(
      context,
    ).clamp(minScaleFactor: 0.85, maxScaleFactor: 1.30);
  }

  // ── Display & Hero ────────────────────────────────────────────────────────

  static TextStyle display(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 30),
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: -0.6,
    color: color,
  );

  static TextStyle walletBalance(
    BuildContext context, {
    Color color = AppColors.pureWhite,
  }) => TextStyle(
    fontSize: sp(context, 28),
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: -0.5,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: color,
  );

  // ── Headlines ─────────────────────────────────────────────────────────────

  static TextStyle headlineLarge(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 24),
    fontWeight: FontWeight.w800,
    height: 1.22,
    letterSpacing: -0.35,
    color: color,
  );

  static TextStyle headlineMedium(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 20),
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.25,
    color: color,
  );

  static TextStyle headlineSmall(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 18),
    fontWeight: FontWeight.w700,
    height: 1.28,
    letterSpacing: -0.2,
    color: color,
  );

  // ── Section & Card Titles ─────────────────────────────────────────────────

  static TextStyle titleLarge(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 16.5),
    fontWeight: FontWeight.w800,
    height: 1.3,
    color: color,
  );

  static TextStyle titleMedium(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 15),
    fontWeight: FontWeight.w700,
    height: 1.32,
    color: color,
  );

  static TextStyle titleSmall(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 14),
    fontWeight: FontWeight.w700,
    height: 1.32,
    color: color,
  );

  // ── Body Copy ─────────────────────────────────────────────────────────────

  static TextStyle bodyLarge(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 15),
    fontWeight: FontWeight.w500,
    height: 1.5,
    color: color,
  );

  static TextStyle bodyMedium(
    BuildContext context, {
    Color color = AppColors.textSecondary,
  }) => TextStyle(
    fontSize: sp(context, 14),
    fontWeight: FontWeight.w400,
    height: 1.48,
    color: color,
  );

  static TextStyle bodySmall(
    BuildContext context, {
    Color color = AppColors.textSecondary,
  }) => TextStyle(
    fontSize: sp(context, 12.5),
    fontWeight: FontWeight.w400,
    height: 1.42,
    color: color,
  );

  // ── Labels, Buttons, Chips & Captions ─────────────────────────────────────

  static TextStyle button(
    BuildContext context, {
    Color color = AppColors.pureWhite,
  }) => TextStyle(
    fontSize: sp(context, 15),
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0.1,
    color: color,
  );

  static TextStyle labelLarge(
    BuildContext context, {
    Color color = AppColors.textPrimary,
  }) => TextStyle(
    fontSize: sp(context, 13.5),
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: color,
  );

  static TextStyle labelMedium(
    BuildContext context, {
    Color color = AppColors.textSecondary,
  }) => TextStyle(
    fontSize: sp(context, 12),
    fontWeight: FontWeight.w600,
    height: 1.25,
    color: color,
  );

  static TextStyle labelSmall(
    BuildContext context, {
    Color color = AppColors.textSecondary,
  }) => TextStyle(
    fontSize: sp(context, 11),
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.2,
    color: color,
  );

  static TextStyle badge(
    BuildContext context, {
    Color color = AppColors.richMahogany,
  }) => TextStyle(
    fontSize: sp(context, 10.5),
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: 0.4,
    color: color,
  );

  static TextStyle price(
    BuildContext context, {
    Color color = AppColors.richMahogany,
    double baseSize = 14.5,
  }) => TextStyle(
    fontSize: sp(context, baseSize),
    fontWeight: FontWeight.w800,
    height: 1.2,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: color,
  );

  /// Base Material 3 [TextTheme] used in [AppTheme].
  static TextTheme get baseTextTheme => const TextTheme(
    displayLarge: TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
      color: AppColors.textPrimary,
    ),
    headlineLarge: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.35,
      color: AppColors.textPrimary,
    ),
    headlineMedium: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.25,
      color: AppColors.textPrimary,
    ),
    headlineSmall: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    titleLarge: TextStyle(
      fontSize: 16.5,
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      height: 1.5,
      color: AppColors.textPrimary,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.48,
      color: AppColors.textSecondary,
    ),
    bodySmall: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      height: 1.42,
      color: AppColors.textSecondary,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    ),
  );
}

/// Convenient shorthand extensions on [BuildContext] for responsive typography.
extension ResponsiveTextContext on BuildContext {
  double sp(double baseSize) => AppTextStyles.sp(this, baseSize);
  double get textWidthScale => AppTextStyles.widthScale(this);
}
