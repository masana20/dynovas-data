import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/home/presentation/main_shell_screen.dart';
import '../../features/identity/presentation/verify_identity_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/bank_settings_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/referral_screen.dart';
import '../../features/profile/presentation/security_screen.dart';
import '../../features/profile/presentation/statement_screen.dart';
import '../../features/profile/presentation/user_profile_screen.dart';
import '../../features/services/presentation/services_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/support/presentation/support_screen.dart';
import '../../features/topup/presentation/buy_airtime_screen.dart';
import '../../features/topup/presentation/buy_data_screen.dart';
import '../../features/topup/presentation/cable_tv_screen.dart';
import '../../features/topup/presentation/electricity_screen.dart';
import '../../features/topup/presentation/exam_pin_screen.dart';
import '../../features/topup/presentation/voice_bundles_screen.dart';
import '../../features/wallet/presentation/fund_wallet_screen.dart';
import '../../features/wallet/presentation/kyc_upgrade_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        name: 'signup',
        builder: (context, state) => const SignUpScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/services',
                name: 'services',
                builder: (context, state) => const ServicesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                name: 'transactions',
                builder: (context, state) => HistoryScreen(
                  initialTransactionId: state.uri.queryParameters['txId'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                name: 'settings',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/support',
        name: 'support',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: '/settings/profile',
        name: 'settings-profile',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const UserProfileScreen(),
      ),
      GoRoute(
        path: '/settings/security',
        name: 'settings-security',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SecurityScreen(),
      ),
      GoRoute(
        path: '/settings/statement',
        name: 'settings-statement',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const StatementScreen(),
      ),
      GoRoute(
        path: '/settings/bank',
        name: 'settings-bank',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BankSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/referral',
        name: 'settings-referral',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ReferralScreen(),
      ),
      GoRoute(
        path: '/buy-data',
        name: 'buy-data',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BuyDataScreen(),
      ),
      GoRoute(
        path: '/buy-airtime',
        name: 'buy-airtime',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BuyAirtimeScreen(),
      ),
      GoRoute(
        path: '/cable-tv',
        name: 'cable-tv',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => CableTvScreen(
          initialProvider: state.uri.queryParameters['provider'],
        ),
      ),
      GoRoute(
        path: '/electricity',
        name: 'electricity',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ElectricityScreen(),
      ),
      GoRoute(
        path: '/exam-pin',
        name: 'exam-pin',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ExamPinScreen(),
      ),
      GoRoute(
        path: '/voice-bundles',
        name: 'voice-bundles',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const VoiceBundlesScreen(),
      ),
      GoRoute(
        path: '/verify-identity',
        name: 'verify-identity',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const VerifyIdentityScreen(),
      ),
      GoRoute(
        path: '/fund-wallet',
        name: 'fund-wallet',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const FundWalletScreen(),
      ),
      GoRoute(
        path: '/kyc-upgrade',
        name: 'kyc-upgrade',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const KycUpgradeScreen(),
      ),
    ],
  );
});
