/// Central API & environment configuration for Dynovas Data.
///
/// Connects to the live hardened preview backend at
/// `https://dynovas.masanatel.com/api/v1` by default (overrideable via
/// `--dart-define=API_BASE_URL=https://api.dynovasdata.com/api/v1` once your
/// custom domain is live, or `--dart-define=USE_MOCK_DATA=true` for offline tests).
class ApiConfig {
  ApiConfig._();

  /// Set `--dart-define=USE_MOCK_DATA=true` to force local offline preview data.
  static const bool kUseMockData = bool.fromEnvironment(
    'USE_MOCK_DATA',
    defaultValue: false,
  );

  /// Live Dynovas Data API base URL (overrideable via --dart-define=API_BASE_URL=...).
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://dynovas.masanatel.com/api/v1',
  );

  /// Public website / legal host.
  static const String appPublicUrl = String.fromEnvironment(
    'APP_PUBLIC_URL',
    defaultValue: 'https://dynovas.masanatel.com',
  );

  /// Support contact email.
  static const String supportEmail = 'support@dynovasdata.com';

  /// Company legal name.
  static const String companyName = 'Dynovas Integrated Limited';

  /// SharedPreferences keys.
  static const String onboardingSeenKey = 'dynovas_onboarding_seen';
  static const String balanceHiddenKey = 'dynovas_balance_hidden';

  /// Standard sandbox confirmation banner message.
  static const String demoBannerMessage =
      'Connected to Dynovas Sandbox API — live telecom vending activates once production VTU keys are enabled.';
}
