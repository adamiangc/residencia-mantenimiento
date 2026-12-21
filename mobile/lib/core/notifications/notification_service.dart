import 'package:flutter/foundation.dart' show kIsWeb;

import 'flutter_local_notification_service.dart';
export 'notification_channels.dart';
import 'notification_channels.dart';

/// Contrato de notificaciones locales.
abstract class NotificationService {
  Future<void> init();
  Future<bool> requestPermission();

  /// Consulta (sin pedir) si el permiso de notificaciones está concedido.
  Future<bool> isPermissionGranted();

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

class NoOpNotificationService implements NotificationService {
  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<bool> isPermissionGranted() async => false;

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

NotificationService createNotificationService() {
  if (kIsWeb) return NoOpNotificationService();
  return FlutterLocalNotificationService();
}