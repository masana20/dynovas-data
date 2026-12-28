import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dynovas_data/app.dart';
import 'package:dynovas_data/core/data/mock_data.dart';
import 'package:dynovas_data/core/network/api_client.dart';
import 'package:dynovas_data/core/network/token_storage.dart';
import 'package:dynovas_data/core/utils/app_text_styles.dart';
import 'package:dynovas_data/features/auth/providers/auth_provider.dart';
import 'package:dynovas_data/features/auth/services/biometric_auth_service.dart';
import 'package:dynovas_data/features/notifications/models/app_notification.dart';
import 'package:dynovas_data/features/notifications/providers/notifications_provider.dart';
import 'package:dynovas_data/features/notifications/services/push_notification_service.dart';

class _FakePushNotificationService extends PushNotificationService {
  void Function(String? payload)? onTap;
  final List<NotificationRouteTarget> sentTargets = [];

  @override
  Future<PushInitResult> initialize({
    required void Function(String? payload) onNotificationTap,
    void Function(RemotePushEvent event)? onForegroundRemoteMessage,
    void Function(String token)? onFcmTokenUpdated,
  }) async {
    onTap = onNotificationTap;
    return const PushInitResult(
      localReady: true,
      fcmReady: true,
      fcmToken: 'fake_fcm_token_test_1234',
    );
  }

  @override
  Future<bool> showLocalPush({
    required int id,
    required String title,
    required String body,
    required NotificationRouteTarget target,
  }) async {
    sentTargets.add(target);
    return true;
  }

  void simulateUserTap(String payload) {
    onTap?.call(payload);
  }
}

class _FakeBiometricService extends BiometricAuthService {
  _FakeBiometricService({this.shouldSucceed = true});

  final bool shouldSucceed;
  int authCalls = 0;

  @override
  Future<BiometricAvailability> checkAvailability() async {
    return const BiometricAvailability(
      isDeviceSupported: true,
      canCheckBiometrics: true,
      hasFaceId: true,
      hasFingerprint: true,
    );
  }

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async {
    authCalls += 1;
    if (shouldSucceed) {
      return const BiometricAuthResult(success: true);
    }
    return const BiometricAuthResult(
      success: false,
      message: 'Biometric verification was cancelled.',
    );
  }
}

Future<void> _enterPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    final key = find.byKey(Key('pin_key_$digit'));
    await tester.ensureVisible(key);
    await tester.tap(key);
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

