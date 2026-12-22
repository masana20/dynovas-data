import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../auth/providers/auth_provider.dart';

class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key});

  Future<String?> _promptStepUpPassword(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final password = await showModalBottomSheet<String>(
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
                    Text(title, style: AppTextStyles.headlineSmall(context)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: AppTextStyles.bodySmall(context)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: ctrl,
                      obscureText: true,
                      autofocus: true,
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Enter your account password'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Account Password',
                        prefixIcon: Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.richMahogany,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        Navigator.of(sheetCtx).pop(ctrl.text);
                      },
                      child: const Text('Confirm'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    ctrl.dispose();
    return password;
  }

  void _showResetPasswordSheet(BuildContext context, WidgetRef ref) {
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
        var saving = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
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
                          'Update your account password securely. Prior sessions will be revoked.',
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
                          validator: (v) => (v == null || v.length < 8)
                              ? 'New password must be at least 8 characters'
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'New Password',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: confirmCtrl,
                          obscureText: true,
                          validator: (v) => v != newCtrl.text
                              ? 'Passwords do not match'
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'Confirm New Password',
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => saving = true);
                                  try {
                                    await ref
                                        .read(authProvider.notifier)
                                        .updatePassword(
                                          currentPassword: currentCtrl.text,
                                          newPassword: newCtrl.text,
                                        );
                                    if (!sheetCtx.mounted) return;
                                    Navigator.of(sheetCtx).pop();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Password updated successfully.',
                                        ),
                                      ),
                                    );
                                  } on ApiException catch (e) {
                                    setModalState(() => saving = false);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.message)),
                                    );
                                  }
                                },
                          child: Text(
                            saving ? 'Updating...' : 'Update Password',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      currentCtrl.dispose();
      newCtrl.dispose();
      confirmCtrl.dispose();
    });
  }

  void _showTwoFactorSheet(BuildContext context, WidgetRef ref) {
    final isLiveApi = !ref.read(apiClientProvider).useMockMode;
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
                            ? 'Active on your account'
                            : 'Currently turned off',
                        style: AppTextStyles.bodySmall(context),
                      ),
                      activeThumbColor: AppColors.pureWhite,
                      activeTrackColor: AppColors.ctaCopper,
                      value: enabled,
                      onChanged: (v) async {
                        String? password;
                        if (isLiveApi) {
                          password = await _promptStepUpPassword(
                            ctx,
                            title: 'Verify Password',
                            subtitle:
                                'Enter your password to update 2-Factor Authentication.',
                          );
                          if (password == null) return;
                        }
                        try {
                          await modalRef
                              .read(authProvider.notifier)
                              .setTwoFactorEnabled(
                                v,
                                currentPassword: password,
                              );
                        } on ApiException catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(e.message)));
                        }
                      },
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
    final isLiveApi = !ref.read(apiClientProvider).useMockMode;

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
              trailingText: auth.hasCustomPin ? 'Custom' : 'Not Set',
              onTap: () async {
                String? password;
                if (isLiveApi) {
                  password = await _promptStepUpPassword(
                    context,
                    title: 'Verify Account Password',
                    subtitle:
                        'Confirm your password to set or change your 4-digit Transaction PIN.',
                  );
                  if (password == null || !context.mounted) return;
                }
                final updated = await showSetTransactionPinSheet(
                  context: context,
                  currentPassword: password,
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
              onTap: () => _showResetPasswordSheet(context, ref),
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
                  String? password;
                  if (isLiveApi) {
                    password = await _promptStepUpPassword(
                      context,
                      title: 'Authorize Security Change',
                      subtitle:
                          'Enter your account password to ${value ? 'enable' : 'disable'} biometric transaction approval.',
                    );
                    if (password == null || !context.mounted) return;
                  }
                  final result = await ref
                      .read(authProvider.notifier)
                      .setBiometricForTransactions(
                        value,
                        currentPassword: password,
                      );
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
                  String? password;
                  if (isLiveApi) {
                    password = await _promptStepUpPassword(
                      context,
                      title: 'Authorize Security Change',
                      subtitle:
                          'Enter your account password to ${value ? 'enable' : 'disable'} biometric sign-in.',
                    );
                    if (password == null || !context.mounted) return;
                  }
                  final result = await ref
                      .read(authProvider.notifier)
                      .setBiometricEnabled(value, currentPassword: password);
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
