import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/notifications/providers/notifications_provider.dart';

class DynovasDataApp extends ConsumerStatefulWidget {
  const DynovasDataApp({super.key});

  @override
  ConsumerState<DynovasDataApp> createState() => _DynovasDataAppState();
}

class _DynovasDataAppState extends ConsumerState<DynovasDataApp>
    with WidgetsBindingObserver {
  bool _privacyCurtainVisible = false;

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
      return;
    }

    // Do not lock or obscure while an in-app OS Face ID / Fingerprint prompt
    // is visible (or immediately closing).
    if (biometricService.shouldSuppressLifecycleLock) {
      return;
    }

    if (!auth.isAuthenticated) {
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

    // Bank-grade minimize lock: as soon as the app is minimized/backgrounded,
    // lock the session and require Fingerprint / Face ID or Password on return.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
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
