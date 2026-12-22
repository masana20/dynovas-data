import 'package:flutter/material.dart';

/// Responsive spacing, padding, and border-radius tokens scaled cleanly
/// across compact (320px), standard (375–390px), and large (430px+) screens.
class AppSpacing {
  AppSpacing._();

  static const double _baseWidth = 375.0;

  static double scale(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 0) return 1.0;
    return (width / _baseWidth).clamp(0.88, 1.12);
  }

  static double s(BuildContext context, double value) => value * scale(context);

  // Spacing scale
  static double xs(BuildContext context) => s(context, 4);
  static double sm(BuildContext context) => s(context, 8);
  static double md(BuildContext context) => s(context, 12);
  static double lg(BuildContext context) => s(context, 16);
  static double xl(BuildContext context) => s(context, 20);
  static double xxl(BuildContext context) => s(context, 24);

  // Page padding
  static EdgeInsets pageHorizontal(BuildContext context) =>
      EdgeInsets.symmetric(horizontal: s(context, 16));

  static EdgeInsets pageAll(BuildContext context) => EdgeInsets.fromLTRB(
    s(context, 16),
    s(context, 10),
    s(context, 16),
    s(context, 24),
  );

  // Refined Corner Radii
  static const double radiusSm = 8;
  static const double radiusMd = 10;
  static const double radiusLg = 12;
  static const double radiusXl = 16;
  static const double radiusPill = 999;

  // Responsive Grid Helpers
  static bool isCompactPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 360;
}

extension ResponsiveSpacingContext on BuildContext {
  double rs(double value) => AppSpacing.s(this, value);
  EdgeInsets get pagePadding => AppSpacing.pageAll(this);
}
