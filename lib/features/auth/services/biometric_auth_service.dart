import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricAvailability {
  const BiometricAvailability({
    required this.isDeviceSupported,
    required this.canCheckBiometrics,
    required this.hasFaceId,
    required this.hasFingerprint,
  });

  static const unavailable = BiometricAvailability(
    isDeviceSupported: false,
    canCheckBiometrics: false,
    hasFaceId: false,
    hasFingerprint: false,
  );

  final bool isDeviceSupported;
  final bool canCheckBiometrics;
  final bool hasFaceId;
  final bool hasFingerprint;

  bool get isReady =>
      isDeviceSupported && canCheckBiometrics && (hasFaceId || hasFingerprint);

  String get primaryLabel {
    if (hasFaceId && hasFingerprint) return 'Face ID / Fingerprint';
    if (hasFaceId) return 'Face ID';
    if (hasFingerprint) return 'Fingerprint / Touch ID';
    return 'Fingerprint / Face ID';
  }

  IconData get icon {
    if (hasFaceId && !hasFingerprint) return Icons.face_rounded;
    return Icons.fingerprint_rounded;
  }
}

class BiometricAuthResult {
  const BiometricAuthResult({required this.success, this.message});

  final bool success;
  final String? message;
}

class BiometricAuthService {
  BiometricAuthService({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;
  bool _promptActive = false;
  DateTime? _lastPromptEndedAt;

  /// True while a native OS biometric prompt is visible or just closed,
  /// preventing the app lifecycle observer from misinterpreting the system
  /// biometric sheet as the user minimizing the app.
  bool get shouldSuppressLifecycleLock {
    if (_promptActive) return true;
    final ended = _lastPromptEndedAt;
    if (ended == null) return false;
    return DateTime.now().difference(ended) <
        const Duration(milliseconds: 1500);
  }

  Future<BiometricAvailability> checkAvailability() async {
    try {
      final supported = await _localAuth.isDeviceSupported().timeout(
        const Duration(seconds: 2),
        onTimeout: () => false,
      );
      final canCheck = await _localAuth.canCheckBiometrics.timeout(
        const Duration(seconds: 2),
        onTimeout: () => false,
      );
      if (!supported || !canCheck) {
        return BiometricAvailability(
          isDeviceSupported: supported,
          canCheckBiometrics: canCheck,
          hasFaceId: false,
          hasFingerprint: false,
        );
      }

      final biometrics = await _localAuth.getAvailableBiometrics().timeout(
        const Duration(seconds: 2),
        onTimeout: () => const <BiometricType>[],
      );
      final hasFace = biometrics.contains(BiometricType.face);
      final hasFinger =
          biometrics.contains(BiometricType.fingerprint) ||
          biometrics.contains(BiometricType.strong) ||
          biometrics.contains(BiometricType.weak);

      return BiometricAvailability(
        isDeviceSupported: supported,
        canCheckBiometrics: canCheck,
        hasFaceId: hasFace,
        hasFingerprint: hasFinger,
      );
    } on MissingPluginException {
      return BiometricAvailability.unavailable;
    } on PlatformException {
      return BiometricAvailability.unavailable;
    } catch (_) {
      return BiometricAvailability.unavailable;
    }
  }

  Future<BiometricAuthResult> authenticate({required String reason}) async {
    _promptActive = true;
    try {
      final supported = await _localAuth.isDeviceSupported().timeout(
        const Duration(seconds: 3),
        onTimeout: () => false,
      );
      if (!supported) {
        return const BiometricAuthResult(
          success: false,
          message:
              'Biometric hardware is not supported or enabled on this device.',
        );
      }

      // Calling authenticate() directly triggers the native iOS Face ID
      // permission prompt ("Allow Dynovas Data to use Face ID?") and Android
      // BiometricPrompt immediately.
      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (authenticated) {
        return const BiometricAuthResult(success: true);
      }
      return const BiometricAuthResult(
        success: false,
        message: 'Biometric permission or scan was cancelled.',
      );
    } on MissingPluginException {
      return const BiometricAuthResult(
        success: false,
        message: 'Biometrics are unavailable in this environment.',
      );
    } on PlatformException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('notenrolled')) {
        return const BiometricAuthResult(
          success: false,
          message:
              'No fingerprint or Face ID is enrolled on this device yet. Set it up in device Settings first.',
        );
      }
      if (code.contains('notavailable')) {
        return const BiometricAuthResult(
          success: false,
          message:
              'Biometric access is turned off for Dynovas Data. Enable Face ID / Touch ID in device Settings.',
        );
      }
      if (code.contains('passcodenotset')) {
        return const BiometricAuthResult(
          success: false,
          message:
              'Set a device passcode / screen lock in Settings before enabling biometrics.',
        );
      }
      if (code.contains('lockedout')) {
        return const BiometricAuthResult(
          success: false,
          message:
              'Too many failed attempts. Biometrics are temporarily locked — unlock with your device passcode first.',
        );
      }
      return BiometricAuthResult(
        success: false,
        message:
            e.message ?? 'Biometric verification failed. Please try again.',
      );
    } catch (_) {
      return const BiometricAuthResult(
        success: false,
        message: 'Unable to open system biometric prompt right now.',
      );
    } finally {
      _promptActive = false;
      _lastPromptEndedAt = DateTime.now();
    }
  }
}
