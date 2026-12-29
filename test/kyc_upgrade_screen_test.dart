import 'package:dynovas_data/core/network/api_client.dart';
import 'package:dynovas_data/core/network/token_storage.dart';
import 'package:dynovas_data/features/auth/providers/auth_provider.dart';
import 'package:dynovas_data/features/wallet/presentation/kyc_upgrade_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'KycUpgradeScreen lets user pick NIN/BVN from dropdown, validates 11 digits, and upgrades KYC',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final router = GoRouter(
        initialLocation: '/kyc-upgrade',
        routes: [
          GoRoute(
            path: '/kyc-upgrade',
            builder: (context, state) => const KycUpgradeScreen(),
          ),
          GoRoute(
            path: '/fund-wallet',
            builder: (context, state) =>
                const Scaffold(body: Text('Fund Wallet Target')),
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(
            ApiClient(tokenStorage: SecureTokenStorage(), useMockMode: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Seed a logged-in mock user with unverified KYC
      await container
          .read(authProvider.notifier)
          .loginWithPassword(
            identifier: 'demo@dynovasdata.com',
            password: 'Password123!',
          );
      expect(container.read(authProvider).user?.isKycVerified, isFalse);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Switch dropdown from NIN to BVN
      await tester.tap(find.byKey(const Key('kyc_id_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BVN (Bank Verification Number)').last);
      await tester.pumpAndSettle();

      // Submitting short ID shows validation error
      await tester.enterText(
        find.byKey(const Key('kyc_id_number_field')),
        '12345',
      );
      await tester.tap(find.byKey(const Key('kyc_submit_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('BVN number must be exactly 11 digits.'),
        findsOneWidget,
      );

      // Submitting valid 11-digit BVN succeeds and navigates to /fund-wallet
      await tester.enterText(
        find.byKey(const Key('kyc_id_number_field')),
        '22334455667',
      );
      await tester.tap(find.byKey(const Key('kyc_submit_button')));
      await tester.pumpAndSettle();

      expect(container.read(authProvider).user?.isKycVerified, isTrue);
      expect(container.read(authProvider).user?.kycIdType, 'bvn');
      expect(container.read(authProvider).user?.kycIdLast4, '5667');
      expect(find.text('Fund Wallet Target'), findsOneWidget);
    },
  );
}
