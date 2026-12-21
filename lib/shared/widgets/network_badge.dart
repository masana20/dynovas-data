import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_spacing.dart';

/// Circular 360° telecom network logo avatar (MTN, Airtel, Glo, 9mobile).
class NetworkCircleAvatar extends StatelessWidget {
  const NetworkCircleAvatar({
    super.key,
    required this.network,
    this.size = 44,
    this.showBorder = false,
  });

  final TelecomNetwork network;
  final double size;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: showBorder ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(color: AppColors.richMahogany, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: network.accentColor.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          network.assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Interactive 4-network selector featuring circular 360° telecom badges.
class NetworkSelectorRow extends StatelessWidget {
  const NetworkSelectorRow({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final TelecomNetwork selected;
  final ValueChanged<TelecomNetwork> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: TelecomNetwork.values.map((network) {
        final isSelected = network == selected;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: network == TelecomNetwork.values.last ? 0 : context.rs(8),
            ),
            child: InkWell(
              onTap: () => onSelected(network),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(
                  vertical: context.rs(12),
                  horizontal: context.rs(6),
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.warmContainer.withValues(alpha: 0.72)
                      : AppColors.pureWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.richMahogany
                        : AppColors.warmBorder,
                    width: isSelected ? 1.8 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        NetworkCircleAvatar(
                          network: network,
                          size: context.rs(46),
                        ),
                        if (isSelected)
                          Positioned(
                            right: -3,
                            top: -3,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: AppColors.richMahogany,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.6,
                                ),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: context.rs(7)),
                    Text(
                      network.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          AppTextStyles.labelMedium(
                            context,
                            color: isSelected
                                ? AppColors.richMahogany
                                : AppColors.textPrimary,
                          ).copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
