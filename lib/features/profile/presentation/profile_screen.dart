import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/demo_wallet_provider.dart';
import '../../onboarding/providers/onboarding_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(demoWalletProvider);
    final auth = ref.watch(authProvider);
    final activeUser = auth.user;
    final biometric = auth.biometricAvailability;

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
                          activeUser?.fullName ?? 'Dynovas Preview Account',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleLarge(
                            context,
                            color: AppColors.pureWhite,
                          ),
                        ),
                        SizedBox(height: context.rs(3)),
                        Text(
                          activeUser != null
                              ? '${activeUser.email}${activeUser.phone.isNotEmpty ? ' • ${activeUser.phone}' : ''}'
                              : ApiConfig.companyName,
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
              title: 'Account & Biometric Security',
              message:
                  'Sign in with Password, Fingerprint, Touch ID, or Face ID. Live cloud sync activates once our production domain is connected.',
            ),

            SizedBox(height: context.rs(20)),
            Text(
              'Security & Sign-In',
              style: AppTextStyles.titleMedium(context),
            ),
            SizedBox(height: context.rs(10)),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    key: const Key('profile_biometric_switch'),
                    secondary: Icon(
                      biometric.icon,
                      color: AppColors.richMahogany,
                    ),
                    title: Text(
                      '${biometric.primaryLabel} Login',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      auth.biometricEnabled
                          ? 'Quick biometric sign-in is active on this device'
                          : 'Use fingerprint, Touch ID, or Face ID to sign in',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    activeThumbColor: AppColors.pureWhite,
                    activeTrackColor: AppColors.richMahogany,
                    value: auth.biometricEnabled,
                    onChanged: (value) async {
                      final result = await ref
                          .read(authProvider.notifier)
                          .setBiometricEnabled(value);
                      if (!context.mounted) return;
                      if (result.message != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(result.message!)),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ListTile(
                    key: const Key('profile_tx_pin_tile'),
                    leading: const Icon(
                      Icons.pin_rounded,
                      color: AppColors.richMahogany,
                    ),
                    title: Text(
                      auth.hasCustomPin
                          ? 'Change Transaction PIN'
                          : 'Set 4-Digit Transaction PIN',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    subtitle: Text(
                      auth.hasCustomPin
                          ? 'Custom 4-digit purchase PIN is active'
                          : 'Using default preview PIN (1234) — tap to personalize',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final updated = await showSetTransactionPinSheet(
                        context: context,
                      );
                      if (updated && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('4-digit Transaction PIN updated.'),
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  ListTile(
                    key: const Key('profile_auth_action_tile'),
                    leading: const Icon(
                      Icons.logout_rounded,
                      color: AppColors.error,
                    ),
                    title: Text(
                      'Sign Out',
                      style: AppTextStyles.titleSmall(
                        context,
                        color: AppColors.error,
                      ),
                    ),
                    subtitle: Text(
                      'Lock session and return to biometric / password login',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await ref.read(authProvider.notifier).signOut();
                      if (!context.mounted) return;
                      context.go('/login');
                    },
                  ),
                ],
              ),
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
