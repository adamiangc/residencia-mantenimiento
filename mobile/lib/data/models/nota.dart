import 'syncable_entity.dart';

class Nota extends SyncableEntity {
  final String titulo;
  final String? descripcion;
  final String? fecha;
  final String? hora;
  final String prioridad;
  final String? ubicacionUuid;
  final bool completada;
  final String? pausadoHasta;

  Nota({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.titulo,
    this.descripcion,
    this.fecha,
    this.hora,
    this.prioridad = 'media',
    this.ubicacionUuid,
    this.completada = false,
    this.pausadoHasta,
  });
}