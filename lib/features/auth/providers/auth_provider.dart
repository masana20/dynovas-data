import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_client.dart';
import '../services/biometric_auth_service.dart';

class AuthUser {
  const AuthUser({
    required this.fullName,
    required this.username,
    required this.email,
    required this.phone,
    this.id,
    this.referralCode,
    this.virtualAccounts = const [],
    this.kycStatus = 'none',
    this.kycIdType,
    this.kycIdLast4,
  });

  final String? id;
  final String fullName;
  final String username;
  final String email;
  final String phone;
  final String? referralCode;
  final List<VirtualBankAccount> virtualAccounts;
  final String kycStatus;
  final String? kycIdType;
  final String? kycIdLast4;

  bool get isKycVerified => kycStatus.toLowerCase() == 'verified';

  AuthUser copyWith({
    String? id,
    String? fullName,
    String? username,
    String? email,
    String? phone,
    String? referralCode,
    List<VirtualBankAccount>? virtualAccounts,
    String? kycStatus,
    String? kycIdType,
    String? kycIdLast4,
  }) {
    return AuthUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      referralCode: referralCode ?? this.referralCode,
      virtualAccounts: virtualAccounts ?? this.virtualAccounts,
      kycStatus: kycStatus ?? this.kycStatus,
      kycIdType: kycIdType ?? this.kycIdType,
      kycIdLast4: kycIdLast4 ?? this.kycIdLast4,
    );
  }

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return username;
    return trimmed.split(RegExp(r'\s+')).first;
  }

  static Color _bankAccent(String shortCode) {
    switch (shortCode.toUpperCase()) {
      case 'MNP':
        return const Color(0xFF1D4ED8);
      case 'WEMA':
        return const Color(0xFF7E22CE);
      case 'PALM':
        return const Color(0xFF6D28D9);
      case 'STR':
        return const Color(0xFFB91C1C);
      default:
        return const Color(0xFF8C410E);
    }
  }

  factory AuthUser.fromApiJson(Map<String, dynamic> json) {
    final rawVAs = json['virtualAccounts'];
    final accounts = <VirtualBankAccount>[];
    if (rawVAs is List) {
      for (final item in rawVAs) {
        if (item is Map<String, dynamic>) {
          final shortCode = (item['shortCode'] ?? 'BNK').toString();
          accounts.add(
            VirtualBankAccount(
              id: (item['id'] ?? shortCode).toString(),
              bankName: (item['bankName'] ?? 'Bank').toString(),
              shortCode: shortCode,
              accountNumber: (item['accountNumber'] ?? '').toString(),
              accountName: (item['accountName'] ?? 'Dynovas Data').toString(),
              feeNote: (item['feeNote'] ?? 'Instant auto-credit').toString(),
              accentColor: _bankAccent(shortCode),
              badge: item['badge']?.toString(),
            ),
          );
        }
      }
    }

    return AuthUser(
      id: json['id']?.toString(),
      fullName: (json['fullName'] ?? 'Dynovas User').toString(),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      referralCode: json['referralCode']?.toString(),
      virtualAccounts: accounts,
      kycStatus: (json['kycStatus'] ?? 'none').toString(),
      kycIdType: json['kycIdType']?.toString(),
      kycIdLast4: json['kycIdLast4']?.toString(),
    );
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
    this.sessionLocked = false,
    this.needsFirstLoginSecuritySetup = false,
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
    sessionLocked: false,
    needsFirstLoginSecuritySetup: false,
  );

  final bool initialized;
  final bool isAuthenticated;
  final bool biometricEnabled;
  final bool biometricForTransactions;
  final bool twoFactorEnabled;
  final BiometricAvailability biometricAvailability;
  final String transactionPin;
  final bool hasCustomPin;
  final bool sessionLocked;
  final bool needsFirstLoginSecuritySetup;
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
    bool? sessionLocked,
    bool? needsFirstLoginSecuritySetup,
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
      sessionLocked: sessionLocked ?? this.sessionLocked,
      needsFirstLoginSecuritySetup:
          needsFirstLoginSecuritySetup ?? this.needsFirstLoginSecuritySetup,
      user: clearUser ? null : (user ?? this.user),
      savedUser: clearSavedUser ? null : (savedUser ?? this.savedUser),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._biometricService, this._api) : super(AuthState.initial);

  final BiometricAuthService _biometricService;
  final ApiClient _api;

  // Short-lived in-memory password kept only for the immediate first-login
  // security setup dialog (never persisted to disk, cleared on lock/logout).
  String? _sessionStepUpPassword;

  static const _kLoggedIn = 'dynovas_auth_logged_in';
  static const _kBiometricEnabled = 'dynovas_auth_biometric_enabled';
  static const _kBiometricTx = 'dynovas_auth_biometric_tx';
  static const _kTwoFactorEnabled = 'dynovas_auth_2fa_enabled';
  static const _kTxPin = 'dynovas_auth_tx_pin';
  static const _kFullName = 'dynovas_auth_full_name';
  static const _kUsername = 'dynovas_auth_username';
  static const _kEmail = 'dynovas_auth_email';
  static const _kPhone = 'dynovas_auth_phone';

  String _firstLoginSetupKey(String email) =>
      'dynovas_first_login_setup_${email.trim().toLowerCase()}';

  bool get isLiveApi => !_api.useMockMode;

  Future<void> _persistUserPrefs(
    SharedPreferences prefs,
    AuthUser user, {
    required bool loggedIn,
    bool? biometricEnabled,
    bool? biometricTx,
    bool? twoFactorEnabled,
  }) async {
    await prefs.setBool(_kLoggedIn, loggedIn);
    await prefs.setString(_kFullName, user.fullName);
    await prefs.setString(_kUsername, user.username);
    await prefs.setString(_kEmail, user.email);
    await prefs.setString(_kPhone, user.phone);
    if (biometricEnabled != null) {
      await prefs.setBool(_kBiometricEnabled, biometricEnabled);
    }
    if (biometricTx != null) {
      await prefs.setBool(_kBiometricTx, biometricTx);
    }
    if (twoFactorEnabled != null) {
      await prefs.setBool(_kTwoFactorEnabled, twoFactorEnabled);
    }
  }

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

    // Bank-grade cold-start lock (live app): whenever the app is reopened after
    // being cleared from RAM, always require Fingerprint / Face ID or Password
    // before accessing the wallet. Keep savedUser & hardware biometric token so
    // one-tap Face ID / Fingerprint unlock works immediately.
    if (isLiveApi) {
      await _api.tokenStorage.clearSessionTokens();
      await prefs.setBool(_kLoggedIn, false);
      state = AuthState(
        initialized: true,
        isAuthenticated: false,
        biometricEnabled: biometricEnabled,
        biometricForTransactions: biometricForTransactions,
        twoFactorEnabled: twoFactorEnabled,
        biometricAvailability: availability,
        transactionPin: hasCustomPin ? storedPin : AuthState.defaultPreviewPin,
        hasCustomPin: hasCustomPin,
        sessionLocked: savedUser != null,
        user: null,
        savedUser: savedUser,
      );
      return;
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
    String? transactionPin,
    String? referralCode,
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

    if (isLiveApi) {
      final res = await _api.post(
        '/auth/register',
        auth: false,
        body: {
          'fullName': fullName.trim(),
          'username': username.trim(),
          'email': email.trim().toLowerCase(),
          'phone': phone.trim(),
          'password': password,
          'enableBiometric': grantedBiometric,
          if (transactionPin != null && transactionPin.length == 4)
            'transactionPin': transactionPin,
          if (referralCode != null && referralCode.trim().isNotEmpty)
            'referralCode': referralCode.trim(),
        },
      );
      final data = res['data'] as Map<String, dynamic>;
      final accessToken = data['accessToken']?.toString() ?? '';
      final refreshToken = data['refreshToken']?.toString() ?? '';
      final bioToken = data['biometricToken']?.toString();
      final userJson = data['user'] as Map<String, dynamic>;
      final liveUser = AuthUser.fromApiJson(userJson);

      await _api.tokenStorage.saveSessionTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      if (bioToken != null && bioToken.isNotEmpty) {
        await _api.tokenStorage.saveBiometricToken(bioToken);
      }

      await _persistUserPrefs(
        prefs,
        liveUser,
        loggedIn: true,
        biometricEnabled: grantedBiometric,
        biometricTx: false,
        twoFactorEnabled: false,
      );

      _sessionStepUpPassword = password;
      final hasPin = userJson['hasCustomPin'] == true;
      state = state.copyWith(
        initialized: true,
        isAuthenticated: true,
        biometricEnabled: grantedBiometric,
        biometricForTransactions: false,
        twoFactorEnabled: false,
        hasCustomPin: hasPin,
        needsFirstLoginSecuritySetup: true,
        biometricAvailability: availability,
        user: liveUser,
        savedUser: liveUser,
      );
      return grantedBiometric;
    }

    final user = AuthUser(
      fullName: fullName.trim(),
      username: username.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
    );

    await _persistUserPrefs(
      prefs,
      user,
      loggedIn: true,
      biometricEnabled: grantedBiometric,
    );

    _sessionStepUpPassword = password;
    state = state.copyWith(
      initialized: true,
      isAuthenticated: true,
      biometricEnabled: grantedBiometric,
      needsFirstLoginSecuritySetup: true,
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

    if (isLiveApi) {
      final res = await _api.post(
        '/auth/login',
        auth: false,
        body: {'identifier': cleaned, 'password': password},
      );
      final data = res['data'] as Map<String, dynamic>;
      final accessToken = data['accessToken']?.toString() ?? '';
      final refreshToken = data['refreshToken']?.toString() ?? '';
      final userJson = data['user'] as Map<String, dynamic>;
      final liveUser = AuthUser.fromApiJson(userJson);

      await _api.tokenStorage.saveSessionTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      final bioLogin = userJson['biometricLoginEnabled'] == true;
      final bioTx = userJson['biometricForTransactions'] == true;
      final twoFa = userJson['twoFactorEnabled'] == true;
      final hasPin = userJson['hasCustomPin'] == true;

      await _persistUserPrefs(
        prefs,
        liveUser,
        loggedIn: true,
        biometricEnabled: bioLogin,
        biometricTx: bioTx,
        twoFactorEnabled: twoFa,
      );

      _sessionStepUpPassword = password;
      final setupDone =
          prefs.getBool(_firstLoginSetupKey(liveUser.email)) ?? false;
      final storedBioToken = await _api.tokenStorage.getBiometricToken();
      final needsBiometricOnDevice =
          !bioLogin || storedBioToken == null || storedBioToken.isEmpty;
      final shouldPromptSetup =
          !hasPin || (!setupDone && needsBiometricOnDevice);

      state = state.copyWith(
        initialized: true,
        isAuthenticated: true,
        biometricEnabled: bioLogin,
        biometricForTransactions: bioTx,
        twoFactorEnabled: twoFa,
        hasCustomPin: hasPin,
        sessionLocked: false,
        needsFirstLoginSecuritySetup: shouldPromptSetup,
        user: liveUser,
        savedUser: liveUser,
      );
      return;
    }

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

    await _persistUserPrefs(prefs, user, loggedIn: true);

    _sessionStepUpPassword = password;
    final setupDone = prefs.getBool(_firstLoginSetupKey(user.email)) ?? false;
    final shouldPromptSetup = !setupDone && !state.biometricEnabled;

    state = state.copyWith(
      initialized: true,
      isAuthenticated: true,
      sessionLocked: false,
      needsFirstLoginSecuritySetup: shouldPromptSetup,
      user: user,
      savedUser: user,
    );
  }

  Future<BiometricAuthResult> loginWithBiometrics({
    VoidCallback? onBiometricVerified,
  }) async {
    if (!state.biometricEnabled || state.savedUser == null) {
      return const BiometricAuthResult(
        success: false,
        message:
            'Sign in with your password first and enable Fingerprint / Face ID in Settings → Security.',
      );
    }

    final result = await _biometricService.authenticate(
      reason:
          'Authenticate with ${state.biometricAvailability.primaryLabel} to sign in to Dynovas Data',
    );

    if (!result.success) {
      return result;
    }

    onBiometricVerified?.call();

    final prefs = await SharedPreferences.getInstance();

    if (isLiveApi) {
      final bioToken = await _api.tokenStorage.getBiometricToken();
      if (bioToken == null || bioToken.isEmpty) {
        return const BiometricAuthResult(
          success: false,
          message:
              'Biometric device key missing. Sign in with password and re-enable biometrics in Security.',
        );
      }
      try {
        final res = await _api.post(
          '/auth/biometric/login',
          auth: false,
          body: {
            'identifier': state.savedUser!.email,
            'biometricToken': bioToken,
          },
        );
        final data = res['data'] as Map<String, dynamic>;
        final userJson = data['user'] as Map<String, dynamic>;
        final liveUser = AuthUser.fromApiJson(userJson);

        await _api.tokenStorage.saveSessionTokens(
          accessToken: data['accessToken']?.toString() ?? '',
          refreshToken: data['refreshToken']?.toString() ?? '',
        );

        await _persistUserPrefs(
          prefs,
          liveUser,
          loggedIn: true,
          biometricEnabled: userJson['biometricLoginEnabled'] == true,
          biometricTx: userJson['biometricForTransactions'] == true,
          twoFactorEnabled: userJson['twoFactorEnabled'] == true,
        );

        state = state.copyWith(
          isAuthenticated: true,
          sessionLocked: false,
          hasCustomPin: userJson['hasCustomPin'] == true,
          biometricEnabled: userJson['biometricLoginEnabled'] == true,
          biometricForTransactions:
              userJson['biometricForTransactions'] == true,
          twoFactorEnabled: userJson['twoFactorEnabled'] == true,
          user: liveUser,
          savedUser: liveUser,
        );
        return const BiometricAuthResult(success: true);
      } on ApiException catch (e) {
        return BiometricAuthResult(success: false, message: e.message);
      }
    }

    await prefs.setBool(_kLoggedIn, true);
    state = state.copyWith(
      isAuthenticated: true,
      sessionLocked: false,
      user: state.savedUser,
    );
    return const BiometricAuthResult(success: true);
  }

  Future<BiometricAuthResult> setBiometricEnabled(
    bool enable, {
    String? currentPassword,
  }) async {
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

    if (isLiveApi) {
      try {
        if (enable) {
          final res = await _api.post(
            '/auth/biometric/enable',
            body: {
              'currentPassword': currentPassword,
              'biometricLoginEnabled': true,
              'biometricForTransactions': state.biometricForTransactions,
            },
          );
          final bioToken =
              (res['data'] as Map<String, dynamic>)['biometricToken']
                  ?.toString();
          if (bioToken != null && bioToken.isNotEmpty) {
            await _api.tokenStorage.saveBiometricToken(bioToken);
          }
        } else {
          await _api.patch(
            '/users/me/security',
            body: {
              'currentPassword': currentPassword,
              'biometricLoginEnabled': false,
            },
          );
        }
      } on ApiException catch (e) {
        return BiometricAuthResult(success: false, message: e.message);
      }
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

  Future<void> updateTransactionPin(
    String newPin, {
    String? currentPin,
    String? currentPassword,
  }) async {
    if (isLiveApi) {
      await _api.patch(
        '/users/me/pin',
        body: {
          'newPin': newPin,
          if (currentPin != null && currentPin.length == 4)
            'currentPin': currentPin,
          if (currentPassword != null && currentPassword.isNotEmpty)
            'currentPassword': currentPassword,
        },
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTxPin, newPin);
    state = state.copyWith(transactionPin: newPin, hasCustomPin: true);
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (isLiveApi) {
      final res = await _api.patch(
        '/users/me/password',
        body: {'currentPassword': currentPassword, 'newPassword': newPassword},
      );
      final data = res['data'] as Map<String, dynamic>?;
      final access = data?['accessToken']?.toString();
      final refresh = data?['refreshToken']?.toString();
      if (access != null && refresh != null) {
        await _api.tokenStorage.saveSessionTokens(
          accessToken: access,
          refreshToken: refresh,
        );
      }
      state = state.copyWith(
        biometricEnabled: false,
        biometricForTransactions: false,
      );
    }
  }

  Future<BiometricAuthResult> setBiometricForTransactions(
    bool enable, {
    String? currentPassword,
  }) async {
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

    if (isLiveApi) {
      try {
        if (enable) {
          final res = await _api.post(
            '/auth/biometric/enable',
            body: {
              'currentPassword': currentPassword,
              'biometricLoginEnabled': state.biometricEnabled,
              'biometricForTransactions': true,
            },
          );
          final bioToken =
              (res['data'] as Map<String, dynamic>)['biometricToken']
                  ?.toString();
          if (bioToken != null && bioToken.isNotEmpty) {
            await _api.tokenStorage.saveBiometricToken(bioToken);
          }
        } else {
          await _api.patch(
            '/users/me/security',
            body: {
              'currentPassword': currentPassword,
              'biometricForTransactions': false,
            },
          );
        }
      } on ApiException catch (e) {
        return BiometricAuthResult(success: false, message: e.message);
      }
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

  Future<String?> getStoredBiometricToken() {
    return _api.tokenStorage.getBiometricToken();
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

  Future<void> setTwoFactorEnabled(
    bool enable, {
    String? currentPassword,
  }) async {
    if (isLiveApi) {
      await _api.patch(
        '/users/me/security',
        body: {'currentPassword': currentPassword, 'twoFactorEnabled': enable},
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kTwoFactorEnabled, enable);
    state = state.copyWith(twoFactorEnabled: enable);
  }

  Future<void> registerDeviceFcmToken(String fcmToken) async {
    if (!isLiveApi || !state.isAuthenticated || fcmToken.trim().length < 10) {
      return;
    }
    try {
      await _api.post('/users/me/fcm-token', body: {'token': fcmToken.trim()});
    } catch (_) {
      // Non-fatal: retried on next login/refresh
    }
  }

  /// Completes the first-login security popup dialog:
  /// 1. Sets the user's 4-digit Transaction PIN if not yet configured.
  /// 2. Optionally enables Fingerprint / Face ID for BOTH app unlock and
  ///    transaction approval after confirming via the native OS prompt.
  Future<BiometricAuthResult> completeFirstLoginSecuritySetup({
    required String pin,
    required bool enableBiometrics,
  }) async {
    final cleanedPin = pin.trim();
    final stepUpPassword = _sessionStepUpPassword;
    var availability = state.biometricAvailability;
    var bioEnabled = state.biometricEnabled;
    var bioTxEnabled = state.biometricForTransactions;

    // 1. Set custom Transaction PIN if not yet created
    if (!state.hasCustomPin) {
      await updateTransactionPin(cleanedPin, currentPassword: stepUpPassword);
    }

    // 2. Enable Fingerprint / Face ID for both login and transactions
    if (enableBiometrics) {
      final bioResult = await _biometricService.authenticate(
        reason:
            'Confirm ${availability.primaryLabel} to enable quick sign-in and transaction approval for Dynovas Data',
      );
      if (!bioResult.success) {
        return bioResult;
      }
      availability = await _biometricService.checkAvailability();

      if (isLiveApi) {
        final res = await _api.post(
          '/auth/biometric/enable',
          body: {
            'transactionPin': cleanedPin,
            if (stepUpPassword != null && stepUpPassword.isNotEmpty)
              'currentPassword': stepUpPassword,
            'biometricLoginEnabled': true,
            'biometricForTransactions': true,
          },
        );
        final bioToken = (res['data'] as Map<String, dynamic>)['biometricToken']
            ?.toString();
        if (bioToken != null && bioToken.isNotEmpty) {
          await _api.tokenStorage.saveBiometricToken(bioToken);
        }
      }
      bioEnabled = true;
      bioTxEnabled = true;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricEnabled, bioEnabled);
    await prefs.setBool(_kBiometricTx, bioTxEnabled);
    final email = state.user?.email ?? state.savedUser?.email;
    if (email != null && email.isNotEmpty) {
      await prefs.setBool(_firstLoginSetupKey(email), true);
    }

    _sessionStepUpPassword = null;
    state = state.copyWith(
      biometricEnabled: bioEnabled,
      biometricForTransactions: bioTxEnabled,
      biometricAvailability: availability,
      needsFirstLoginSecuritySetup: false,
    );

    return BiometricAuthResult(
      success: true,
      message: enableBiometrics
          ? 'Transaction PIN & ${availability.primaryLabel} enabled.'
          : 'Transaction PIN saved successfully.',
    );
  }

  Future<void> dismissFirstLoginSecuritySetup() async {
    final prefs = await SharedPreferences.getInstance();
    final email = state.user?.email ?? state.savedUser?.email;
    if (email != null && email.isNotEmpty) {
      await prefs.setBool(_firstLoginSetupKey(email), true);
    }
    _sessionStepUpPassword = null;
    state = state.copyWith(needsFirstLoginSecuritySetup: false);
  }

  /// Locks the active wallet session when the app is minimized/backgrounded.
  /// Clears session JWT tokens while keeping `savedUser` and the hardware
  /// biometric device token intact so Fingerprint / Face ID or Password unlock
  /// works immediately when the user returns.
  Future<void> lockSession() async {
    if (!state.isAuthenticated) return;
    if (_biometricService.shouldSuppressLifecycleLock) return;

    _sessionStepUpPassword = null;
    final currentUser = state.user ?? state.savedUser;
    state = state.copyWith(
      isAuthenticated: false,
      sessionLocked: true,
      needsFirstLoginSecuritySetup: false,
      clearUser: true,
      savedUser: currentUser,
    );

    if (isLiveApi) {
      await _api.tokenStorage.clearSessionTokens();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLoggedIn, false);
  }

  Future<({bool success, String message})> requestPasswordReset(
    String identifier,
  ) async {
    final cleaned = identifier.trim();
    if (cleaned.length < 3) {
      return (
        success: false,
        message: 'Enter your registered email, username, or phone number.',
      );
    }

    if (!isLiveApi) {
      return (
        success: true,
        message: 'Preview mode: use code 123456 to continue.',
      );
    }

    try {
      final res = await _api.post(
        '/auth/forgot-password',
        body: {'identifier': cleaned},
        auth: false,
      );
      return (
        success: true,
        message:
            (res['message'] ??
                    'If an account matches those details, a 6-digit reset code has been sent to your email.')
                .toString(),
      );
    } on ApiException catch (e) {
      return (success: false, message: e.message);
    } catch (_) {
      return (
        success: false,
        message: 'Unable to request a reset code right now. Please try again.',
      );
    }
  }

  Future<({bool success, String message})> verifyPasswordResetCode({
    required String identifier,
    required String code,
  }) async {
    final cleanedId = identifier.trim();
    final cleanedCode = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(cleanedCode)) {
      return (success: false, message: 'Enter the 6-digit verification code.');
    }

    if (!isLiveApi) {
      return (success: true, message: 'Verification code confirmed.');
    }

    try {
      final res = await _api.post(
        '/auth/verify-reset-code',
        body: {'identifier': cleanedId, 'code': cleanedCode},
        auth: false,
      );
      return (
        success: true,
        message: (res['message'] ?? 'Verification code confirmed.').toString(),
      );
    } on ApiException catch (e) {
      return (success: false, message: e.message);
    } catch (_) {
      return (
        success: false,
        message: 'Unable to verify the code right now. Please try again.',
      );
    }
  }

  Future<({bool success, String message})> confirmPasswordReset({
    required String identifier,
    required String code,
    required String newPassword,
  }) async {
    if (newPassword.length < 8) {
      return (
        success: false,
        message: 'New password must be at least 8 characters.',
      );
    }

    if (!isLiveApi) {
      return (
        success: true,
        message: 'Password reset successfully. Sign in with your new password.',
      );
    }

    try {
      final res = await _api.post(
        '/auth/reset-password',
        body: {
          'identifier': identifier.trim(),
          'code': code.trim(),
          'newPassword': newPassword,
        },
        auth: false,
      );

      // Server revokes biometric device tokens on password reset — mirror locally
      await _api.tokenStorage.clearAll();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kBiometricEnabled, false);
      await prefs.setBool(_kBiometricTx, false);
      await prefs.setBool(_kLoggedIn, false);
      state = state.copyWith(
        isAuthenticated: false,
        sessionLocked: false,
        biometricEnabled: false,
        biometricForTransactions: false,
        clearUser: true,
      );

      return (
        success: true,
        message:
            (res['message'] ??
                    'Password reset successfully. You can now sign in with your new password.')
                .toString(),
      );
    } on ApiException catch (e) {
      return (success: false, message: e.message);
    } catch (_) {
      return (
        success: false,
        message: 'Unable to reset password right now. Please try again.',
      );
    }
  }

  Future<({bool success, String message, int accountsCount})> upgradeKyc({
    required String idType,
    required String idNumber,
  }) async {
    final normalizedType = idType.trim().toLowerCase();
    final digits = idNumber.replaceAll(RegExp(r'\D'), '');
    if (normalizedType != 'nin' && normalizedType != 'bvn') {
      return (
        success: false,
        message: 'Please select a valid ID type (NIN or BVN).',
        accountsCount: 0,
      );
    }
    if (digits.length != 11) {
      return (
        success: false,
        message:
            'Please enter a valid 11-digit ${normalizedType.toUpperCase()} number.',
        accountsCount: 0,
      );
    }

    if (isLiveApi) {
      try {
        final res = await _api.post(
          '/users/me/kyc',
          body: {'idType': normalizedType, 'idNumber': digits},
        );
        final data = res['data'];
        int accountsCount = state.user?.virtualAccounts.length ?? 0;
        if (data is Map<String, dynamic>) {
          final userJson = data['user'];
          if (userJson is Map<String, dynamic>) {
            final updatedUser = AuthUser.fromApiJson(userJson);
            accountsCount = updatedUser.virtualAccounts.length;
            state = state.copyWith(user: updatedUser, savedUser: updatedUser);
          } else if (state.user != null) {
            final updatedUser = state.user!.copyWith(
              kycStatus: 'verified',
              kycIdType: normalizedType,
              kycIdLast4: digits.substring(digits.length - 4),
            );
            state = state.copyWith(user: updatedUser, savedUser: updatedUser);
          }
          final accountsRaw = data['virtualAccounts'];
          if (accountsRaw is List) {
            accountsCount = accountsRaw.length;
          }
        }
        return (
          success: true,
          message: (res['message'] ?? 'KYC upgraded successfully.').toString(),
          accountsCount: accountsCount,
        );
      } on ApiException catch (e) {
        return (success: false, message: e.message, accountsCount: 0);
      } catch (_) {
        return (
          success: false,
          message: 'Unable to upgrade KYC right now. Please try again.',
          accountsCount: 0,
        );
      }
    }

    // Preview / Mock mode
    if (state.user != null) {
      final updatedUser = state.user!.copyWith(
        kycStatus: 'verified',
        kycIdType: normalizedType,
        kycIdLast4: digits.substring(digits.length - 4),
      );
      state = state.copyWith(user: updatedUser, savedUser: updatedUser);
    }
    return (
      success: true,
      message: 'KYC upgraded successfully! Additional bank accounts unlocked.',
      accountsCount: state.user?.virtualAccounts.length ?? 2,
    );
  }

  Future<void> signOut() async {
    _sessionStepUpPassword = null;
    if (isLiveApi) {
      try {
        await _api.post('/auth/logout', body: {'revokeBiometric': false});
      } catch (_) {}
      await _api.tokenStorage.clearSessionTokens();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLoggedIn, false);
    state = state.copyWith(
      isAuthenticated: false,
      sessionLocked: false,
      clearUser: true,
    );
  }

  Future<void> deleteAccount({String? currentPassword}) async {
    if (isLiveApi) {
      await _api.delete(
        '/users/me',
        body: {'currentPassword': currentPassword},
      );
      await _api.tokenStorage.clearAll();
    }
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
      sessionLocked: false,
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
  return AuthNotifier(
    ref.read(biometricAuthServiceProvider),
    ref.read(apiClientProvider),
  );
});
