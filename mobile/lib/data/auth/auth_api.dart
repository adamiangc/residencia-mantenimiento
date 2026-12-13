import '../../core/http/api_client.dart';

/// Endpoints de autenticación que requieren sesión (Bearer inyectado por ApiClient).
class AuthApi {
  final ApiClient _http;
  AuthApi(ApiClient http) : _http = http;

  /// POST /api/auth/logout (autorizado). La API responde `{ ok: true }`.
  Future<void> logout() async {
    await _http.post('/api/auth/logout');
  }
}
