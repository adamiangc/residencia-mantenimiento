import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../data/auth/auth_service.dart';
import '../config/api_config.dart';
import 'api_exception.dart';

/// Cliente HTTP sobre `package:http`.
///
/// - Si recibe un [AuthService], inyecta `Authorization: Bearer <token>`
///   automáticamente en cada petición (salvo que el caller pase `token:`
///   explícito, que gana).
/// - En `401` dispara [AuthService.logout] para forzar re-login.
/// - Los errores HTTP/timeout/red se convierten en [ApiException].
/// - Los métodos `*Data<T>` desenvuelven el sobre `ApiResult<T>`
///   ({ok, data, error, mensaje, detalles}) y devuelven `data`.
class ApiClient {
  final http.Client _inner;
  final AuthService? auth;
  final String baseUrl;

  ApiClient({http.Client? inner, this.auth, String? baseUrl})
      : _inner = inner ?? http.Client(),
        baseUrl = baseUrl ?? ApiConfig.baseUrl;

  void close() => _inner.close();

  // ---------- Métodos "raw": devuelven el sobre completo ----------

  Future<Map<String, dynamic>> get(
    String path, {
    String? token,
    Duration? timeout,
  }) async {
    final resp = await _send(
      () => _inner.get(_uri(path), headers: _headers(token)),
      timeout: timeout,
    );
    return _decode(resp);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    String? token,
    Object? body,
    Duration? timeout,
  }) async {
    final resp = await _send(
      () => _inner.post(
        _uri(path),
        headers: _headers(token, withBody: body != null),
        body: body == null ? null : jsonEncode(body),
      ),
      timeout: timeout,
    );
    return _decode(resp);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    String? token,
    Object? body,
    Duration? timeout,
  }) async {
    final resp = await _send(
      () => _inner.put(
        _uri(path),
        headers: _headers(token, withBody: body != null),
        body: body == null ? null : jsonEncode(body),
      ),
      timeout: timeout,
    );
    return _decode(resp);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    String? token,
    Duration? timeout,
  }) async {
    final resp = await _send(
      () => _inner.delete(_uri(path), headers: _headers(token)),
      timeout: timeout,
    );
    return _decode(resp);
  }

  // ---------- Métodos "data": desenvuelven ApiResult<T> ----------

  Future<T> getData<T>(
    String path, {
    String? token,
    T Function(Object? data)? parse,
    Duration? timeout,
  }) async {
    final body = await get(path, token: token, timeout: timeout);
    return _unwrap<T>(body, parse);
  }

  Future<T> postData<T>(
    String path, {
    String? token,
    Object? body,
    T Function(Object? data)? parse,
    Duration? timeout,
  }) async {
    final json = await post(
      path,
      token: token,
      body: body,
      timeout: timeout,
    );
    return _unwrap<T>(json, parse);
  }

  Future<T> putData<T>(
    String path, {
    String? token,
    Object? body,
    T Function(Object? data)? parse,
    Duration? timeout,
  }) async {
    final json = await put(
      path,
      token: token,
      body: body,
      timeout: timeout,
    );
    return _unwrap<T>(json, parse);
  }

  Future<T> deleteData<T>(
    String path, {
    String? token,
    T Function(Object? data)? parse,
    Duration? timeout,
  }) async {
    final json = await delete(path, token: token, timeout: timeout);
    return _unwrap<T>(json, parse);
  }

  // ---------- Internos ----------

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  String? _resolveToken(String? explicit) {
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return auth?.token;
  }

  Map<String, String> _headers(String? token, {bool withBody = false}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (withBody) h['Content-Type'] = 'application/json; charset=utf-8';
    final t = _resolveToken(token);
    if (t != null && t.isNotEmpty) h['Authorization'] = 'Bearer $t';
    return h;
  }

  Future<http.Response> _send(
    Future<http.Response> Function() op, {
    Duration? timeout,
  }) async {
    try {
      final resp = await op().timeout(timeout ?? ApiConfig.httpTimeout);
      if (resp.statusCode == 401) {
        await auth?.logout();
      }
      return resp;
    } on TimeoutException {
      throw ApiException(
        code: 'timeout',
        message: 'Tiempo de espera agotado',
      );
    } on http.ClientException catch (e) {
      throw ApiException(code: 'network', message: e.message);
    }
  }

  Map<String, dynamic> _decode(http.Response resp) {
    String text;
    try {
      text = utf8.decode(resp.bodyBytes);
    } on FormatException {
      // Respuestas sin charset (p. ej. MockClient) vienen en latin1.
      text = latin1.decode(resp.bodyBytes);
    }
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

  T _unwrap<T>(Map<String, dynamic> body, T Function(Object? data)? parse) {
    final ok = body['ok'];
    if (ok == false) {
      throw ApiException(
        code: body['error']?.toString() ?? 'API_ERROR',
        message: body['mensaje']?.toString() ?? 'Error desconocido',
        detalles: body['detalles'] is Map<String, dynamic>
            ? body['detalles'] as Map<String, dynamic>
            : null,
      );
    }
    final data = body['data'];
    if (parse != null) return parse(data);
    return data as T;
  }
}