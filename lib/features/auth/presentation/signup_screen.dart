import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../home/providers/demo_wallet_provider.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../providers/auth_provider.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _pinController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _enableBiometric = true;
  bool _submitting = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final rawPin = _pinController.text.trim();
      final bioGranted = await ref
          .read(authProvider.notifier)
          .signUp(
            fullName: _fullNameController.text,
            username: _usernameController.text,
            email: _emailController.text,
            phone: DynovasFormatters.normalizePhone(_phoneController.text),
            password: _passwordController.text,
            transactionPin: rawPin.length == 4 ? rawPin : null,
            enableBiometric: _enableBiometric,
          );
      final fcmToken = ref.read(notificationsProvider).fcmToken;
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await ref.read(authProvider.notifier).registerDeviceFcmToken(fcmToken);
      }
      await Future.wait([
        ref.read(demoWalletProvider.notifier).syncFromBackend(),
        ref.read(notificationsProvider.notifier).syncFromBackend(),
      ]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            bioGranted
                ? 'Account created! Quick biometric login is enabled.'
                : (_enableBiometric
                      ? 'Account created! Enable biometrics anytime in Settings → Security.'
                      : 'Account created! Welcome to Dynovas Data.'),
          ),
        ),
      );
      context.go('/home');
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final biometric = ref.watch(authProvider).biometricAvailability;

    return Scaffold(
      backgroundColor: AppColors.warmSurfaceTint,
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: context.pagePadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Join Dynovas Data',
                  style: AppTextStyles.headlineMedium(context),
                ),
                SizedBox(height: context.rs(6)),
                Text(
                  'Create your account for instant data, airtime, cable TV, NEPA bills & exam PINs.',
                  style: AppTextStyles.bodySmall(context),
                ),
                SizedBox(height: context.rs(18)),

                Card(
                  child: Padding(
                    padding: EdgeInsets.all(context.rs(18)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Full Name',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('signup_fullname_field'),
                          controller: _fullNameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            if (v == null || v.trim().length < 2) {
                              return 'Enter your full name';
                            }
                            return null;
                          },
                          decoration: const InputDecoration(
                            hintText: 'e.g. Anas Sadiq',
                            prefixIcon: Icon(
                              Icons.badge_outlined,
                              color: AppColors.richMahogany,
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(14)),

                        Text(
                          'Username',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('signup_username_field'),
                          controller: _usernameController,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z0-9_.-]'),
                            ),
                          ],
                          validator: (v) {
                            if (v == null || v.trim().length < 3) {
                              return 'Username must be at least 3 characters';
                            }
                            return null;
                          },
                          decoration: const InputDecoration(
                            hintText: 'e.g. dynovas_user',
                            prefixIcon: Icon(
                              Icons.alternate_email_rounded,
                              color: AppColors.richMahogany,
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(14)),

                        Text(
                          'Email Address',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('signup_email_field'),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            final email = (v ?? '').trim();
                            if (!email.contains('@') || !email.contains('.')) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                          decoration: const InputDecoration(
                            hintText: 'e.g. you@example.com',
                            prefixIcon: Icon(
                              Icons.mail_outline_rounded,
                              color: AppColors.richMahogany,
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(14)),

                        Text(
                          'Phone Number',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('signup_phone_field'),
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9+\s-]'),
                            ),
                            LengthLimitingTextInputFormatter(15),
                          ],
                          validator: DynovasFormatters.validateNigerianPhone,
                          decoration: const InputDecoration(
                            hintText: 'e.g. 08031234567',
                            prefixIcon: Icon(
                              Icons.phone_outlined,
                              color: AppColors.richMahogany,
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(14)),

                        Text(
                          'Password',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('signup_password_field'),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            if (v == null || v.length < 8) {
                              return 'Password must be at least 8 characters';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            hintText: 'Minimum 8 characters',
                            prefixIcon: const Icon(
                              Icons.lock_outline_rounded,
                              color: AppColors.richMahogany,
                            ),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(14)),

                        Text(
                          'Confirm Password',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('signup_confirm_password_field'),
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _handleSignUp(),
                          validator: (v) {
                            if (v != _passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            hintText: 'Re-enter your password',
                            prefixIcon: const Icon(
                              Icons.lock_reset_rounded,
                              color: AppColors.richMahogany,
                            ),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(14)),

                        Text(
                          '4-Digit Transaction PIN (Optional)',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('signup_pin_field'),
                          controller: _pinController,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                          ],
                          validator: (v) {
                            final trimmed = (v ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            if (trimmed.length != 4) {
                              return 'Enter exactly 4 digits';
                            }
                            if (const {
                              '0000',
                              '1111',
                              '1234',
                              '2222',
                              '4321',
                            }.contains(trimmed)) {
                              return 'Choose a stronger PIN (avoid 1234 or repeated digits)';
                            }
                            return null;
                          },
                          decoration: const InputDecoration(
                            hintText: 'e.g. 2468 (used to approve purchases)',
                            prefixIcon: Icon(
                              Icons.pin_outlined,
                              color: AppColors.richMahogany,
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(16)),

                        // Biometric Login Toggle
                        Material(
                          color: AppColors.warmCream,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(color: AppColors.warmBorder),
                          ),
                          child: SwitchListTile(
                            key: const Key('signup_biometric_switch'),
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
                              'Sign back in faster using your fingerprint, Touch ID, or Face ID',
                              style: AppTextStyles.labelSmall(context),
                            ),
                            activeThumbColor: AppColors.pureWhite,
                            activeTrackColor: AppColors.richMahogany,
                            value: _enableBiometric,
                            onChanged: (v) =>
                                setState(() => _enableBiometric = v),
                          ),
                        ),
                        SizedBox(height: context.rs(18)),

                        FilledButton.icon(
                          key: const Key('signup_submit_btn'),
                          onPressed: _submitting ? null : _handleSignUp,
                          icon: const Icon(Icons.person_add_rounded, size: 20),
                          label: Text(
                            _submitting
                                ? 'Creating Account...'
                                : 'Create Account',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: context.rs(14)),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Already have an account?',
                      style: AppTextStyles.bodySmall(context),
                    ),
                    TextButton(
                      onPressed: () => context.pop(),
                      child: Text(
                        'Sign In',
                        style: AppTextStyles.labelLarge(
                          context,
                          color: AppColors.richMahogany,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.rs(12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
