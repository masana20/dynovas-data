import 'dart:async';

import 'package:dynovas_data/core/network/api_client.dart';
import 'package:dynovas_data/core/network/token_storage.dart';
import 'package:dynovas_data/features/auth/presentation/login_screen.dart';
import 'package:dynovas_data/features/auth/providers/auth_provider.dart';
import 'package:dynovas_data/features/auth/services/biometric_auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DelayedBiometricAuthNotifier extends AuthNotifier {
  _DelayedBiometricAuthNotifier(
    super.bio,
    super.api, {
    required this.apiCompleter,
  }) {
    const user = AuthUser(
      id: 'usr_1',
      fullName: 'Amina Yusuf',
      username: 'amina',
      email: 'amina@dynovasdata.com',
      phone: '08031234567',
    );
    state = const AuthState(
      initialized: true,
      isAuthenticated: false,
      biometricEnabled: true,
      biometricForTransactions: true,
      twoFactorEnabled: false,
      biometricAvailability: BiometricAvailability(
        isDeviceSupported: true,
        canCheckBiometrics: true,
        hasFaceId: false,
        hasFingerprint: true,
      ),
      transactionPin: '2468',
      hasCustomPin: true,
      sessionLocked: false,
      savedUser: user,
    );
  }

  final Completer<BiometricAuthResult> apiCompleter;

  @override
  Future<void> refreshBiometricAvailability() async {}

  @override
  Future<BiometricAuthResult> loginWithBiometrics({
    VoidCallback? onBiometricVerified,
  }) async {
    onBiometricVerified?.call();
    return apiCompleter.future;
  }
}

void main() {
  testWidgets(
    'Shows loading spinner overlay right after fingerprint verification during login',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final completer = Completer<BiometricAuthResult>();
      final mockApi = ApiClient(
        tokenStorage: SecureTokenStorage(),
        useMockMode: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(mockApi),
            authProvider.overrideWith(
              (ref) => _DelayedBiometricAuthNotifier(
                ref.read(biometricAuthServiceProvider),
                mockApi,
                apiCompleter: completer,
              ),
            ),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('biometric_login_spinner_overlay')),
        findsNothing,
      );

      // Scroll biometric card into view and tap
      final bioBtn = find.byKey(const Key('login_biometric_btn'));
      await tester.ensureVisible(bioBtn);
      await tester.pumpAndSettle();
      await tester.tap(bioBtn);
      await tester.pump();

      // Immediately after fingerprint succeeds, spinner overlay must be visible
      expect(
        find.byKey(const Key('biometric_login_spinner_overlay')),
        findsOneWidget,
      );
      expect(find.text('Signing In...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsWidgets);

      // Complete with failure -> overlay dismisses cleanly
      completer.complete(
        const BiometricAuthResult(success: false, message: 'Network error'),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('biometric_login_spinner_overlay')),
        findsNothing,
      );
    },
  );
}