ApiClient _mockApiClient() =>
    ApiClient(tokenStorage: SecureTokenStorage(), useMockMode: true);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Splash transitions to 3-slide onboarding and reaches Home', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(_mockApiClient()),
          biometricAuthServiceProvider.overrideWithValue(
            _FakeBiometricService(),
          ),
          pushNotificationServiceProvider.overrideWithValue(
            _FakePushNotificationService(),
          ),
        ],
        child: const DynovasDataApp(),
      ),
    );

    // Splash renders
    expect(find.textContaining('Dynovas Integrated Limited'), findsOneWidget);

    // Wait for splash auto-navigation timer
    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pumpAndSettle();

    // Onboarding Slide 1 visible
    expect(find.text('Instant Mobile Data & Airtime Top-Up'), findsOneWidget);

    // Skip to Login screen (no guest mode allowed), sign in with credentials -> Home
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Sign In to Dynovas Data'), findsOneWidget);
    expect(find.textContaining('Guest'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('login_identifier_field')),
      'tester@dynovasdata.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'password123',
    );
    final loginSubmit = find.byKey(const Key('login_submit_btn'));
    await tester.scrollUntilVisible(
      loginSubmit,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(loginSubmit);
    await tester.pumpAndSettle();

    // First-login security setup popup appears immediately after login
    expect(
      find.byKey(const Key('first_login_security_dialog')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('first_login_setup_skip_btn')));
    await tester.pumpAndSettle();

    // Home preview shell visible
    expect(find.text('Transaction Balance'), findsOneWidget);
    expect(find.text('Quick services'), findsOneWidget);
    expect(find.text('Buy Data'), findsOneWidget);
    expect(find.text('Buy Airtime'), findsOneWidget);

    // Check Services & Transactions tabs render cleanly
    await tester.tap(find.text('Services'));
    await tester.pumpAndSettle();
    expect(find.text('Buy Mobile Data'), findsOneWidget);

    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tx_filter_service')), findsOneWidget);
  });

  testWidgets(
    'Buy Data preview flow validates phone and shows demo confirmation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({
        'dynovas_onboarding_seen': true,
        'dynovas_auth_logged_in': true,
        'dynovas_auth_email': 'tester@dynovasdata.com',
        'dynovas_auth_full_name': 'Dynovas Tester',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_mockApiClient()),
            biometricAuthServiceProvider.overrideWithValue(
              _FakeBiometricService(),
            ),
          ],
          child: const DynovasDataApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Navigate to Buy Data
      final buyDataTile = find.text('Buy Data');
      await tester.ensureVisible(buyDataTile);
      await tester.pumpAndSettle();
      await tester.tap(buyDataTile);
      await tester.pumpAndSettle();
      expect(find.text('Buy Mobile Data'), findsOneWidget);

      // Verify Data Type selector uses a BottomSheet instead of a Dropdown
      expect(find.byType(DropdownButton<String>), findsNothing);
      final dataTypeField = find.byKey(const Key('data_type_picker_field'));
      await tester.ensureVisible(dataTypeField);
      await tester.pumpAndSettle();
      await tester.tap(dataTypeField);
      await tester.pumpAndSettle();
      expect(find.text('Select MTN Data Type'), findsOneWidget);

      await tester.tap(find.text('Corporate Gifting'));
      await tester.pumpAndSettle();
      expect(find.text('Select MTN Data Type'), findsNothing);
      expect(find.text('Corporate Gifting'), findsWidgets);

      // Enter recipient number & submit
      final phoneField = find.byKey(const Key('buy_data_phone_field'));
      await tester.scrollUntilVisible(
        phoneField,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(phoneField, '08031234567');
      await tester.pumpAndSettle();

      final submitBtn = find.textContaining('Buy Data (');
      await tester.scrollUntilVisible(
        submitBtn,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Transaction PIN bottom sheet opens — wrong PIN shows error, valid PIN succeeds
      expect(find.text('Enter Transaction PIN'), findsOneWidget);
      await _enterPin(tester, '9999');
      expect(find.textContaining('Incorrect Transaction PIN'), findsOneWidget);
      await _enterPin(tester, '1234');

      // Transaction Status Dialog appears cleanly (no head banner toast)
      expect(find.text('Transaction Successful'), findsOneWidget);
      expect(find.text('Receipt'), findsOneWidget);
      expect(find.text('Sample'), findsNothing);
      expect(find.textContaining('Demo Wallet'), findsNothing);
    },
  );

  testWidgets('AppTextStyles scales smoothly across compact and large phones', (
    WidgetTester tester,
  ) async {
    Future<double> measure(double width) async {
      late double scaled;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 800)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                scaled = AppTextStyles.sp(context, 16);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      return scaled;
    }

    final smallPhone = await measure(320);
    final standardPhone = await measure(375);
    final largePhone = await measure(430);
    final tablet = await measure(900);

    expect(smallPhone, lessThan(standardPhone));
    expect(standardPhone, equals(16.0));
    expect(largePhone, greaterThan(standardPhone));
    // Clamped so tablets never blow up font sizes
    expect(tablet, lessThanOrEqualTo(16.0 * 1.12 + 0.01));
  });

  testWidgets(
    'Electricity (NEPA) BankAura flow picks DisCo & Meter Type via bottom sheets and verifies meter',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({
        'dynovas_onboarding_seen': true,
        'dynovas_auth_logged_in': true,
        'dynovas_auth_email': 'tester@dynovasdata.com',
        'dynovas_auth_full_name': 'Dynovas Tester',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_mockApiClient()),
            biometricAuthServiceProvider.overrideWithValue(
              _FakeBiometricService(),
            ),
          ],
          child: const DynovasDataApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Navigate to Pay Electricity from Home grid
      final electricityTile = find.text('Pay Electricity');
      await tester.ensureVisible(electricityTile);
      await tester.pumpAndSettle();
      await tester.tap(electricityTile);
      await tester.pumpAndSettle();
      expect(find.text('Pay Electricity (NEPA)'), findsOneWidget);

      // Select DisCo via BottomSheet (switch KEDCO -> IKEDC)
      await tester.tap(find.byKey(const Key('electricity_disco_picker')));
      await tester.pumpAndSettle();
      expect(find.text('Select Electricity DisCo'), findsOneWidget);
      await tester.tap(find.text('IKEDC — Ikeja Electric'));
      await tester.pumpAndSettle();
      expect(find.text('IKEDC — Ikeja Electric'), findsOneWidget);

      // Select Meter Type via BottomSheet (confirm Prepaid / Postpaid options)
      await tester.tap(find.byKey(const Key('electricity_meter_type_picker')));
      await tester.pumpAndSettle();
      expect(find.text('Select Meter Type'), findsOneWidget);
      await tester.tap(find.text('Postpaid Meter'));
      await tester.pumpAndSettle();
      expect(find.text('Postpaid Meter'), findsOneWidget);

      // Enter meter number & verify
      final meterField = find.byKey(const Key('electricity_meter_field'));
      await tester.ensureVisible(meterField);
      await tester.pumpAndSettle();
      await tester.enterText(meterField, '04192837465');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify IKEDC Meter'));
      await tester.pumpAndSettle();
      expect(find.text('Meter Verified'), findsOneWidget);

      // Fill customer phone & submit
      final phoneField = find.byKey(const Key('electricity_phone_field'));
      await tester.scrollUntilVisible(
        phoneField,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(phoneField, '08031234567');
      await tester.pumpAndSettle();

      final submitBtn = find.textContaining('Pay Electricity (₦');
      await tester.scrollUntilVisible(
        submitBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Enter Transaction PIN'), findsOneWidget);
      await _enterPin(tester, '1234');

      expect(find.text('Transaction Successful'), findsOneWidget);
      expect(find.text('Receipt'), findsOneWidget);
    },
  );

  testWidgets(
    'Exam PINs BankAura flow handles WAEC quantity, JAMB profile code, and generates preview PIN',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({
        'dynovas_onboarding_seen': true,
        'dynovas_auth_logged_in': true,
        'dynovas_auth_email': 'tester@dynovasdata.com',
        'dynovas_auth_full_name': 'Dynovas Tester',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_mockApiClient()),
            biometricAuthServiceProvider.overrideWithValue(
              _FakeBiometricService(),
            ),
          ],
          child: const DynovasDataApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Open Exam PINs from Home
      final examTile = find.text('Exam PINs');
      await tester.ensureVisible(examTile);
      await tester.pumpAndSettle();
      await tester.tap(examTile);
      await tester.pumpAndSettle();
      expect(find.text('Exam PINs & Tokens'), findsOneWidget);

      // Default WAEC does NOT show JAMB profile code field
      expect(find.byKey(const Key('jamb_profile_code_field')), findsNothing);

      // Switch to JAMB via BottomSheet -> Profile Code field appears
      await tester.tap(find.byKey(const Key('exam_body_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('JAMB e-PIN (UTME / DE)'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('jamb_profile_code_field')), findsOneWidget);

      // Enter JAMB profile code & verify + phone + submit
      await tester.enterText(
        find.byKey(const Key('jamb_profile_code_field')),
        '4928173645',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify Profile Code'));
      await tester.pumpAndSettle();
      expect(find.text('Profile Verified'), findsOneWidget);

      final phoneField = find.byKey(const Key('jamb_phone_field'));
      await tester.scrollUntilVisible(
        phoneField,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(phoneField, '08031234567');
      await tester.pumpAndSettle();

      final submitBtn = find.textContaining('Buy Exam PIN (');
      await tester.scrollUntilVisible(
        submitBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Enter Transaction PIN'), findsOneWidget);
      await _enterPin(tester, '1234');

      expect(find.text('Transaction Successful'), findsOneWidget);
      expect(find.textContaining('EXAM e-PIN'), findsOneWidget);
    },
  );

  testWidgets(
    'Fund Wallet supports Virtual Bank & Gateway bottom sheets and credits balance',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({
        'dynovas_onboarding_seen': true,
        'dynovas_auth_logged_in': true,
        'dynovas_auth_email': 'tester@dynovasdata.com',
        'dynovas_auth_full_name': 'Dynovas Tester',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_mockApiClient()),
            biometricAuthServiceProvider.overrideWithValue(
              _FakeBiometricService(),
            ),
          ],
          child: const DynovasDataApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Open Fund Wallet from Home
      await tester.tap(find.text('Fund Wallet'));
      await tester.pumpAndSettle();
      expect(find.text('Available Wallet Balance'), findsOneWidget);
      expect(find.text('₦12,500'), findsOneWidget);

      // Switch Virtual Bank via BottomSheet (Moniepoint -> Wema Bank)
      await tester.tap(find.byKey(const Key('virtual_bank_picker')));
      await tester.pumpAndSettle();
      expect(find.text('Select Virtual Bank'), findsOneWidget);
      await tester.tap(find.text('Wema Bank'));
      await tester.pumpAndSettle();
      expect(find.text('7821 049 365'), findsOneWidget);

      // Switch to Card / Online tab & pick Paystack via BottomSheet
      await tester.tap(find.byKey(const Key('funding_tab_online')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('funding_gateway_picker')));
      await tester.pumpAndSettle();
      expect(find.text('Select Payment Gateway'), findsOneWidget);
      await tester.tap(find.text('Paystack Card / USSD'));
      await tester.pumpAndSettle();

      // Submit default ₦5,000 preview deposit -> balance becomes ₦17,500
      final submitBtn = find.byKey(const Key('submit_online_funding_btn'));
      await tester.scrollUntilVisible(
        submitBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Wallet Funded'), findsOneWidget);
      expect(find.text('₦17,500'), findsOneWidget);
    },
  );

  testWidgets(
    'Auth flow supports Sign Up, Sign Out, and Fingerprint / Face ID login',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeBiometrics = _FakeBiometricService(shouldSucceed: true);
      SharedPreferences.setMockInitialValues({'dynovas_onboarding_seen': true});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_mockApiClient()),
            biometricAuthServiceProvider.overrideWithValue(fakeBiometrics),
            pushNotificationServiceProvider.overrideWithValue(
              _FakePushNotificationService(),
            ),
          ],
          child: const DynovasDataApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Lands on Login screen
      expect(find.text('Sign In to Dynovas Data'), findsOneWidget);

      // Navigate to Sign Up
      final signupNavBtn = find.byKey(const Key('go_to_signup_btn'));
      await tester.scrollUntilVisible(
        signupNavBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(signupNavBtn);
      await tester.pumpAndSettle();
      expect(find.text('Join Dynovas Data'), findsOneWidget);

      // Sign Up no longer shows Transaction PIN or Biometric toggles
      expect(find.byKey(const Key('signup_pin_field')), findsNothing);
      expect(find.byKey(const Key('signup_biometric_switch')), findsNothing);

      // Fill clean registration form
      await tester.enterText(
        find.byKey(const Key('signup_fullname_field')),
        'Anas Sadiq',
      );
      await tester.enterText(
        find.byKey(const Key('signup_username_field')),
        'anas_dynovas',
      );
      await tester.enterText(
        find.byKey(const Key('signup_email_field')),
        'anas@dynovasdata.com',
      );
      await tester.enterText(
        find.byKey(const Key('signup_phone_field')),
        '08031234567',
      );
      await tester.enterText(
        find.byKey(const Key('signup_password_field')),
        'secret123',
      );
      await tester.enterText(
        find.byKey(const Key('signup_confirm_password_field')),
        'secret123',
      );

      final signupSubmit = find.byKey(const Key('signup_submit_btn'));
      await tester.scrollUntilVisible(
        signupSubmit,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(signupSubmit);
      await tester.pumpAndSettle();

      // First-login security setup popup dialog appears on Home
      expect(
        find.byKey(const Key('first_login_security_dialog')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('first_login_pin_field')),
        '2468',
      );
      await tester.enterText(
        find.byKey(const Key('first_login_confirm_pin_field')),
        '2468',
      );
      await tester.tap(find.byKey(const Key('first_login_setup_submit_btn')));
      await tester.pumpAndSettle();

      // Signed in -> Home visible and security setup completed
      expect(find.text('Transaction Balance'), findsOneWidget);

      // Open Settings tab -> check User Profile & Security, then Log out via bottom sheet
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('User Profile'), findsOneWidget);
      expect(find.text('Delete Account'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings_user_profile_row')));
      await tester.pumpAndSettle();
      expect(find.text('Anas Sadiq'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('settings_security_row')));
      await tester.pumpAndSettle();
      expect(find.text('Reset Pin'), findsOneWidget);
      expect(find.text('2-Factor authentication'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      final signOutTile = find.byKey(const Key('profile_auth_action_tile'));
      await tester.scrollUntilVisible(
        signOutTile,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(signOutTile);
      await tester.pumpAndSettle();

      // Confirm Logout inside the new Account Logout bottom sheet
      expect(find.text('Account Logout'), findsOneWidget);
      await tester.tap(find.byKey(const Key('logout_confirm_btn')));
      await tester.pumpAndSettle();

      // Back on Login screen with personalized greeting + biometric sign-in ready
      expect(find.text('Welcome back, Anas'), findsOneWidget);

      final biometricBtn = find.byKey(const Key('login_biometric_btn'));
      await tester.scrollUntilVisible(
        biometricBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(biometricBtn);
      await tester.pumpAndSettle();

      // Auth call #1 happened during Sign Up (OS permission check), #2 during Biometric Login
      expect(fakeBiometrics.authCalls, equals(2));
      expect(find.text('Transaction Balance'), findsOneWidget);
    },
  );

  testWidgets(
    'Biometric for Transactions authorizes purchases directly instead of Transaction PIN',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeBiometrics = _FakeBiometricService(shouldSucceed: true);
      SharedPreferences.setMockInitialValues({
        'dynovas_onboarding_seen': true,
        'dynovas_auth_logged_in': true,
        'dynovas_auth_email': 'tester@dynovasdata.com',
        'dynovas_auth_full_name': 'Dynovas Tester',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_mockApiClient()),
            biometricAuthServiceProvider.overrideWithValue(fakeBiometrics),
            pushNotificationServiceProvider.overrideWithValue(
              _FakePushNotificationService(),
            ),
          ],
          child: const DynovasDataApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Enable Fingerprint / Face ID for Transactions inside Settings -> Security
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings_security_row')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('security_biometric_tx_switch')));
      await tester.pumpAndSettle();
      expect(fakeBiometrics.authCalls, equals(1));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Go back to Home -> Buy Data -> submit authorizes via Biometric directly (no PIN keypad)
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buy Data'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('buy_data_phone_field')),
        '08031234567',
      );
      await tester.pumpAndSettle();

      final submitBtn = find.textContaining('Buy Data (');
      await tester.scrollUntilVisible(
        submitBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Biometric prompted directly & PIN keypad was skipped
      expect(fakeBiometrics.authCalls, equals(2));
      expect(find.text('Enter Transaction PIN'), findsNothing);
      expect(find.text('Transaction Successful'), findsOneWidget);
    },
  );

  testWidgets(
    'Push notification payloads route directly to Data screen and Transaction receipts',
    (WidgetTester tester) async {
      // Unit verify route payload parsing for backend/FCM payloads
      expect(
        NotificationRouteTarget.fromPayload('data')?.toUriString(),
        equals('/buy-data'),
      );
      expect(
        NotificationRouteTarget.fromPayload(
          '{"route":"cable","provider":"DStv"}',
        )?.toUriString(),
        equals('/cable-tv?provider=DStv'),
      );
      expect(
        NotificationRouteTarget.fromPayload(
          '{"route":"/transactions","txId":"tx_001"}',
        )?.toUriString(),
        equals('/transactions?txId=tx_001'),
      );

      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakePush = _FakePushNotificationService();
      SharedPreferences.setMockInitialValues({
        'dynovas_onboarding_seen': true,
        'dynovas_auth_logged_in': true,
        'dynovas_auth_email': 'tester@dynovasdata.com',
        'dynovas_auth_full_name': 'Dynovas Tester',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_mockApiClient()),
            biometricAuthServiceProvider.overrideWithValue(
              _FakeBiometricService(),
            ),
            pushNotificationServiceProvider.overrideWithValue(fakePush),
          ],
          child: const DynovasDataApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Open Notifications inbox from Home bell and tap Buy Data promo item
      await tester.tap(find.byKey(const Key('home_notifications_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Notifications'), findsOneWidget);

      await tester.tap(find.byKey(const Key('notif_item_notif_002')));
      await tester.pumpAndSettle();
      expect(find.text('Buy Mobile Data'), findsOneWidget);

      // Simulate tapping an OS push notification for a Transaction Receipt
      fakePush.simulateUserTap('{"route":"/transactions","txId":"tx_001"}');
      await tester.pumpAndSettle();
      expect(find.text('Customer Delivery Receipt'), findsOneWidget);
      expect(find.text('DYN-20261220-001'), findsOneWidget);
    },
  );

  test('Live API JSON mappers parse AuthUser and DemoTransaction cleanly', () {
    final user = AuthUser.fromApiJson({
      'id': '6b2a645816ca081d8ab787a6',
      'fullName': 'Muhammad Sani Yusif',
      'username': 'alhajine20',
      'email': 'alhajine20@gmail.com',
      'phone': '09018980920',
      'referralCode': 'DYN-ALHAC8KT',
      'virtualAccounts': [
        {
          'id': 'va_moniepoint',
          'bankName': 'Moniepoint MFB',
          'shortCode': 'MNP',
          'accountNumber': '8048624818',
          'accountName': 'Dynovas / Muhammad Sani Yusif',
          'feeNote': '₦50 flat settlement fee',
        },
      ],
    });
    expect(user.firstName, equals('Muhammad'));
    expect(user.referralCode, equals('DYN-ALHAC8KT'));
    expect(user.virtualAccounts.length, equals(1));
    expect(user.virtualAccounts.first.accountNumber, equals('8048624818'));

    final tx = DemoTransaction.fromApiJson({
      'id': 'tx_live_1',
      'title': 'KEDCO Prepaid Electricity',
      'recipient': 'Meter 45012398761',
      'provider': 'KEDCO',
      'amountNgn': 2000,
      'category': 'electricity',
      'status': 'Successful',
      'reference': 'DYN-ELECTRICITY-20261222-ABCD1234',
      'timestamp': '2026-12-22T12:00:00.000Z',
      'meta': {'token': '1234-5678-9012-3456-7890'},
    });
    expect(tx.category, equals(TransactionCategory.electricity));
    expect(tx.amountNgn, equals(2000));
    expect(tx.meta['token'], equals('1234-5678-9012-3456-7890'));
  });

  testWidgets(
    'Minimizing the app locks session and requires Fingerprint / Face ID or Password on return',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeBiometrics = _FakeBiometricService(shouldSucceed: true);
      SharedPreferences.setMockInitialValues({
        'dynovas_onboarding_seen': true,
        'dynovas_auth_logged_in': true,
        'dynovas_auth_biometric_enabled': true,
        'dynovas_auth_email': 'muhammad@dynovasdata.com',
        'dynovas_auth_full_name': 'Muhammad Sani',
      });

      var fakeNow = DateTime(2026, 12, 26, 10, 0, 0);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_mockApiClient()),
            biometricAuthServiceProvider.overrideWithValue(fakeBiometrics),
            pushNotificationServiceProvider.overrideWithValue(
              _FakePushNotificationService(),
            ),
          ],
          child: DynovasDataApp(nowProvider: () => fakeNow),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Authenticated on Home
      expect(find.text('Transaction Balance'), findsOneWidget);

      // 0. Transient inactive focus loss (e.g. Android screenshot / share sheet)
      //    MUST NOT show the lock privacy curtain or lock the screen!
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
      expect(find.text('Transaction Balance'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // 1. Short switch away (e.g. 2 minutes copying a phone number from WhatsApp)
      //    MUST keep the session unlocked!
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      fakeNow = fakeNow.add(const Duration(minutes: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Transaction Balance'), findsOneWidget);

      // 2. Staying away for >= 5 minutes MUST lock the session!
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      fakeNow = fakeNow.add(const Duration(minutes: 5, seconds: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // Session is locked on Login screen requiring Biometric or Password
      expect(find.text('Welcome back, Muhammad'), findsOneWidget);
      expect(
        find.textContaining('Session locked for your security'),
        findsOneWidget,
      );
      expect(find.text('Transaction Balance'), findsNothing);

      // Unlock cleanly with Fingerprint / Face ID
      final biometricBtn = find.byKey(const Key('login_biometric_btn'));
      await tester.scrollUntilVisible(
        biometricBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(biometricBtn);
      await tester.pumpAndSettle();

      expect(fakeBiometrics.authCalls, equals(1));
      expect(find.text('Transaction Balance'), findsOneWidget);
    },
  );
}
