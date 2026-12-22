import 'package:flutter/material.dart';

import '../../core/network/api_config.dart';
import '../../core/theme/app_theme.dart';

/// Non-intrusive banner shown across screens:
/// - In live API mode (`ApiConfig.kUseMockData == false`), info banners are hidden
///   so the app stays clean and production-grade, while confirmation banners
///   (`isConfirmation: true`) remain visible after transactions succeed.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({
    super.key,
    this.title = 'Preview Mode',
    this.message = ApiConfig.demoBannerMessage,
    this.isConfirmation = false,
  });

  final String title;
  final String message;
  final bool isConfirmation;

  @override
  Widget build(BuildContext context) {
    if (!isConfirmation && !ApiConfig.kUseMockData) {
      return const SizedBox.shrink();
    }

    final bgColor = isConfirmation ? AppColors.successBg : AppColors.warmCream;
    final borderColor = isConfirmation
        ? AppColors.success.withValues(alpha: 0.32)
        : AppColors.warmBorder;
    final iconColor = isConfirmation
        ? AppColors.success
        : AppColors.richMahogany;
    final icon = isConfirmation
        ? Icons.check_circle_rounded
        : Icons.info_outline_rounded;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.titleSmall(
                    context,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: AppTextStyles.bodySmall(
                    context,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
