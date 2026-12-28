import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'token_storage.dart';

class ApiException implements Exception {
  const ApiException({required this.message, this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => message;
}

/// Authenticated HTTP client for the Dynovas Data backend API.
///
/// Automatically attaches `Authorization: Bearer <accessToken>`, refreshes
/// expired 15-minute access tokens transparently via `POST /auth/refresh`,
/// and unwraps the standard `{ success, message, data }` response envelope.
class ApiClient {
  ApiClient({
    required this.tokenStorage,
    http.Client? httpClient,
    String? baseUrl,
    bool? useMockMode,
  }) : _http = httpClient ?? http.Client(),
       _baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), ''),
       useMockMode = useMockMode ?? ApiConfig.kUseMockData;

  final SecureTokenStorage tokenStorage;
  final http.Client _http;
  final String _baseUrl;

  /// When true (e.g. in offline widget tests or `--dart-define=USE_MOCK_DATA=true`),
  /// providers skip real network calls and run local preview mode.
  final bool useMockMode;

  Future<bool>? _inflightRefresh;

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalized');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    bool auth = true,
  }) {
    return _send('GET', path, query: query, auth: auth);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? extraHeaders,
    bool auth = true,
  }) {
    return _send(
      'POST',
      path,
      body: body,
      extraHeaders: extraHeaders,
      auth: auth,
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? extraHeaders,
    bool auth = true,
  }) {
    return _send(
      'PATCH',
      path,
      body: body,
      extraHeaders: extraHeaders,
      auth: auth,
    );
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) {
    return _send('DELETE', path, body: body, auth: auth);
  }

  Future<Uint8List> getBytes(
    String path, {
    Map<String, String>? query,
    bool auth = true,
    bool isRetryAfterRefresh = false,
  }) async {
    final headers = <String, String>{'Accept': 'application/pdf, */*'};
    if (auth) {
      final token = await tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    final uri = _uri(path, query);
    http.Response response;
    try {
      response = await _http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 45));
    } on TimeoutException {
      throw const ApiException(
        message: 'Download timed out. Please check your internet and retry.',
        code: 'TIMEOUT',
      );
    } catch (_) {
      throw const ApiException(
        message: 'Unable to download file from Dynovas server.',
        code: 'NETWORK_ERROR',
      );
    }

    if (response.statusCode == 401 &&
        auth &&
        !isRetryAfterRefresh &&
        !path.startsWith('/auth/')) {
      final refreshed = await _tryRefreshSession();
      if (refreshed) {
        return getBytes(
          path,
          query: query,
          auth: auth,
          isRetryAfterRefresh: true,
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String msg = 'Unable to download file (HTTP ${response.statusCode}).';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['message'] != null) {
          msg = decoded['message'].toString();
        }
      } catch (_) {}
      throw ApiException(
        statusCode: response.statusCode,
        message: msg,
        code: 'DOWNLOAD_FAILED',
      );
    }

    return response.bodyBytes;
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? extraHeaders,
    bool auth = true,
    bool isRetryAfterRefresh = false,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (extraHeaders != null) ...extraHeaders,
    };

    if (auth) {
      final token = await tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    final uri = _uri(path, query);
    http.Response response;
    try {
      final encoded = body != null ? jsonEncode(body) : null;
      final future = switch (method) {
        'GET' => _http.get(uri, headers: headers),
        'POST' => _http.post(uri, headers: headers, body: encoded),
        'PATCH' => _http.patch(uri, headers: headers, body: encoded),
        'DELETE' => _http.delete(uri, headers: headers, body: encoded),
        _ => throw ArgumentError('Unsupported HTTP method: $method'),
      };
      response = await future.timeout(const Duration(minutes: 10));
    } on TimeoutException {
      throw const ApiException(
        message: 'Connection timed out. Please check your internet and retry.',
        code: 'TIMEOUT',
      );
    } catch (_) {
      throw const ApiException(
        message:
            'Unable to reach Dynovas Data server. Check your internet connection.',
        code: 'NETWORK_ERROR',
      );
    }

    // Transparently refresh expired 15m JWT access token once on 401
    if (response.statusCode == 401 &&
        auth &&
        !isRetryAfterRefresh &&
        !path.startsWith('/auth/')) {
      final refreshed = await _tryRefreshSession();
      if (refreshed) {
        return _send(
          method,
          path,
          body: body,
          query: query,
          extraHeaders: extraHeaders,
          auth: auth,
          isRetryAfterRefresh: true,
        );
      }
    }

    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(response.body);
      decoded = raw is Map<String, dynamic>
          ? raw
          : <String, dynamic>{'data': raw};
    } catch (_) {
      throw ApiException(
        statusCode: response.statusCode,
        message:
            'Unexpected server response (HTTP ${response.statusCode}). Please try again.',
        code: 'INVALID_JSON',
      );
    }

    final ok =
        response.statusCode >= 200 &&
        response.statusCode < 300 &&
        decoded['success'] != false;

    if (!ok) {
      String errMsg =
          decoded['message']?.toString() ??
          'Request failed (HTTP ${response.statusCode})';
      if (decoded['errors'] is List && (decoded['errors'] as List).isNotEmpty) {
        final first = (decoded['errors'] as List).first;
        if (first is Map && first['message'] != null) {
          errMsg = first['message'].toString();
        }
      }
      throw ApiException(
        statusCode: response.statusCode,
        code: decoded['code']?.toString(),
        message: errMsg,
      );
    }

    return decoded;
  }

  Future<bool> _tryRefreshSession() async {
    if (_inflightRefresh != null) {
      return _inflightRefresh!;
    }
    _inflightRefresh = _performRefresh();
    try {
      return await _inflightRefresh!;
    } finally {
      _inflightRefresh = null;
    }
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final res = await _http
          .post(
            _uri('/auth/refresh'),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return false;
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>?;
      final newAccess = data?['accessToken']?.toString();
      final newRefresh = data?['refreshToken']?.toString();
      if (newAccess == null || newRefresh == null) return false;
      await tokenStorage.saveSessionTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

final tokenStorageProvider = Provider<SecureTokenStorage>(
  (ref) => SecureTokenStorage(),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(tokenStorage: ref.read(tokenStorageProvider)),
);
