import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/notifications/providers/notifications_provider.dart';

class DynovasDataApp extends ConsumerStatefulWidget {
  const DynovasDataApp({
    super.key,
    this.backgroundLockTimeout = const Duration(minutes: 5),
    this.nowProvider,
  });

  /// Background grace period before auto-locking an authenticated session.
  /// Defaults to 5 minutes so users can switch to WhatsApp or Contacts to copy
  /// a phone/meter number without getting locked out immediately.
  final Duration backgroundLockTimeout;

  /// Optional clock override for deterministic unit/widget testing.
  final DateTime Function()? nowProvider;

  @override
  ConsumerState<DynovasDataApp> createState() => _DynovasDataAppState();
}

class _DynovasDataAppState extends ConsumerState<DynovasDataApp>
    with WidgetsBindingObserver {
  bool _privacyCurtainVisible = false;
  DateTime? _backgroundedAt;

  DateTime _now() => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      ref.read(notificationsProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final biometricService = ref.read(biometricAuthServiceProvider);
    final auth = ref.read(authProvider);

    if (state == AppLifecycleState.resumed) {
      if (_privacyCurtainVisible && mounted) {
        setState(() => _privacyCurtainVisible = false);
      }

      final bgAt = _backgroundedAt;
      _backgroundedAt = null;

      if (auth.isAuthenticated &&
          !biometricService.shouldSuppressLifecycleLock &&
          bgAt != null &&
          _now().difference(bgAt) >= widget.backgroundLockTimeout) {
        ref.read(authProvider.notifier).lockSession();
        ref.read(appRouterProvider).go('/login');
      }
      return;
    }

    // Do not lock or obscure while an in-app OS Face ID / Fingerprint prompt
    // is visible (or immediately closing).
    if (biometricService.shouldSuppressLifecycleLock) {
      return;
    }

    if (!auth.isAuthenticated) {
      _backgroundedAt = null;
      return;
    }

    // Mask balances in the Android/iOS Recent Apps switcher whenever the app
    // loses focus or goes into the background.
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (!_privacyCurtainVisible && mounted) {
        setState(() => _privacyCurtainVisible = true);
      }
    }

    // Start the 5-minute grace timer when backgrounded; only lock immediately
    // if the app is completely detached/closed.
    if (state == AppLifecycleState.paused) {
      _backgroundedAt ??= _now();
    } else if (state == AppLifecycleState.detached) {
      _backgroundedAt = null;
      ref.read(authProvider.notifier).lockSession();
      ref.read(appRouterProvider).go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Dynovas Data',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: AppTextStyles.clampedTextScaler(context),
          ),
          child: Stack(
            children: [
              child ?? const SizedBox.shrink(),
              if (_privacyCurtainVisible)
                Positioned.fill(
                  child: ColoredBox(
                    color: AppColors.warmCream,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/dynovas_data_logo.png',
                            height: 68,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 12),
                          const Icon(
                            Icons.lock_outline_rounded,
                            color: AppColors.richMahogany,
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
