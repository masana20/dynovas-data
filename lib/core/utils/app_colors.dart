import 'package:flutter/material.dart';

/// Official Dynovas Data color palette sampled directly from the
/// Dynovas Data brand sheet and logo assets.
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

  // Light Surfaces & Neutrals
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color warmCream = Color(0xFFF7F2F1);
  static const Color warmSurfaceTint = Color(0xFFFDF8F5);
  static const Color warmContainer = Color(0xFFF3E4DB);
  static const Color warmBorder = Color(0xFFE9DBD4);

  // Text Colors
  static const Color textPrimary = Color(0xFF1A110C);
  static const Color textSecondary = Color(0xFF66534A);

  // Semantic Status Colors
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFD9822B);
  static const Color error = Color(0xFFC62828);

  // Brand Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deepEspresso, darkChocolate, burntCopper],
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
