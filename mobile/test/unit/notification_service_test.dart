import 'package:flutter_test/flutter_test.dart';

import 'package:residencia_mobile/core/notifications/notification_service.dart';

void main() {
  group('NotificationChannelType', () {
    test('ids coinciden con los esperados', () {
      expect(NotificationChannelType.notas.id, 'notas');
      expect(NotificationChannelType.recordatorios.id, 'recordatorios');
      expect(NotificationChannelType.tareas.id, 'tareas');
    });

    test('labels no están vacíos', () {
      for (final t in NotificationChannelType.values) {
        expect(t.label, isNotEmpty);
        expect(t.description, isNotEmpty);
      }
    });
  });

  group('NoOpNotificationService', () {
    test('init no falla', () async {
      final svc = NoOpNotificationService();
      await svc.init();
    });

    test('schedule no falla', () async {
      final svc = NoOpNotificationService();
      await svc.schedule(
        id: 1,
        title: 't',
        body: 'b',
        when: DateTime.now().add(const Duration(hours: 1)),
        channel: NotificationChannelType.notas,
      );
    });

    test('cancel y cancelAll no fallan', () async {
      final svc = NoOpNotificationService();
      await svc.cancel(1);
      await svc.cancelAll();
    });

    test('requestPermission devuelve false', () async {
      final svc = NoOpNotificationService();
      expect(await svc.requestPermission(), isFalse);
    });
  });
}