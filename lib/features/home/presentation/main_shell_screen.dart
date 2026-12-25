import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: navigationShell,
      floatingActionButton: FloatingActionButton(
        key: const Key('direct_support_fab'),
        tooltip: 'Customer Support',
        onPressed: () => context.push('/support'),
        backgroundColor: AppColors.ctaCopper,
        foregroundColor: AppColors.pureWhite,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.support_agent_rounded, size: 26),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.pureWhite,
          border: Border(
            top: BorderSide(color: AppColors.hairlineBorder, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                _NavTabItem(
                  label: 'Home',
                  icon: Icons.grid_view_outlined,
                  activeIcon: Icons.grid_view_rounded,
                  selected: currentIndex == 0,
                  onTap: () => _onDestinationSelected(0),
                ),
                _NavTabItem(
                  label: 'Services',
                  icon: Icons.bolt_outlined,
                  activeIcon: Icons.bolt_rounded,
                  selected: currentIndex == 1,
                  onTap: () => _onDestinationSelected(1),
                ),
                _NavTabItem(
                  label: 'Transactions',
                  icon: Icons.donut_large_outlined,
                  activeIcon: Icons.donut_large_rounded,
                  selected: currentIndex == 2,
                  onTap: () => _onDestinationSelected(2),
                ),
                _NavTabItem(
                  label: 'Settings',
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings_rounded,
                  selected: currentIndex == 3,
                  onTap: () => _onDestinationSelected(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.ctaCopper : AppColors.textMuted;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.softCopperTint.withValues(alpha: 0.4),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, size: 23, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall(context, color: color).copyWith(
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
