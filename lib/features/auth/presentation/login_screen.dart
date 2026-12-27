import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

class _LoginScreenState extends ConsumerState<LoginScreen>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  bool _biometricSigningIn = false;
  bool _autoBiometricAttempted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      final authNotifier = ref.read(authProvider.notifier);
      if (!ref.read(authProvider).initialized) {
        await authNotifier.initialize();
      } else {
        await authNotifier.refreshBiometricAvailability();
      }
      if (!mounted) return;
      final auth = ref.read(authProvider);
      final saved = auth.savedUser;
      if (saved != null && _identifierController.text.isEmpty) {
        _identifierController.text = saved.email;
      }

      final lifecycle = WidgetsBinding.instance.lifecycleState;
      final isForeground =
          lifecycle == null || lifecycle == AppLifecycleState.resumed;
      if (isForeground) {
        await _maybeAutoTriggerBiometric();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _maybeAutoTriggerBiometric();
    }
  }

  Future<void> _maybeAutoTriggerBiometric() async {
    if (_autoBiometricAttempted || !mounted) return;
    final auth = ref.read(authProvider);
    if (!auth.sessionLocked ||
        !auth.canUseBiometricLogin ||
        auth.isAuthenticated ||
        ref.read(apiClientProvider).useMockMode) {
      return;
    }
    _autoBiometricAttempted = true;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (mounted && !ref.read(authProvider).isAuthenticated) {
      await _handleBiometricLogin();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
      if (!ref
          .read(notificationsProvider.notifier)
          .consumePendingNavigation()) {
        context.go('/home');
      }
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
    if (_submitting || _biometricSigningIn) return;
    FocusScope.of(context).unfocus();
    try {
      final result = await ref
          .read(authProvider.notifier)
          .loginWithBiometrics(
            onBiometricVerified: () {
              if (mounted) {
                setState(() => _biometricSigningIn = true);
              }
            },
          );
      if (!mounted) return;
      if (result.success) {
        if (!_biometricSigningIn) {
          setState(() => _biometricSigningIn = true);
        }
        await _afterLoginSync();
        if (!mounted) return;
        if (!ref
            .read(notificationsProvider.notifier)
            .consumePendingNavigation()) {
          context.go('/home');
        }
      } else if (result.message != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result.message!)));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not complete biometric sign-in. Try again.'),
        ),
      );
    } finally {
      if (mounted && _biometricSigningIn) {
        setState(() => _biometricSigningIn = false);
      }
    }
  }

  void _showForgotPasswordSheet() {
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => _ForgotPasswordSheet(
        initialIdentifier: _identifierController.text.trim(),
      ),
    ).then((resetIdentifier) {
      if (!mounted || resetIdentifier == null) return;
      if (resetIdentifier.isNotEmpty) {
        _identifierController.text = resetIdentifier;
        _passwordController.clear();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            'Password reset successfully. Sign in with your new password.',
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final biometric = auth.biometricAvailability;
    final returningUser = auth.savedUser;

    final isBusy = _submitting || _biometricSigningIn;

    return Scaffold(
      backgroundColor: AppColors.warmSurfaceTint,
      body: Stack(
        children: [
          SafeArea(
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
                      auth.sessionLocked
                          ? 'Session locked for your security. Verify with ${biometric.primaryLabel} or your password to continue.'
                          : 'Access instant mobile data, airtime, cable TV, electricity & exam PINs.',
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
                              onPressed: isBusy ? null : _handlePasswordLogin,
                              icon: _submitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.pureWhite,
                                      ),
                                    )
                                  : const Icon(Icons.login_rounded, size: 20),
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
                        onTap: isBusy ? null : _handleBiometricLogin,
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
                                child: _biometricSigningIn
                                    ? const Center(
                                        child: SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppColors.pureWhite,
                                          ),
                                        ),
                                      )
                                    : Icon(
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
                                      _biometricSigningIn
                                          ? 'Signing in...'
                                          : 'Sign in with ${biometric.primaryLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.titleSmall(
                                        context,
                                        color: AppColors.richMahogany,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _biometricSigningIn
                                          ? 'Verifying your account & loading wallet...'
                                          : auth.canUseBiometricLogin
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
          if (_biometricSigningIn)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.45),
                child: Center(
                  child: Container(
                    key: const Key('biometric_login_spinner_overlay'),
                    margin: const EdgeInsets.symmetric(horizontal: 32),
                    padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                      color: AppColors.pureWhite,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          padding: const EdgeInsets.all(14),
                          decoration: const BoxDecoration(
                            color: AppColors.softCopperTint,
                            shape: BoxShape.circle,
                          ),
                          child: const CircularProgressIndicator(
                            strokeWidth: 3.2,
                            color: AppColors.burntCopper,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Signing In...',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.titleMedium(
                            context,
                            color: AppColors.deepEspresso,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Verifying your account & loading your wallet. Please wait...',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall(
                            context,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ForgotPasswordSheet extends ConsumerStatefulWidget {
  const _ForgotPasswordSheet({required this.initialIdentifier});

  final String initialIdentifier;

  @override
  ConsumerState<_ForgotPasswordSheet> createState() =>
      _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends ConsumerState<_ForgotPasswordSheet> {
  late final TextEditingController _identifierCtrl;
  final _codeCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  int _step = 0; // 0 = identifier, 1 = 6-digit OTP, 2 = new password
  bool _busy = false;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _error;
  String? _info;
  int _resendSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _identifierCtrl = TextEditingController(text: widget.initialIdentifier);
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _identifierCtrl.dispose();
    _codeCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendSeconds = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  Future<void> _sendCode({bool isResend = false}) async {
    final identifier = _identifierCtrl.text.trim();
    if (identifier.length < 3) {
      setState(
        () => _error = 'Enter your registered email, username, or phone.',
      );
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      if (!isResend) _info = null;
    });

    final res = await ref
        .read(authProvider.notifier)
        .requestPasswordReset(identifier);

    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res.success) {
        _step = 1;
        _info = res.message;
        _error = null;
      } else {
        _error = res.message;
      }
    });

    if (res.success) {
      _startCooldown();
    }
  }

  Future<void> _verifyCode() async {
    final code = _codeCtrl.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = 'Enter the 6-digit code sent to your email.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final res = await ref
        .read(authProvider.notifier)
        .verifyPasswordResetCode(
          identifier: _identifierCtrl.text.trim(),
          code: code,
        );

    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res.success) {
        _step = 2;
        _info = 'Code verified. Choose a new password below.';
        _error = null;
      } else {
        _error = res.message;
      }
    });
  }

  Future<void> _submitNewPassword() async {
    final newPw = _newPasswordCtrl.text;
    final confirmPw = _confirmPasswordCtrl.text;
    if (newPw.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters.');
      return;
    }
    if (newPw != confirmPw) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final res = await ref
        .read(authProvider.notifier)
        .confirmPasswordReset(
          identifier: _identifierCtrl.text.trim(),
          code: _codeCtrl.text.trim(),
          newPassword: newPw,
        );

    if (!mounted) return;
    if (res.success) {
      Navigator.of(context).pop(_identifierCtrl.text.trim());
    } else {
      setState(() {
        _busy = false;
        _error = res.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Reset Password',
      'Enter Verification Code',
      'Set New Password',
    ];
    final subtitles = [
      'Enter your registered email, username, or phone number and we will email a 6-digit verification code.',
      'Check your registered email inbox (and Spam folder) for the 6-digit code.',
      'Choose a strong password (at least 8 characters). All previous sessions will be signed out.',
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _step -= 1;
                              _error = null;
                            }),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  Expanded(
                    child: Text(
                      titles[_step],
                      style: AppTextStyles.headlineSmall(context),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warmSurfaceTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Step ${_step + 1} of 3',
                      style: AppTextStyles.labelSmall(
                        context,
                        color: AppColors.richMahogany,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(subtitles[_step], style: AppTextStyles.bodySmall(context)),
              const SizedBox(height: 14),

              if (_info != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _info!,
                    style: AppTextStyles.bodySmall(
                      context,
                      color: AppColors.success,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: AppTextStyles.bodySmall(
                      context,
                      color: AppColors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (_step == 0) ...[
                TextField(
                  controller: _identifierCtrl,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _sendCode(),
                  decoration: const InputDecoration(
                    labelText: 'Email, Username, or Phone',
                    hintText: 'e.g. you@example.com',
                    prefixIcon: Icon(
                      Icons.mail_outline_rounded,
                      color: AppColors.richMahogany,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : () => _sendCode(),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.pureWhite,
                          ),
                        )
                      : const Text('Send 6-Digit Code'),
                ),
              ] else if (_step == 1) ...[
                TextField(
                  controller: _codeCtrl,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 8,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _verifyCode(),
                  decoration: const InputDecoration(
                    labelText: '6-Digit Verification Code',
                    hintText: '000000',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _verifyCode,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.pureWhite,
                          ),
                        )
                      : const Text('Verify Code'),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: (_busy || _resendSeconds > 0)
                        ? null
                        : () => _sendCode(isResend: true),
                    child: Text(
                      _resendSeconds > 0
                          ? 'Resend code in ${_resendSeconds}s'
                          : 'Resend Verification Code',
                    ),
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _newPasswordCtrl,
                  enabled: !_busy,
                  obscureText: _obscureNew,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    hintText: 'At least 8 characters',
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.richMahogany,
                    ),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscureNew = !_obscureNew),
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmPasswordCtrl,
                  enabled: !_busy,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submitNewPassword(),
                  decoration: InputDecoration(
                    labelText: 'Confirm New Password',
                    prefixIcon: const Icon(
                      Icons.lock_reset_rounded,
                      color: AppColors.richMahogany,
                    ),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _submitNewPassword,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.pureWhite,
                          ),
                        )
                      : const Text('Reset Password'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
