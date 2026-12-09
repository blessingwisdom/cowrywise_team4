import 'dart:async';
import 'dart:convert';

import 'package:cowrywise_team4/app/config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// A failed request. [statusCode] is null for network errors and timeouts.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int? statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    required http.Client httpClient,
    this.accessToken,
    this.refreshAccessToken,
    this.timeout = AppConfig.requestTimeout,
  }) : _http = httpClient;

  final String baseUrl;
  final http.Client _http;
  final Duration timeout;

  /// Returns the token to send (or null for public endpoints).
  final Future<String?> Function()? accessToken;

  /// Forces a token refresh after a 401. Returns null if that failed.
  final Future<String?> Function()? refreshAccessToken;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool isRetry = false,
  }) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }

    final token = await accessToken?.call();
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _http.send(request).timeout(timeout),
      ).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(null, 'The server took too long to respond.');
    } on http.ClientException catch (e) {
      throw ApiException(null, 'Network error: ${e.message}');
    }

    if (response.statusCode == 401 && !isRetry && refreshAccessToken != null) {
      final fresh = await refreshAccessToken!();
      if (fresh != null) {
        return _send(method, path, query: query, body: body, isRetry: true);
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw ApiException(response.statusCode, _errorMessage(response));
  }

  /// FastAPI errors are `{"detail": "..."}` or, for validation (422),
  /// `{"detail": [{"msg": "..."}, ...]}`.
  static String _errorMessage(http.Response response) {
    try {
      final detail =
          (jsonDecode(utf8.decode(response.bodyBytes)) as Map)['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty) {
        return detail
            .map((e) => e is Map ? e['msg'] ?? e.toString() : e.toString())
            .join('\n');
      }
    } catch (_) {
      // Not JSON (e.g. a proxy error page); fall through.
    }
    return 'Request failed (${response.statusCode}).';
  }
}
