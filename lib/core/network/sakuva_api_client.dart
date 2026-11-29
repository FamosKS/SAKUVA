import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_error.dart';

typedef AccessTokenProvider = String? Function();

/// Request-scoped HTTP client for SAKUVA FastAPI `/api/v1/*` endpoints.
///
/// Reads a fresh caller JWT from [tokenProvider] on every request, refuses
/// missing/empty tokens before invoking [http.Client], and holds zero mutable
/// shared authorization headers.
class SakuvaApiClient {
  SakuvaApiClient({
    required this._config,
    required this._tokenProvider,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  final ApiConfig _config;
  final AccessTokenProvider _tokenProvider;
  final http.Client _httpClient;
  final bool _ownsClient;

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

  String _requireFreshToken() {
    final token = _tokenProvider()?.trim();
    if (token == null || token.isEmpty) {
      throw const UnauthenticatedApiException();
    }
    return token;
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
  }) async {
    final uri = _buildUri(path, queryParameters);
    final accessToken = _requireFreshToken();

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
