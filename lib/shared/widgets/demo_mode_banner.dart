import 'package:flutter/material.dart';

import '../../core/network/api_config.dart';
import '../../core/theme/app_theme.dart';

/// Non-intrusive preview banner shown across preview screens while [ApiConfig.kUseMockData] is active.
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
    if (!ApiConfig.kUseMockData && !isConfirmation) {
      return const SizedBox.shrink();
    }

    final Color bg = isConfirmation
        ? const Color(0xFFE7F4E4)
        : const Color(0xFFEDF4FC);
    final Color border = isConfirmation
        ? DynovasColors.brandGreen.withValues(alpha: 0.45)
        : DynovasColors.skyCyan.withValues(alpha: 0.40);
    final Color iconColor = isConfirmation
        ? DynovasColors.brandGreen
        : DynovasColors.royalBlue;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isConfirmation
                ? Icons.check_circle_rounded
                : Icons.info_outline_rounded,
            color: iconColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: iconColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: DynovasColors.charcoal,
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
