import 'package:shared_preferences/shared_preferences.dart';

/// Configuración de la API según el entorno.
///
/// `baseUrl` puede sobrescribirse en runtime vía SharedPreferences (pantalla
/// Ajustes → Servidor). El override se persiste con clave `api_base_url`.
enum ApiEnvironment { devLocal, devEmulator, devDevice, prod }

class ApiConfig {
  static const int _port = 9888;
  static const String _prefKey = 'api_base_url';

  static const ApiEnvironment current = ApiEnvironment.devLocal;
  static const String lanHost = '192.168.1.100';

  static String? _override;

  /// URL por defecto según `current`.
  static String get defaultBaseUrl {
    switch (current) {
      case ApiEnvironment.devLocal:
        return 'http://localhost:$_port';
      case ApiEnvironment.devEmulator:
        return 'http://10.0.2.2:$_port';
      case ApiEnvironment.devDevice:
        return 'http://$lanHost:$_port';
      case ApiEnvironment.prod:
        return 'https://residencia.vdn:$_port';
    }
  }

  /// URL efectiva: override runtime si existe, si no `defaultBaseUrl`.
  static String get baseUrl => _override ?? defaultBaseUrl;

  /// Carga el override guardado en prefs. Llamar en `main()` antes de `runApp`.
  static Future<void> loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null && saved.trim().isNotEmpty) {
        _override = saved.trim();
      }
    } catch (_) {
      // si falla, seguimos con default
    }
  }

  /// Guarda (o borra si es null/vacío) el override en prefs.
  static Future<void> setOverride(String? url) async {
    final cleaned = url?.trim();
    _override = (cleaned == null || cleaned.isEmpty) ? null : cleaned;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_override == null) {
        await prefs.remove(_prefKey);
      } else {
        await prefs.setString(_prefKey, _override!);
      }
    } catch (_) {}
  }

  static const Duration httpTimeout = Duration(seconds: 30);
  static const Duration syncTimeout = Duration(seconds: 60);
}