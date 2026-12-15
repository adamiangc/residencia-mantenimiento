import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/api_config.dart';
import '../../core/http/api_exception.dart';

class AuthUser {
  final String uuid;
  final String usuario;
  final String nombre; // derivado: el backend no envía nombre
  final String rol;
  final bool activo;
  final bool debeCambiarPassword;

  const AuthUser({
    required this.uuid,
    required this.usuario,
    required this.nombre,
    required this.rol,
    required this.activo,
    required this.debeCambiarPassword,
  });

  factory AuthUser.fromJson(Map<String, dynamic> j) {
    final username =
        (j['username'] ?? j['usuario'] ?? j['userName'] ?? '') as String;
    final nombreRaw =
        (j['nombre'] ?? j['nombreCompleto'] ?? j['displayName']) as String?;
    return AuthUser(
      uuid: (j['uuid'] ?? '') as String,
      usuario: username,
      nombre: (nombreRaw == null || nombreRaw.trim().isEmpty)
          ? username
          : nombreRaw,
      rol: (j['rol'] ?? j['role'] ?? '').toString(),
      activo: (j['activo'] ?? true) as bool,
      debeCambiarPassword:
          (j['debeCambiarPassword'] ?? j['mustChangePassword'] ?? false)
              as bool,
    );
  }

  AuthUser copyWith({bool? debeCambiarPassword}) => AuthUser(
    uuid: uuid,
    usuario: usuario,
    nombre: nombre,
    rol: rol,
    activo: activo,
    debeCambiarPassword: debeCambiarPassword ?? this.debeCambiarPassword,
  );

  Map<String, dynamic> toJson() => {
    'uuid': uuid,
    'usuario': usuario,
    'nombre': nombre,
    'rol': rol,
    'activo': activo,
    'debeCambiarPassword': debeCambiarPassword,
  };
}

class AuthSession {
  final String token;
  final AuthUser user;
  const AuthSession({required this.token, required this.user});
}

class AuthRepository {
  static const _kToken = 'auth_token';
  static const _kUser = 'auth_user';

  Future<AuthSession> login(String usuario, String password) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/auth/login');
    final resp = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': usuario, 'password': password}),
    );

    if (resp.statusCode != 200) {
      throw ApiException(
        code: 'http_${resp.statusCode}',
        message: _errorMessage(resp),
        statusCode: resp.statusCode,
      );
    }

    final root = jsonDecode(resp.body) as Map<String, dynamic>;
    // Wrapper ApiResult<T>: { ok, data: {...}, error, mensaje, detalles }
    final body = (root['data'] as Map<String, dynamic>?) ?? root;
    final token = (body['token'] ?? body['accessToken']) as String?;
    final userJson = (body['user'] ?? body['usuario']) as Map<String, dynamic>?;
    if (token == null || userJson == null) {
      throw ApiException(
        code: 'invalid_response',
        message: 'Respuesta de login inválida',
        statusCode: resp.statusCode,
      );
    }
    final user = AuthUser.fromJson(userJson);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUser, jsonEncode(user.toJson()));

    return AuthSession(token: token, user: user);
  }

  Future<void> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/auth/change-password');
    final resp = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      }),
    );
    if (resp.statusCode != 200) {
      throw ApiException(
        code: 'http_${resp.statusCode}',
        message: _errorMessage(resp),
        statusCode: resp.statusCode,
      );
    }
  }

  Future<AuthSession?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kToken);
    final userStr = prefs.getString(_kUser);
    if (token == null || userStr == null) return null;
    try {
      final user = AuthUser.fromJson(
        jsonDecode(userStr) as Map<String, dynamic>,
      );
      return AuthSession(token: token, user: user);
    } catch (_) {
      await logout();
      return null;
    }
  }

  Future<void> saveUser(AuthUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUser, jsonEncode(user.toJson()));
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
  }

  String _errorMessage(http.Response r) {
    try {
      final j = jsonDecode(r.body);
      if (j is Map) {
        final m = j['mensaje'] ?? j['message'] ?? j['error'] ?? j['title'];
        if (m is String && m.isNotEmpty) return m;
      }
    } catch (_) {}
    if (r.statusCode == 401) return 'Usuario o contraseña incorrectos';
    return 'Error ${r.statusCode}';
  }
}
