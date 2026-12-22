import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/biometric_auth_service.dart';

class AuthUser {
  const AuthUser({
    required this.fullName,
    required this.username,
    required this.email,
    required this.phone,
  });

  final String fullName;
  final String username;
  final String email;
  final String phone;

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return username;
    return trimmed.split(RegExp(r'\s+')).first;
  }
}

class AuthState {
  const AuthState({
    required this.initialized,
    required this.isAuthenticated,
    required this.biometricEnabled,
    required this.biometricForTransactions,
    required this.twoFactorEnabled,
    required this.biometricAvailability,
    required this.transactionPin,
    required this.hasCustomPin,
    this.user,
    this.savedUser,
  });

  static const defaultPreviewPin = '1234';

  static const initial = AuthState(
    initialized: false,
    isAuthenticated: false,
    biometricEnabled: false,
    biometricForTransactions: false,
    twoFactorEnabled: false,
    biometricAvailability: BiometricAvailability.unavailable,
    transactionPin: defaultPreviewPin,
    hasCustomPin: false,
  );

  final bool initialized;
  final bool isAuthenticated;
  final bool biometricEnabled;
  final bool biometricForTransactions;
  final bool twoFactorEnabled;
  final BiometricAvailability biometricAvailability;
  final String transactionPin;
  final bool hasCustomPin;
  final AuthUser? user;
  final AuthUser? savedUser;

  bool get canUseBiometricLogin => biometricEnabled && savedUser != null;

  AuthState copyWith({
    bool? initialized,
    bool? isAuthenticated,
    bool? biometricEnabled,
    bool? biometricForTransactions,
    bool? twoFactorEnabled,
    BiometricAvailability? biometricAvailability,
    String? transactionPin,
    bool? hasCustomPin,
    AuthUser? user,
    bool clearUser = false,
    AuthUser? savedUser,
    bool clearSavedUser = false,
  }) {
    return AuthState(
      initialized: initialized ?? this.initialized,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricForTransactions:
          biometricForTransactions ?? this.biometricForTransactions,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
      biometricAvailability:
          biometricAvailability ?? this.biometricAvailability,
      transactionPin: transactionPin ?? this.transactionPin,
      hasCustomPin: hasCustomPin ?? this.hasCustomPin,
      user: clearUser ? null : (user ?? this.user),
      savedUser: clearSavedUser ? null : (savedUser ?? this.savedUser),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._biometricService) : super(AuthState.initial);

  final BiometricAuthService _biometricService;

  static const _kLoggedIn = 'dynovas_auth_logged_in';
  static const _kBiometricEnabled = 'dynovas_auth_biometric_enabled';
  static const _kBiometricTx = 'dynovas_auth_biometric_tx';
  static const _kTwoFactorEnabled = 'dynovas_auth_2fa_enabled';
  static const _kTxPin = 'dynovas_auth_tx_pin';
  static const _kFullName = 'dynovas_auth_full_name';
  static const _kUsername = 'dynovas_auth_username';
  static const _kEmail = 'dynovas_auth_email';
  static const _kPhone = 'dynovas_auth_phone';

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final availability = await _biometricService.checkAvailability();

    final isLoggedIn = prefs.getBool(_kLoggedIn) ?? false;
    final biometricEnabled = prefs.getBool(_kBiometricEnabled) ?? false;
    final biometricForTransactions = prefs.getBool(_kBiometricTx) ?? false;
    final twoFactorEnabled = prefs.getBool(_kTwoFactorEnabled) ?? false;
    final storedPin = prefs.getString(_kTxPin);
    final hasCustomPin = storedPin != null && storedPin.length == 4;

    final savedEmail = prefs.getString(_kEmail);
    final savedName = prefs.getString(_kFullName);
    final savedUsername = prefs.getString(_kUsername);
    final savedPhone = prefs.getString(_kPhone);

    AuthUser? savedUser;
    if (savedEmail != null && savedEmail.isNotEmpty) {
      savedUser = AuthUser(
        fullName: savedName ?? 'Dynovas User',
        username: savedUsername ?? savedEmail.split('@').first,
        email: savedEmail,
        phone: savedPhone ?? '',
      );
    }

    state = AuthState(
      initialized: true,
      isAuthenticated: isLoggedIn,
      biometricEnabled: biometricEnabled,
      biometricForTransactions: biometricForTransactions,
      twoFactorEnabled: twoFactorEnabled,
      biometricAvailability: availability,
      transactionPin: hasCustomPin ? storedPin : AuthState.defaultPreviewPin,
      hasCustomPin: hasCustomPin,
      user: isLoggedIn ? savedUser : null,
      savedUser: savedUser,
    );
  }

  Future<void> refreshBiometricAvailability() async {
    final availability = await _biometricService.checkAvailability();
    state = state.copyWith(biometricAvailability: availability);
  }

