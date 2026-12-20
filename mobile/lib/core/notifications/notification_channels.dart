/// Canales de notificación. El `id` es el identificador que usa Android
/// para agrupar notificaciones; los valores coinciden con los del Prompt_07.
enum NotificationChannelType { notas, recordatorios, tareas }

extension NotificationChannelTypeX on NotificationChannelType {
  String get id {
    switch (this) {
      case NotificationChannelType.notas:
        return 'notas';
      case NotificationChannelType.recordatorios:
        return 'recordatorios';
      case NotificationChannelType.tareas:
        return 'tareas';
    }
  }

  String get label {
    switch (this) {
      case NotificationChannelType.notas:
        return 'Notas de turno';
      case NotificationChannelType.recordatorios:
        return 'Recordatorios';
      case NotificationChannelType.tareas:
        return 'Tareas';
    }
  }

  String get description {
    switch (this) {
      case NotificationChannelType.notas:
        return 'Notas de prioridad alta con fecha/hora';
      case NotificationChannelType.recordatorios:
        return 'Recordatorios próximos a vencer';
      case NotificationChannelType.tareas:
        return 'Mantenimientos urgentes próximos a vencer';
    }
  }
}