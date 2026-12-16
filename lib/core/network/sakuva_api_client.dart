import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../features/auth/auth_state.dart';
import '../config/api_config.dart';
import 'api_error.dart';

typedef AccessTokenProvider = String? Function();
typedef AccessTokenRefresher = Future<SessionRefreshResult> Function();
typedef LocalSessionCleaner = Future<void> Function();

/// Request-scoped HTTP client for SAKUVA FastAPI `/api/v1/*` endpoints.
///
/// Reads a fresh caller JWT from [tokenProvider] on every request, refuses
/// missing/empty tokens before invoking [http.Client], holds zero mutable
/// shared authorization headers, and supports at most one coordinated token
/// refresh + safe idempotent retry (`GET`, `HEAD`, `OPTIONS`) on HTTP 401.
class SakuvaApiClient {
  SakuvaApiClient({
    required this._config,
    required this._tokenProvider,
    this._tokenRefresher,
    this._onTerminalAuthFailure,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  static const Set<String> _safeRetryMethods = <String>{
    'GET',
    'HEAD',
    'OPTIONS',
  };

  final ApiConfig _config;
  final AccessTokenProvider _tokenProvider;
  final AccessTokenRefresher? _tokenRefresher;
  final LocalSessionCleaner? _onTerminalAuthFailure;
  final http.Client _httpClient;
  final bool _ownsClient;
  Future<SessionRefreshResult>? _inFlightRefresh;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
  }) {
    return _sendJson('GET', path, queryParameters: queryParameters);
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, Object?> body,
    Map<String, String>? queryParameters,
  }) {
    return _sendJson(
      'POST',
      path,
      body: body,
      queryParameters: queryParameters,
    );
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    required Map<String, Object?> body,
    Map<String, String>? queryParameters,
  }) {
    return _sendJson('PUT', path, body: body, queryParameters: queryParameters);
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    required Map<String, Object?> body,
    Map<String, String>? queryParameters,
  }) {
    return _sendJson(
      'PATCH',
      path,
      body: body,
      queryParameters: queryParameters,
    );
  }

  Future<void> deleteNoContent(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    await _sendRaw(
      'DELETE',
      path,
      queryParameters: queryParameters,
      expectNoContent: true,
    );
  }

  Uri _buildUri(String path, Map<String, String>? queryParameters) {
    if (!path.startsWith('/api/v1/')) {
      throw ArgumentError('FastAPI request path must start with /api/v1/.');
    }
    if (path.split('/').contains('..')) {
      throw ArgumentError('FastAPI request path cannot contain traversal.');
    }

    final base = Uri.parse('${_config.baseUrl}$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return base;
    }
    return base.replace(queryParameters: queryParameters);
  }

  Future<String> _resolveAccessToken({required bool isRetry}) async {
    final token = _tokenProvider()?.trim();
    if (token != null && token.isNotEmpty) {
      return token;
    }

    if (!isRetry && _tokenRefresher != null) {
      final refreshResult = await _coordinateRefresh(failedToken: '');
      switch (refreshResult.outcome) {
        case SessionRefreshOutcome.refreshed:
          final freshToken =
              refreshResult.accessToken?.trim().isNotEmpty == true
              ? refreshResult.accessToken!.trim()
              : _tokenProvider()?.trim();
          if (freshToken != null && freshToken.isNotEmpty) {
            return freshToken;
          }
          throw const UnauthenticatedApiException();
        case SessionRefreshOutcome.retryableNetworkError:
          throw const NetworkApiException();
        case SessionRefreshOutcome.invalidSession:
          await _clearLocalSessionSafely();
          throw const UnauthenticatedApiException();
        case SessionRefreshOutcome.unavailable:
          throw const UnauthenticatedApiException();
      }
    }

    throw const UnauthenticatedApiException();
  }

  Future<SessionRefreshResult> _coordinateRefresh({
    required String failedToken,
  }) async {
    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }

    final latestToken = _tokenProvider()?.trim();
    if (latestToken != null &&
        latestToken.isNotEmpty &&
        latestToken != failedToken) {
      return SessionRefreshResult(
        outcome: SessionRefreshOutcome.refreshed,
        accessToken: latestToken,
      );
    }

    final refresher = _tokenRefresher;
    if (refresher == null) {
      return const SessionRefreshResult(
        outcome: SessionRefreshOutcome.unavailable,
      );
    }

    final future = refresher();
    _inFlightRefresh = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    }
  }

  Future<void> _clearLocalSessionSafely() async {
    final cleaner = _onTerminalAuthFailure;
    if (cleaner == null) {
      return;
    }
    try {
      await cleaner();
    } catch (_) {
      // Preserve the original HTTP 401 failure if local cleanup throws.
    }
  }

  Future<Map<String, dynamic>> _sendJson(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? queryParameters,
  }) async {
    final decoded = await _sendRaw(
      method,
      path,
      body: body,
      queryParameters: queryParameters,
      expectNoContent: false,
    );
    if (decoded is! Map<String, dynamic>) {
      throw const InvalidResponseApiException();
    }
    return decoded;
  }

  Future<Object?> _sendRaw(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? queryParameters,
    required bool expectNoContent,
    bool isRetry = false,
    String? overrideAccessToken,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final accessToken =
        overrideAccessToken ?? await _resolveAccessToken(isRetry: isRetry);

    final headers = <String, String>{
      'Authorization': 'Bearer $accessToken',
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };

    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) {
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _httpClient.send(request);
      response = await http.Response.fromStream(streamed);
    } on SakuvaApiException {
      rethrow;
    } catch (_) {
      throw const NetworkApiException();
    }

    if (response.statusCode == 401 && !isRetry && _tokenRefresher != null) {
      final refreshResult = await _coordinateRefresh(failedToken: accessToken);
      switch (refreshResult.outcome) {
        case SessionRefreshOutcome.refreshed:
          final freshToken =
              refreshResult.accessToken?.trim().isNotEmpty == true
              ? refreshResult.accessToken!.trim()
              : _tokenProvider()?.trim();
          final bool canRetrySafely = _safeRetryMethods.contains(
            method.toUpperCase(),
          );
          if (canRetrySafely && freshToken != null && freshToken.isNotEmpty) {
            return _sendRaw(
              method,
              path,
              body: body,
              queryParameters: queryParameters,
              expectNoContent: expectNoContent,
              isRetry: true,
              overrideAccessToken: freshToken,
            );
          }
        case SessionRefreshOutcome.retryableNetworkError:
          throw const NetworkApiException();
        case SessionRefreshOutcome.invalidSession:
          await _clearLocalSessionSafely();
        case SessionRefreshOutcome.unavailable:
          break;
      }
    }

    if (response.statusCode == 204 && expectNoContent) {
      return null;
    }

    final Object? parsed;
    try {
      parsed = jsonDecode(response.body);
    } catch (_) {
      throw const InvalidResponseApiException();
    }

    if (response.statusCode == 404 &&
        parsed is Map<String, dynamic> &&
        parsed['success'] == false &&
        parsed['error_code'] == 'PROFILE_NOT_FOUND') {
      throw const ProfileNotFoundException();
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (parsed is Map<String, dynamic> &&
          parsed['success'] == false &&
          parsed['error_code'] is String &&
          parsed['message'] is String) {
        throw SakuvaApiException(
          statusCode: response.statusCode,
          errorCode: parsed['error_code'] as String,
          message: parsed['message'] as String,
        );
      }
      throw SakuvaApiException(
        statusCode: response.statusCode,
        errorCode: 'API_ERROR',
        message: 'Permintaan ke server gagal.',
      );
    }

    return parsed;
  }

  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }
}