  Future<bool> signUp({
    required String fullName,
    required String username,
    required String email,
    required String phone,
    required String password,
    required bool enableBiometric,
  }) async {
    var grantedBiometric = false;
    var availability = state.biometricAvailability;

    // Always talk to the OS system prompt before enabling biometrics on Sign Up
    if (enableBiometric) {
      final bioResult = await _biometricService.authenticate(
        reason:
            'Allow ${availability.primaryLabel} to enable quick biometric sign-in for Dynovas Data',
      );
      grantedBiometric = bioResult.success;
      if (grantedBiometric) {
        availability = await _biometricService.checkAvailability();
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final user = AuthUser(
      fullName: fullName.trim(),
      username: username.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
    );

    await prefs.setBool(_kLoggedIn, true);
    await prefs.setBool(_kBiometricEnabled, grantedBiometric);
    await prefs.setString(_kFullName, user.fullName);
    await prefs.setString(_kUsername, user.username);
    await prefs.setString(_kEmail, user.email);
    await prefs.setString(_kPhone, user.phone);

    state = state.copyWith(
      initialized: true,
      isAuthenticated: true,
      biometricEnabled: grantedBiometric,
      biometricAvailability: availability,
      user: user,
      savedUser: user,
    );
    return grantedBiometric;
  }

  Future<void> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleaned = identifier.trim();

    final existing = state.savedUser;
    final user =
        (existing != null &&
            (existing.email.toLowerCase() == cleaned.toLowerCase() ||
                existing.username.toLowerCase() == cleaned.toLowerCase() ||
                existing.phone == cleaned))
        ? existing
        : AuthUser(
            fullName: cleaned.contains('@')
                ? cleaned.split('@').first
                : cleaned,
            username: cleaned.contains('@')
                ? cleaned.split('@').first
                : cleaned,
            email: cleaned.contains('@')
                ? cleaned.toLowerCase()
                : '$cleaned@dynovasdata.com',
            phone: RegExp(r'^[0-9+]+$').hasMatch(cleaned) ? cleaned : '',
          );

    await prefs.setBool(_kLoggedIn, true);
    await prefs.setString(_kFullName, user.fullName);
    await prefs.setString(_kUsername, user.username);
    await prefs.setString(_kEmail, user.email);
    await prefs.setString(_kPhone, user.phone);

    state = state.copyWith(
      initialized: true,
      isAuthenticated: true,
      user: user,
      savedUser: user,
    );
  }

  Future<BiometricAuthResult> loginWithBiometrics() async {
    if (!state.biometricEnabled || state.savedUser == null) {
      return const BiometricAuthResult(
        success: false,
        message:
            'Sign in with your password first and enable Fingerprint / Face ID in Profile or Sign Up.',
      );
    }

    final result = await _biometricService.authenticate(
      reason:
          'Authenticate with ${state.biometricAvailability.primaryLabel} to sign in to Dynovas Data',
    );

    if (!result.success) {
      return result;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLoggedIn, true);

    state = state.copyWith(isAuthenticated: true, user: state.savedUser);
    return const BiometricAuthResult(success: true);
  }

  Future<BiometricAuthResult> setBiometricEnabled(bool enable) async {
    var availability = state.biometricAvailability;
    if (enable) {
      // Always invoke OS Face ID / Touch ID / Fingerprint prompt so the system
      // grants permission and verifies the user before enabling the toggle.
      final result = await _biometricService.authenticate(
        reason:
            'Confirm ${availability.primaryLabel} to enable quick biometric sign-in for Dynovas Data',
      );
      if (!result.success) {
        return result;
      }
      availability = await _biometricService.checkAvailability();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricEnabled, enable);
    state = state.copyWith(
      biometricEnabled: enable,
      biometricAvailability: availability,
    );
    return BiometricAuthResult(
      success: true,
      message: enable
          ? '${availability.primaryLabel} login enabled.'
          : 'Biometric login disabled.',
    );
  }

  bool verifyTransactionPin(String enteredPin) {
    return enteredPin == state.transactionPin;
  }

  Future<void> updateTransactionPin(String newPin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTxPin, newPin);
    state = state.copyWith(transactionPin: newPin, hasCustomPin: true);
  }

  Future<BiometricAuthResult> setBiometricForTransactions(bool enable) async {
    var availability = state.biometricAvailability;
    if (enable) {
      // Always invoke OS Face ID / Touch ID / Fingerprint prompt to confirm
      // system access before enabling biometric transaction authorization.
      final result = await _biometricService.authenticate(
        reason:
            'Confirm ${availability.primaryLabel} to authorize Dynovas Data transactions instead of PIN',
      );
      if (!result.success) {
        return result;
      }
      availability = await _biometricService.checkAvailability();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricTx, enable);
    state = state.copyWith(
      biometricForTransactions: enable,
      biometricAvailability: availability,
    );
    return BiometricAuthResult(
      success: true,
      message: enable
          ? '${availability.primaryLabel} enabled for transactions (skips PIN).'
          : 'Transaction PIN restored as default.',
    );
  }

  Future<BiometricAuthResult> authorizeTransactionWithBiometrics({
    required String summary,
  }) async {
    if (!state.biometricForTransactions && !state.biometricEnabled) {
      return const BiometricAuthResult(
        success: false,
        message: 'Enable Fingerprint / Face ID in Settings → Security first.',
      );
    }
    return _biometricService.authenticate(
      reason:
          'Confirm $summary with ${state.biometricAvailability.primaryLabel}',
    );
  }

  Future<void> setTwoFactorEnabled(bool enable) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kTwoFactorEnabled, enable);
    state = state.copyWith(twoFactorEnabled: enable);
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLoggedIn, false);
    state = state.copyWith(isAuthenticated: false, clearUser: true);
  }

  Future<void> deleteAccount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLoggedIn);
    await prefs.remove(_kBiometricEnabled);
    await prefs.remove(_kBiometricTx);
    await prefs.remove(_kTwoFactorEnabled);
    await prefs.remove(_kTxPin);
    await prefs.remove(_kFullName);
    await prefs.remove(_kUsername);
    await prefs.remove(_kEmail);
    await prefs.remove(_kPhone);
    state = state.copyWith(
      isAuthenticated: false,
      biometricEnabled: false,
      biometricForTransactions: false,
      twoFactorEnabled: false,
      transactionPin: AuthState.defaultPreviewPin,
      hasCustomPin: false,
      clearUser: true,
      clearSavedUser: true,
    );
  }
}

final biometricAuthServiceProvider = Provider<BiometricAuthService>(
  (ref) => BiometricAuthService(),
);

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(biometricAuthServiceProvider));
});
