import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_theme.dart';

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
              right: network == TelecomNetwork.values.last ? 0 : 8,
            ),
            child: InkWell(
              onTap: () => onSelected(network),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? DynovasColors.royalBlue.withValues(alpha: 0.08)
                      : DynovasColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? DynovasColors.royalBlue
                        : DynovasColors.borderSubtle,
                    width: isSelected ? 1.8 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: network.accentColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: network.accentColor.withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        network == TelecomNetwork.nineMobile
                            ? '9M'
                            : network.code.substring(
                                0,
                                network.code.length >= 3
                                    ? 3
                                    : network.code.length,
                              ),
                        style: TextStyle(
                          color: network.foregroundColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      network.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: isSelected
                            ? DynovasColors.royalBlue
                            : DynovasColors.charcoal,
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
