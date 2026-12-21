import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_spacing.dart';

/// Circular 360° cable provider logo avatar (DStv, GOtv, StarTimes).
class CableCircleAvatar extends StatelessWidget {
  const CableCircleAvatar({super.key, required this.provider, this.size = 46});

  final CableProvider provider;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: provider.accentColor.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          provider.assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Interactive 3-provider Cable TV selector matching [NetworkSelectorRow].
class CableSelectorRow extends StatelessWidget {
  const CableSelectorRow({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final CableProvider selected;
  final ValueChanged<CableProvider> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: CableProvider.values.map((provider) {
        final isSelected = provider == selected;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: provider == CableProvider.values.last ? 0 : context.rs(10),
            ),
            child: InkWell(
              onTap: () => onSelected(provider),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(
                  vertical: context.rs(12),
                  horizontal: context.rs(8),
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
                        CableCircleAvatar(
                          provider: provider,
                          size: context.rs(48),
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
                      provider.label,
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
