import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../home/providers/demo_wallet_provider.dart';
import '../../onboarding/providers/onboarding_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(demoWalletProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ListView(
          padding: context.pagePadding,
          children: [
            // Branded Profile Header Card
            Container(
              padding: EdgeInsets.all(context.rs(18)),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.darkChocolate.withValues(alpha: 0.22),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: context.rs(58),
                    height: context.rs(58),
                    decoration: BoxDecoration(
                      color: AppColors.warmCaramel.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.warmCaramel.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.pureWhite,
                      size: 30,
                    ),
                  ),
                  SizedBox(width: context.rs(14)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dynovas Preview Account',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleLarge(
                            context,
                            color: AppColors.pureWhite,
                          ),
                        ),
                        SizedBox(height: context.rs(3)),
                        Text(
                          'Closed Testing • ${ApiConfig.companyName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall(
                            context,
                            color: Colors.white70,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                          ),
                          child: Text(
                            'Demo Balance: ${DynovasFormatters.ngn(wallet.balanceNgn)}',
                            style: AppTextStyles.labelSmall(
                              context,
                              color: AppColors.warmCaramel,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: context.rs(16)),
            const DemoModeBanner(
              title: 'Account Sign-In Preview',
              message:
                  'Live user registration and login activate automatically once the production domain is connected.',
            ),

            SizedBox(height: context.rs(20)),
            Text(
              'App & Tester Controls',
              style: AppTextStyles.titleMedium(context),
            ),
            SizedBox(height: context.rs(10)),

            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.slideshow_rounded,
                      color: AppColors.richMahogany,
                    ),
                    title: Text(
                      'Replay Onboarding',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      'View the 3-slide welcome screens again',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await ref.read(onboardingRepositoryProvider).reset();
                      if (!context.mounted) return;
                      context.go('/onboarding');
                    },
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ListTile(
                    leading: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.ctaCopper,
                    ),
                    title: Text(
                      'Reset Demo Wallet & History',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      'Restore initial preview balance and sample records',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      ref.read(demoWalletProvider.notifier).resetDemoData();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Demo balance and history restored.'),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ListTile(
                    leading: const Icon(
                      Icons.support_agent_rounded,
                      color: AppColors.burntCopper,
                    ),
                    title: Text(
                      'Help & Customer Support',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      ApiConfig.supportEmail,
                      style: AppTextStyles.bodySmall(context),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.go('/support'),
                  ),
                ],
              ),
            ),

            SizedBox(height: context.rs(20)),
            Text('App Information', style: AppTextStyles.titleMedium(context)),
            SizedBox(height: context.rs(10)),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.verified_outlined,
                      color: AppColors.richMahogany,
                    ),
                    title: Text(
                      'Version',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    trailing: Text(
                      '1.0.0',
                      style: AppTextStyles.labelLarge(
                        context,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ListTile(
                    leading: const Icon(
                      Icons.shield_outlined,
                      color: AppColors.richMahogany,
                    ),
                    title: Text(
                      'Mode',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    trailing: Text(
                      ApiConfig.kUseMockData ? 'Offline Preview' : 'Live',
                      style: AppTextStyles.labelLarge(
                        context,
                        color: AppColors.ctaCopper,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
