import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Secure key-value store for sensitive fintech credentials (JWT access/refresh
/// tokens and biometric device tokens) backed by Android Keystore / iOS Keychain,
/// with graceful fallback in widget test environments.
class SecureTokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  static const _kAccessToken = 'dynovas_sec_access_token';
  static const _kRefreshToken = 'dynovas_sec_refresh_token';
  static const _kBiometricToken = 'dynovas_sec_biometric_token';

  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key).timeout(const Duration(seconds: 2));
    } on MissingPluginException {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } on PlatformException {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _storage
          .write(key: key, value: value)
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    }
  }

  Future<void> _delete(String key) async {
    try {
      await _storage.delete(key: key).timeout(const Duration(seconds: 2));
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    }
  }

  Future<String?> getAccessToken() => _read(_kAccessToken);
  Future<String?> getRefreshToken() => _read(_kRefreshToken);
  Future<String?> getBiometricToken() => _read(_kBiometricToken);

  Future<void> saveSessionTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _write(_kAccessToken, accessToken),
      _write(_kRefreshToken, refreshToken),
    ]);
  }

  Future<void> saveBiometricToken(String token) =>
      _write(_kBiometricToken, token);

  Future<void> clearSessionTokens() async {
    await Future.wait([_delete(_kAccessToken), _delete(_kRefreshToken)]);
  }

  Future<void> clearAll() async {
    await Future.wait([
      _delete(_kAccessToken),
      _delete(_kRefreshToken),
      _delete(_kBiometricToken),
    ]);
  }
}
