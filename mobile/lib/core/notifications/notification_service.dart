import 'package:flutter/foundation.dart' show kIsWeb;

import 'flutter_local_notification_service.dart';
export 'notification_channels.dart';
import 'notification_channels.dart';

/// Contrato de notificaciones locales. Implementación real en
/// `FlutterLocalNotificationService`; `NoOpNotificationService` para web y
/// tests.
abstract class NotificationService {
  /// Inicializa el plugin, zona horaria y canales. Idempotente.
  Future<void> init();

  /// Pide permiso de notificaciones (Android 13+) y de alarmas exactas
  /// (Android 12+). Devuelve `true` si se concedió el de notificaciones.
  Future<bool> requestPermission();

  /// Programa una notificación. Si `when` ya pasó, no hace nada.
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required NotificationChannelType channel,
    String? payload,
  });

  Future<void> cancel(int id);
  Future<void> cancelAll();
}

/// Implementación no-op para web y para tests unitarios.
class NoOpNotificationService implements NotificationService {
  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required NotificationChannelType channel,
    String? payload,
  }) async {}

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> cancelAll() async {}
}

/// Devuelve la implementación adecuada según la plataforma.
/// - Web: `NoOp` (el plugin no funciona en Chrome).
/// - Android/iOS: `FlutterLocalNotificationService`.
NotificationService createNotificationService() {
  if (kIsWeb) return NoOpNotificationService();
  return FlutterLocalNotificationService();
}