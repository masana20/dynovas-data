/// Central API & environment configuration for Dynovas Data.
///
/// While the production domain and backend are being provisioned, [kUseMockData]
/// defaults to `true` so the entire app runs cleanly offline with zero network errors.
class ApiConfig {
  ApiConfig._();

  /// Toggle to run against local preview mock data while backend/domain is pending.
  static const bool kUseMockData = bool.fromEnvironment(
    'USE_MOCK_DATA',
    defaultValue: true,
  );

  /// Placeholder production API base URL (overrideable via --dart-define=API_BASE_URL=...).
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.dynovasdata.com/api/v1',
  );

  /// Public website / legal host placeholder.
  static const String appPublicUrl = String.fromEnvironment(
    'APP_PUBLIC_URL',
    defaultValue: 'https://dynovasdata.com',
  );

  /// Support contact email.
  static const String supportEmail = 'support@dynovasdata.com';

  /// Company legal name.
  static const String companyName = 'Dynovas Integrated Limited';

  /// SharedPreferences keys.
  static const String onboardingSeenKey = 'dynovas_onboarding_seen';
  static const String balanceHiddenKey = 'dynovas_balance_hidden';

  /// Standard demo confirmation banner message.
  static const String demoBannerMessage =
      'Live transactions activate once server connection is enabled.';
}
