import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';

/// Cliente HTTP ligero sobre `package:http`. Añade el header Authorization
/// cuando hay token, serializa JSON y convierte errores HTTP en ApiException.
class ApiClient {
  final http.Client _inner;
  final String baseUrl;

  ApiClient({http.Client? inner, String? baseUrl})
      : _inner = inner ?? http.Client(),
        baseUrl = baseUrl ?? ApiConfig.baseUrl;

  void close() => _inner.close();

  Future<Map<String, dynamic>> get(
    String path, {
    String? token,
    Duration? timeout,
  }) async {
    final resp = await _inner
        .get(_uri(path), headers: _headers(token))
        .timeout(timeout ?? ApiConfig.httpTimeout);
    return _decode(resp);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    String? token,
    Object? body,
    Duration? timeout,
  }) async {
    final resp = await _inner
        .post(
          _uri(path),
          headers: _headers(token, withBody: body != null),
          body: body == null ? null : jsonEncode(body),
        )
        .timeout(timeout ?? ApiConfig.httpTimeout);
    return _decode(resp);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    String? token,
    Object? body,
    Duration? timeout,
  }) async {
    final resp = await _inner
        .put(
          _uri(path),
          headers: _headers(token, withBody: body != null),
          body: body == null ? null : jsonEncode(body),
        )
        .timeout(timeout ?? ApiConfig.httpTimeout);
    return _decode(resp);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    String? token,
    Duration? timeout,
  }) async {
    final resp = await _inner
        .delete(_uri(path), headers: _headers(token))
        .timeout(timeout ?? ApiConfig.httpTimeout);
    return _decode(resp);
  }

  Uri _uri(String path) =>
      Uri.parse('$baseUrl$path');

  Map<String, String> _headers(String? token, {bool withBody = false}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (withBody) h['Content-Type'] = 'application/json; charset=utf-8';
    if (token != null && token.isNotEmpty) h['Authorization'] = 'Bearer $token';
    return h;
  }

  Map<String, dynamic> _decode(http.Response resp) {
    final text = utf8.decode(resp.bodyBytes);
    final dynamic body = text.isEmpty ? null : jsonDecode(text);

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      if (body is Map<String, dynamic>) return body;
      return {'data': body};
    }

    final map = body is Map<String, dynamic> ? body : <String, dynamic>{};
    throw ApiException(
      statusCode: resp.statusCode,
      code: map['error']?.toString() ?? 'HTTP_${resp.statusCode}',
      message: map['mensaje']?.toString() ?? 'Error HTTP ${resp.statusCode}',
      detalles: map['detalles'] is Map<String, dynamic>
          ? map['detalles'] as Map<String, dynamic>
          : null,
    );
  }
}