import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/providers/notifications_provider.dart';

class DynovasDataApp extends ConsumerStatefulWidget {
  const DynovasDataApp({super.key});

  @override
  ConsumerState<DynovasDataApp> createState() => _DynovasDataAppState();
}

class _DynovasDataAppState extends ConsumerState<DynovasDataApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(notificationsProvider.notifier).initialize();
    });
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
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
