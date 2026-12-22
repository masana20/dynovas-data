import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/demo_wallet_provider.dart';
import '../../onboarding/providers/onboarding_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _initialsFor(String? fullName) {
    final cleaned = (fullName ?? '').trim();
    if (cleaned.isEmpty) return 'DD';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(demoWalletProvider);
    final auth = ref.watch(authProvider);
    final activeUser = auth.user;
    final biometric = auth.biometricAvailability;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(14),
            context.rs(16),
            context.rs(28),
          ),
          children: [
            Text('Settings', style: AppTextStyles.headlineMedium(context)),
            SizedBox(height: context.rs(16)),

            // Clean Profile Summary Row
            Container(
              padding: EdgeInsets.all(context.rs(14)),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.hairlineBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: context.rs(48),
                    height: context.rs(48),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.pureWhite,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.warmCaramel,
                        width: 1.8,
                      ),
                    ),
                    child: Text(
                      _initialsFor(activeUser?.fullName),
                      style: AppTextStyles.titleMedium(context),
                    ),
                  ),
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeUser?.fullName ?? 'Dynovas Account',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleMedium(context),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          activeUser != null
                              ? '${activeUser.email}${activeUser.phone.isNotEmpty ? ' • ${activeUser.phone}' : ''}'
                              : ApiConfig.companyName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Balance', style: AppTextStyles.labelSmall(context)),
                      Text(
                        DynovasFormatters.ngn(wallet.balanceNgn),
                        style: AppTextStyles.price(
                          context,
                          baseSize: 13.5,
                          color: AppColors.ctaCopper,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: context.rs(22)),
            Text(
              'Security & Sign-In',
              style: AppTextStyles.titleLarge(context),
            ),
            SizedBox(height: context.rs(8)),

            SwitchListTile(
              key: const Key('profile_biometric_switch'),
              contentPadding: EdgeInsets.zero,
              secondary: _SettingIconCircle(icon: biometric.icon),
              title: Text(
                '${biometric.primaryLabel} Login',
                style: AppTextStyles.titleSmall(context),
              ),
              subtitle: Text(
                auth.biometricEnabled
                    ? 'Active for quick login & purchase authorization'
                    : 'Use fingerprint, Touch ID, or Face ID',
                style: AppTextStyles.bodySmall(context),
              ),
              activeThumbColor: AppColors.pureWhite,
              activeTrackColor: AppColors.ctaCopper,
              value: auth.biometricEnabled,
              onChanged: (value) async {
                final result = await ref
                    .read(authProvider.notifier)
                    .setBiometricEnabled(value);
                if (!context.mounted) return;
                if (result.message != null) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(result.message!)));
                }
              },
            ),
            const Divider(color: AppColors.hairlineBorder),
            ListTile(
              key: const Key('profile_tx_pin_tile'),
              contentPadding: EdgeInsets.zero,
              leading: const _SettingIconCircle(icon: Icons.pin_outlined),
              title: Text(
                auth.hasCustomPin
                    ? 'Change Transaction PIN'
                    : 'Set 4-Digit Transaction PIN',
                style: AppTextStyles.titleSmall(context),
              ),
              subtitle: Text(
                auth.hasCustomPin
                    ? 'Custom 4-digit purchase PIN is active'
                    : 'Default preview PIN (1234) — tap to personalize',
                style: AppTextStyles.bodySmall(context),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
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
            const Divider(color: AppColors.hairlineBorder),
            ListTile(
              key: const Key('profile_auth_action_tile'),
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.errorBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.error,
                  size: 19,
                ),
              ),
              title: Text(
                'Sign Out',
                style: AppTextStyles.titleSmall(
                  context,
                  color: AppColors.error,
                ),
              ),
              subtitle: Text(
                'Lock session and return to login screen',
                style: AppTextStyles.bodySmall(context),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
              onTap: () async {
                await ref.read(authProvider.notifier).signOut();
                if (!context.mounted) return;
                context.go('/login');
              },
            ),

            SizedBox(height: context.rs(22)),
            Text(
              'Support & Preferences',
              style: AppTextStyles.titleLarge(context),
            ),
            SizedBox(height: context.rs(8)),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingIconCircle(
                icon: Icons.support_agent_outlined,
              ),
              title: Text(
                'Help & Customer Support',
                style: AppTextStyles.titleSmall(context),
              ),
              subtitle: Text(
                ApiConfig.supportEmail,
                style: AppTextStyles.bodySmall(context),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
              onTap: () => context.push('/support'),
            ),
            const Divider(color: AppColors.hairlineBorder),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingIconCircle(icon: Icons.slideshow_outlined),
              title: Text(
                'Replay Onboarding',
                style: AppTextStyles.titleSmall(context),
              ),
              subtitle: Text(
                'View the 3-slide welcome screens again',
                style: AppTextStyles.bodySmall(context),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
              onTap: () async {
                await ref.read(onboardingRepositoryProvider).reset();
                if (!context.mounted) return;
                context.go('/onboarding');
              },
            ),
            const Divider(color: AppColors.hairlineBorder),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingIconCircle(icon: Icons.refresh_rounded),
              title: Text(
                'Reset Demo Wallet & History',
                style: AppTextStyles.titleSmall(context),
              ),
              subtitle: Text(
                'Restore initial preview balance and sample records',
                style: AppTextStyles.bodySmall(context),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
              onTap: () {
                ref.read(demoWalletProvider.notifier).resetDemoData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Demo balance and history restored.'),
                  ),
                );
              },
            ),
            const Divider(color: AppColors.hairlineBorder),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingIconCircle(icon: Icons.verified_outlined),
              title: Text(
                'App Version',
                style: AppTextStyles.titleSmall(context),
              ),
              trailing: Text(
                '1.0.0 (${ApiConfig.kUseMockData ? 'Preview' : 'Live'})',
                style: AppTextStyles.labelSmall(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingIconCircle extends StatelessWidget {
  const _SettingIconCircle({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AppColors.softCopperTint,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: const Color(0xFF374151), size: 19),
    );
  }
}
