import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../providers/auth_provider.dart';

const _weakPins = {'0000', '1111', '1234', '2222', '4321'};

/// Shows the first-login security popup dialog prompting the user to
/// set/confirm their 4-digit Transaction PIN and enable Fingerprint / Face ID
/// for both sign-in and transaction approval.
Future<bool> showFirstLoginSecurityDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _FirstLoginSecurityDialog(),
  );
  return result == true;
}

class _FirstLoginSecurityDialog extends ConsumerStatefulWidget {
  const _FirstLoginSecurityDialog();

  @override
  ConsumerState<_FirstLoginSecurityDialog> createState() =>
      _FirstLoginSecurityDialogState();
}

class _FirstLoginSecurityDialogState
    extends ConsumerState<_FirstLoginSecurityDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  bool _enableBiometrics = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(authProvider.notifier)
          .completeFirstLoginSecuritySetup(
            pin: _pinController.text.trim(),
            enableBiometrics: _enableBiometrics,
          );
      if (!mounted) return;
      if (result.success) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.message ?? 'Security settings saved successfully.',
            ),
          ),
        );
      } else {
        setState(() {
          _submitting = false;
          _error = result.message ?? 'Could not complete security setup.';
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  Future<void> _handleSkip() async {
    await ref.read(authProvider.notifier).dismissFirstLoginSecuritySetup();
    if (mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final biometric = auth.biometricAvailability;
    final needsNewPin = !auth.hasCustomPin;

    return Dialog(
      key: const Key('first_login_security_dialog'),
      backgroundColor: AppColors.pureWhite,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.rs(20)),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: AppColors.ctaGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    biometric.icon,
                    color: AppColors.pureWhite,
                    size: 30,
                  ),
                ),
              ),
              SizedBox(height: context.rs(14)),
              Text(
                'Secure Your Account',
                textAlign: TextAlign.center,
                style: AppTextStyles.headlineSmall(context),
              ),
              SizedBox(height: context.rs(6)),
              Text(
                needsNewPin
                    ? 'Create your 4-digit Transaction PIN and enable ${biometric.primaryLabel} for quick sign-in and purchases.'
                    : 'Enable ${biometric.primaryLabel} for quick sign-in and purchases, and confirm your 4-digit Transaction PIN.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall(context),
              ),
              SizedBox(height: context.rs(16)),

              // Biometric Login & Transaction Toggle
              Material(
                color: AppColors.warmCream,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColors.warmBorder),
                ),
                child: SwitchListTile(
                  key: const Key('first_login_biometric_switch'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  secondary: Icon(
                    biometric.icon,
                    color: AppColors.richMahogany,
                  ),
                  title: Text(
                    'Enable ${biometric.primaryLabel}',
                    style: AppTextStyles.titleSmall(context),
                  ),
                  subtitle: Text(
                    'Use for app unlock and approving transactions',
                    style: AppTextStyles.labelSmall(context),
                  ),
                  activeThumbColor: AppColors.pureWhite,
                  activeTrackColor: AppColors.richMahogany,
                  value: _enableBiometrics,
                  onChanged: _submitting
                      ? null
                      : (v) => setState(() => _enableBiometrics = v),
                ),
              ),
              SizedBox(height: context.rs(14)),

              Text(
                needsNewPin
                    ? 'Create 4-Digit Transaction PIN'
                    : 'Confirm 4-Digit Transaction PIN',
                style: AppTextStyles.labelLarge(
                  context,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: context.rs(8)),
              TextFormField(
                key: const Key('first_login_pin_field'),
                controller: _pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                textInputAction: needsNewPin
                    ? TextInputAction.next
                    : TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                validator: (v) {
                  final trimmed = (v ?? '').trim();
                  if (trimmed.length != 4) {
                    return 'Enter a 4-digit Transaction PIN';
                  }
                  if (needsNewPin && _weakPins.contains(trimmed)) {
                    return 'Choose a stronger PIN (avoid 1234 or 0000)';
                  }
                  return null;
                },
                decoration: const InputDecoration(
                  hintText: 'Enter 4-digit PIN',
                  prefixIcon: Icon(
                    Icons.pin_outlined,
                    color: AppColors.richMahogany,
                  ),
                ),
              ),

              if (needsNewPin) ...[
                SizedBox(height: context.rs(12)),
                Text(
                  'Confirm Transaction PIN',
                  style: AppTextStyles.labelLarge(
                    context,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: context.rs(8)),
                TextFormField(
                  key: const Key('first_login_confirm_pin_field'),
                  controller: _confirmPinController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleSave(),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  validator: (v) {
                    if ((v ?? '').trim() != _pinController.text.trim()) {
                      return 'PINs do not match';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    hintText: 'Re-enter 4-digit PIN',
                    prefixIcon: Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.richMahogany,
                    ),
                  ),
                ),
              ],

              if (_error != null) ...[
                SizedBox(height: context.rs(10)),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelMedium(
                    context,
                    color: AppColors.error,
                  ),
                ),
              ],

              SizedBox(height: context.rs(18)),
              FilledButton(
                key: const Key('first_login_setup_submit_btn'),
                onPressed: _submitting ? null : _handleSave,
                child: Text(
                  _submitting
                      ? 'Saving...'
                      : (_enableBiometrics
                            ? 'Confirm PIN & Enable ${biometric.primaryLabel}'
                            : 'Confirm Transaction PIN'),
                ),
              ),
              SizedBox(height: context.rs(6)),
              TextButton(
                key: const Key('first_login_setup_skip_btn'),
                onPressed: _submitting ? null : _handleSkip,
                child: Text(
                  'Skip for now',
                  style: AppTextStyles.labelMedium(
                    context,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
