import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/demo_wallet_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _showLogoutConfirmation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Account Logout',
                  style: AppTextStyles.headlineSmall(context),
                ),
                const SizedBox(height: 8),
                Text(
                  'You are about to logout of your account. Are you sure you want to logout?',
                  style: AppTextStyles.bodySmall(
                    context,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      key: const Key('logout_cancel_btn'),
                      onPressed: () => Navigator.of(sheetCtx).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(96, 44),
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: Color(0xFFD1D5DB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      key: const Key('logout_confirm_btn'),
                      onPressed: () => Navigator.of(sheetCtx).pop(true),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(96, 44),
                        backgroundColor: AppColors.ctaCopper,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Logout'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).signOut();
      if (!context.mounted) return;
      context.go('/login');
    }
  }

  Future<void> _showDeleteAccountConfirmation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final isLiveApi = !ref.read(apiClientProvider).useMockMode;
    final passwordCtrl = TextEditingController();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Delete Account',
                    style: AppTextStyles.headlineSmall(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You just selected to delete your Dynovas Data account. To ensure this was not a mistake, do you want to proceed?',
                    style: AppTextStyles.bodySmall(
                      context,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (isLiveApi) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: passwordCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirm Account Password',
                        prefixIcon: Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        key: const Key('delete_account_cancel_btn'),
                        onPressed: () => Navigator.of(sheetCtx).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(96, 44),
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: Color(0xFFD1D5DB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        key: const Key('delete_account_confirm_btn'),
                        onPressed: () => Navigator.of(sheetCtx).pop(true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(96, 44),
                          backgroundColor: AppColors.error,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    final password = passwordCtrl.text;
    passwordCtrl.dispose();

    if (confirmed == true) {
      try {
        await ref
            .read(authProvider.notifier)
            .deleteAccount(currentPassword: isLiveApi ? password : null);
        ref.read(demoWalletProvider.notifier).resetDemoData();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your Dynovas Data account has been deleted.'),
          ),
        );
        context.go('/login');
      } on ApiException catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            SizedBox(height: context.rs(14)),

            _SettingsMenuRow(
              key: const Key('settings_user_profile_row'),
              icon: Icons.person_outline_rounded,
              label: 'User Profile',
              onTap: () => context.push('/settings/profile'),
            ),
            _SettingsMenuRow(
              key: const Key('settings_security_row'),
              icon: Icons.lock_outline_rounded,
              label: 'Security',
              onTap: () => context.push('/settings/security'),
            ),
            _SettingsMenuRow(
              key: const Key('settings_statement_row'),
              icon: Icons.calendar_month_outlined,
              label: 'Statement of Account',
              onTap: () => context.push('/settings/statement'),
            ),
            _SettingsMenuRow(
              key: const Key('settings_support_row'),
              icon: Icons.support_agent_outlined,
              label: 'Customer Support',
              onTap: () => context.push('/support'),
            ),
            _SettingsMenuRow(
              key: const Key('settings_bank_row'),
              icon: Icons.account_balance_outlined,
              label: 'Bank Settings',
              onTap: () => context.push('/settings/bank'),
            ),
            _SettingsMenuRow(
              key: const Key('settings_referral_row'),
              icon: Icons.share_outlined,
              label: 'Referral',
              onTap: () => context.push('/settings/referral'),
            ),
            _SettingsMenuRow(
              key: const Key('profile_auth_action_tile'),
              icon: Icons.logout_rounded,
              label: 'Log out',
              onTap: () => _showLogoutConfirmation(context, ref),
            ),
            _SettingsMenuRow(
              key: const Key('settings_delete_account_row'),
              icon: Icons.delete_outline_rounded,
              label: 'Delete Account',
              onTap: () => _showDeleteAccountConfirmation(context, ref),
            ),
            SizedBox(height: context.rs(24)),
            Center(
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  const targetUrl =
                      'https://masanatel.com/?utm_source=dynovas_app&utm_medium=settings&utm_campaign=developed_by&ref=dynovasdata';
                  final uri = Uri.parse(targetUrl);
                  var opened = false;
                  try {
                    opened = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                  } catch (_) {
                    opened = false;
                  }
                  if (!opened && context.mounted) {
                    await Clipboard.setData(
                      const ClipboardData(text: targetUrl),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not open browser. Copied masanatel.com link.',
                        ),
                      ),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Developed by MASANATEL Technologies',
                        style: AppTextStyles.labelMedium(
                          context,
                          color: AppColors.richMahogany,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'masanatel.com',
                        style: AppTextStyles.labelSmall(
                          context,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsMenuRow extends StatelessWidget {
  const _SettingsMenuRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: context.rs(13)),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.warmBorder)),
        ),
        child: Row(
          children: [
            Container(
              width: context.rs(40),
              height: context.rs(40),
              decoration: BoxDecoration(
                color: AppColors.ctaCopper,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: AppColors.pureWhite, size: 20),
            ),
            SizedBox(width: context.rs(14)),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyLarge(context),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.ctaCopper,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
