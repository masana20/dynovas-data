import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../home/providers/demo_wallet_provider.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final authNotifier = ref.read(authProvider.notifier);
      if (!ref.read(authProvider).initialized) {
        await authNotifier.initialize();
      } else {
        await authNotifier.refreshBiometricAvailability();
      }
      final saved = ref.read(authProvider).savedUser;
      if (saved != null && _identifierController.text.isEmpty && mounted) {
        _identifierController.text = saved.email;
      }
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _afterLoginSync() async {
    final fcmToken = ref.read(notificationsProvider).fcmToken;
    if (fcmToken != null && fcmToken.isNotEmpty) {
      await ref.read(authProvider.notifier).registerDeviceFcmToken(fcmToken);
    }
    await Future.wait([
      ref.read(demoWalletProvider.notifier).syncFromBackend(),
      ref.read(notificationsProvider.notifier).syncFromBackend(),
    ]);
  }

  Future<void> _handlePasswordLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      await ref
          .read(authProvider.notifier)
          .loginWithPassword(
            identifier: _identifierController.text,
            password: _passwordController.text,
          );
      await _afterLoginSync();
      if (!mounted) return;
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

  Future<void> _handleBiometricLogin() async {
    FocusScope.of(context).unfocus();
    final result = await ref.read(authProvider.notifier).loginWithBiometrics();
    if (!mounted) return;
    if (result.success) {
      await _afterLoginSync();
      if (!mounted) return;
      context.go('/home');
    } else if (result.message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message!)));
    }
  }

  void _showForgotPasswordSheet() {
    final emailCtrl = TextEditingController(text: _identifierController.text);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reset Password',
                    style: AppTextStyles.headlineSmall(context),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Enter your registered email or phone number to receive a password reset link once live servers are connected.',
                    style: AppTextStyles.bodySmall(context),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email or Phone Number',
                      hintText: 'e.g. you@example.com',
                      prefixIcon: Icon(
                        Icons.mail_outline_rounded,
                        color: AppColors.richMahogany,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Password reset preview recorded. Live reset emails activate when backend is connected.',
                          ),
                        ),
                      );
                    },
                    child: const Text('Send Reset Link (Preview)'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ).whenComplete(emailCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final biometric = auth.biometricAvailability;
    final returningUser = auth.savedUser;

    return Scaffold(
      backgroundColor: AppColors.warmSurfaceTint,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: context.pagePadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: context.rs(12)),
                Center(
                  child: Image.asset(
                    'assets/images/dynovas_data_logo.png',
                    height: context.rs(68),
                    fit: BoxFit.contain,
                  ),
                ),
                SizedBox(height: context.rs(20)),

                Text(
                  returningUser != null
                      ? 'Welcome back, ${returningUser.firstName}'
                      : 'Sign In to Dynovas Data',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headlineMedium(context),
                ),
                SizedBox(height: context.rs(6)),
                Text(
                  'Access instant mobile data, airtime, cable TV, electricity & exam PINs.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall(context),
                ),
                SizedBox(height: context.rs(18)),

                const DemoModeBanner(
                  title: 'Preview Authentication',
                  message:
                      'Accounts are stored locally on your device for testing. ${ApiConfig.demoBannerMessage}',
                ),
                SizedBox(height: context.rs(18)),

                // Login Form Card
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(context.rs(18)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Email, Username or Phone',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('login_identifier_field'),
                          controller: _identifierController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            if (v == null || v.trim().length < 3) {
                              return 'Enter your email, username, or phone number';
                            }
                            return null;
                          },
                          decoration: const InputDecoration(
                            hintText: 'e.g. you@example.com or 08031234567',
                            prefixIcon: Icon(
                              Icons.person_outline_rounded,
                              color: AppColors.richMahogany,
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(16)),

                        Text(
                          'Password',
                          style: AppTextStyles.labelLarge(
                            context,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        TextFormField(
                          key: const Key('login_password_field'),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _handlePasswordLogin(),
                          validator: (v) {
                            if (v == null || v.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            hintText: 'Enter your password',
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
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showForgotPasswordSheet,
                            child: Text(
                              'Forgot Password?',
                              style: AppTextStyles.labelMedium(
                                context,
                                color: AppColors.richMahogany,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        SizedBox(height: context.rs(6)),

                        FilledButton.icon(
                          key: const Key('login_submit_btn'),
                          onPressed: _submitting ? null : _handlePasswordLogin,
                          icon: const Icon(Icons.login_rounded, size: 20),
                          label: Text(
                            _submitting ? 'Signing In...' : 'Sign In',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: context.rs(14)),

                // Fingerprint / Touch ID / Face ID Quick Login Card
                Card(
                  color: AppColors.warmCream,
                  child: InkWell(
                    key: const Key('login_biometric_btn'),
                    onTap: _handleBiometricLogin,
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rs(16),
                        vertical: context.rs(14),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: context.rs(48),
                            height: context.rs(48),
                            decoration: BoxDecoration(
                              gradient: AppColors.ctaGradient,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              biometric.icon,
                              color: AppColors.pureWhite,
                              size: 26,
                            ),
                          ),
                          SizedBox(width: context.rs(14)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sign in with ${biometric.primaryLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.titleSmall(
                                    context,
                                    color: AppColors.richMahogany,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  auth.canUseBiometricLogin
                                      ? 'Tap to unlock as ${returningUser!.firstName}'
                                      : 'Enable during Sign Up or in Profile → Security',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.labelSmall(context),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            auth.canUseBiometricLogin
                                ? Icons.verified_user_rounded
                                : Icons.chevron_right_rounded,
                            color: AppColors.richMahogany,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SizedBox(height: context.rs(18)),

                // Sign Up Row
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?",
                      style: AppTextStyles.bodySmall(context),
                    ),
                    TextButton(
                      key: const Key('go_to_signup_btn'),
                      onPressed: () => context.push('/signup'),
                      child: Text(
                        'Create Account',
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
