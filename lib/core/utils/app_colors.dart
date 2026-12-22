import 'package:flutter/material.dart';

/// Official Dynovas Data color palette — burnt copper & warm caramel brand
/// accents paired with crisp pure-white fintech surfaces and neutral typography.
class AppColors {
  AppColors._();

  // Core Brand Colors
  static const Color burntCopper = Color(0xFF762B01);
  static const Color logoCopper = Color(0xFF753108);
  static const Color jetBlack = Color(0xFF010101);
  static const Color richMahogany = Color(0xFF642503);
  static const Color ctaCopper = Color(0xFF913D05);
  static const Color warmCaramel = Color(0xFFDD874D);

  // Dark Hero & Banner Surfaces
  static const Color deepEspresso = Color(0xFF250D01);
  static const Color darkChocolate = Color(0xFF491903);

  // Crisp Light Surfaces & Neutrals
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color warmCream = Color(0xFFFAF6F3);
  static const Color warmSurfaceTint = Color(0xFFFFFFFF);
  static const Color warmContainer = Color(0xFFFBECE0);
  static const Color softCopperTint = Color(0xFFFCE9DA);
  static const Color warmBorder = Color(0xFFEDE6E1);
  static const Color hairlineBorder = Color(0xFFEBECEF);

  // Text Colors (Clean Neutral Contrast)
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  // Semantic Status Colors
  static const Color success = Color(0xFF16A34A);
  static const Color successBg = Color(0xFFF0FDF4);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFDC2626);
  static const Color errorBg = Color(0xFFFEF2F2);

  // Brand Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deepEspresso, darkChocolate, burntCopper],
  );

  /// Warm copper wallet card gradient matching clean fintech card hierarchy.
  static const LinearGradient walletGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8C3B08), Color(0xFFB85B1E), Color(0xFFD97B3A)],
  );

  /// Soft warm caramel tint gradient for full-width Services directory cards.
  static const LinearGradient serviceCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF7E2D0), Color(0xFFF1CEA9)],
  );

  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [richMahogany, ctaCopper],
  );

  static const LinearGradient accentBarGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [darkChocolate, burntCopper, ctaCopper, warmCaramel],
  );
}
