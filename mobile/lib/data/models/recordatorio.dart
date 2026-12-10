import 'syncable_entity.dart';

class Recordatorio extends SyncableEntity {
  final String? fecha;
  final String ubicacionUuid;
  final String? tipo;
  final String? periodicidad;
  final String? descripcion;
  final bool activo;
  final String? pausadoHasta;

  Recordatorio({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    this.fecha,
    required this.ubicacionUuid,
    this.tipo,
    this.periodicidad,
    this.descripcion,
    this.activo = true,
    this.pausadoHasta,
  });
}