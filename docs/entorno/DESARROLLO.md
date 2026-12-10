# Entorno de desarrollo

- **Flutter**: proyecto `mobile/` (`residencia_mobile`).
  SDK Android en `E:` (ruta en `mobile/android/local.properties`,
  fichero ignorado por git).
- **.NET**: SDK 8.x (ver `global.json`).
- **IDE**: VS Code (C# Dev Kit + Flutter + Dart).
- **API**: puerto 9888 (HTTP en dev, HTTPS en producción).
- **Comandos útiles**:
    - `Ctrl+Shift+B` → build solución .NET.
    - `F5` → depurar API / WPF / tests.
    - `flutter run` en `mobile/` → lanzar app en emulador o dispositivo.
