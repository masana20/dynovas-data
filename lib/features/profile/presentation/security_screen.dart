import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../auth/providers/auth_provider.dart';

class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key});

  void _showResetPasswordSheet(BuildContext context) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Reset Password',
                      style: AppTextStyles.headlineSmall(context),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Update your account password securely.',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: currentCtrl,
                      obscureText: true,
                      validator: (v) => (v == null || v.length < 6)
                          ? 'Enter your current password'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Current Password',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: newCtrl,
                      obscureText: true,
                      validator: (v) => (v == null || v.length < 6)
                          ? 'New password must be at least 6 characters'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'New Password',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: confirmCtrl,
                      obscureText: true,
                      validator: (v) =>
                          v != newCtrl.text ? 'Passwords do not match' : null,
                      decoration: const InputDecoration(
                        labelText: 'Confirm New Password',
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        Navigator.of(sheetCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Password updated (Preview).'),
                          ),
                        );
                      },
                      child: const Text('Update Password'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ).whenComplete(() {
      currentCtrl.dispose();
      newCtrl.dispose();
      confirmCtrl.dispose();
    });
  }

  void _showTwoFactorSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return Consumer(
          builder: (ctx, modalRef, _) {
            final enabled = modalRef.watch(authProvider).twoFactorEnabled;
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '2-Factor Authentication',
                      style: AppTextStyles.headlineSmall(context),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add an extra verification step when signing in on a new device.',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    const SizedBox(height: 14),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Enable 2FA Protection',
                        style: AppTextStyles.titleSmall(context),
                      ),
                      subtitle: Text(
                        enabled
                            ? 'Active via Email / SMS OTP when live backend connects'
                            : 'Currently turned off',
                        style: AppTextStyles.bodySmall(context),
                      ),
                      activeThumbColor: AppColors.pureWhite,
                      activeTrackColor: AppColors.ctaCopper,
                      value: enabled,
                      onChanged: (v) => modalRef
                          .read(authProvider.notifier)
                          .setTwoFactorEnabled(v),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final biometric = auth.biometricAvailability;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('Security')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(16),
            vertical: context.rs(8),
          ),
          children: [
            _SecurityRow(
              key: const Key('security_reset_pin_row'),
              label: 'Reset Pin',
              trailingText: auth.hasCustomPin ? 'Custom' : 'Default',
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
            _SecurityRow(
              key: const Key('security_reset_password_row'),
              label: 'Reset Password',
              onTap: () => _showResetPasswordSheet(context),
            ),
            _SecurityRow(
              key: const Key('security_2fa_row'),
              label: '2-Factor authentication',
              trailingText: auth.twoFactorEnabled ? 'On' : 'Off',
              onTap: () => _showTwoFactorSheet(context, ref),
            ),
            Container(
              padding: EdgeInsets.symmetric(vertical: context.rs(6)),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.warmBorder)),
              ),
              child: SwitchListTile(
                key: const Key('security_biometric_tx_switch'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${biometric.primaryLabel} for Transactions',
                  style: AppTextStyles.bodyLarge(context),
                ),
                subtitle: Text(
                  auth.biometricForTransactions
                      ? 'Active — purchases authorize with biometrics instead of PIN'
                      : 'Enable to use fingerprint / Face ID instead of Transaction PIN',
                  style: AppTextStyles.labelSmall(context),
                ),
                activeThumbColor: AppColors.pureWhite,
                activeTrackColor: AppColors.ctaCopper,
                value: auth.biometricForTransactions,
                onChanged: (value) async {
                  final result = await ref
                      .read(authProvider.notifier)
                      .setBiometricForTransactions(value);
                  if (!context.mounted) return;
                  if (result.message != null) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(result.message!)));
                  }
                },
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(vertical: context.rs(6)),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.warmBorder)),
              ),
              child: SwitchListTile(
                key: const Key('security_biometric_switch'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${biometric.primaryLabel} Login',
                  style: AppTextStyles.bodyLarge(context),
                ),
                subtitle: Text(
                  auth.biometricEnabled
                      ? 'Enabled for quick app sign-in'
                      : 'Sign in faster with biometrics',
                  style: AppTextStyles.labelSmall(context),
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
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityRow extends StatelessWidget {
  const _SecurityRow({
    super.key,
    required this.label,
    required this.onTap,
    this.trailingText,
  });

  final String label;
  final VoidCallback onTap;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: context.rs(18)),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.warmBorder)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: AppTextStyles.bodyLarge(context)),
            ),
            if (trailingText != null) ...[
              Text(trailingText!, style: AppTextStyles.labelSmall(context)),
              const SizedBox(width: 6),
            ],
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
