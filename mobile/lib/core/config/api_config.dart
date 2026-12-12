/// Configuración de la API según el entorno donde corre la app.
///
/// - `devLocal`: mismo PC que la API (Windows, WSL).
/// - `devEmulator`: emulador Android. El host es 10.0.2.2.
/// - `devDevice`: dispositivo físico en la misma red. Requiere la IP del PC.
/// - `prod`: HTTPS a un host con certificado válido (no usado todavía).
enum ApiEnvironment { devLocal, devEmulator, devDevice, prod }

class ApiConfig {
  static const int _port = 9888;

  /// Cambia esto según el entorno de pruebas.
  static const ApiEnvironment current = ApiEnvironment.devLocal;

  /// IP del PC en la red local (para `devDevice`). Cámbiala si hace falta.
  static const String lanHost = '192.168.1.100';

  static String get baseUrl {
    switch (current) {
      case ApiEnvironment.devLocal:
        return 'http://localhost:$_port';
      case ApiEnvironment.devEmulator:
        return 'http://10.0.2.2:$_port';
      case ApiEnvironment.devDevice:
        return 'http://$lanHost:$_port';
      case ApiEnvironment.prod:
        return 'https://residencia.vdn:$_port'; // placeholder
    }
  }

  static const Duration httpTimeout = Duration(seconds: 30);
  static const Duration syncTimeout = Duration(seconds: 60);
}