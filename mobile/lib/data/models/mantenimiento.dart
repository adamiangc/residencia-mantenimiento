import 'syncable_entity.dart';

class Mantenimiento extends SyncableEntity {
  final String ubicacionUuid;
  final String descripcion;
  final String? fecha;
  final String? fechaProgramada;
  final String? tecnico;
  final bool urgente;
  final String estado;
  final String tipo;
  final String? categoria;
  final String? recordatorioUuid;
  final String? finalizadoDesde;
  final String? motivoRechazo;
  final String? pausadoHasta;

  Mantenimiento({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.ubicacionUuid,
    required this.descripcion,
    this.fecha,
    this.fechaProgramada,
    this.tecnico,
    this.urgente = false,
    this.estado = 'Pendiente',
    this.tipo = 'Preventivo',
    this.categoria,
    this.recordatorioUuid,
    this.finalizadoDesde,
    this.motivoRechazo,
    this.pausadoHasta,
  });
}