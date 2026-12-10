import '../syncable_entity.dart';

class PpclPurgaAcumulador extends SyncableEntity {
  final String puntoMuestreoUuid;
  final int? semana;
  final String fecha;
  final String? observaciones;
  final String? medidas;
  final String? estado;
  final String? firma;
  final String? mes;

  PpclPurgaAcumulador({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.puntoMuestreoUuid,
    this.semana,
    required this.fecha,
    this.observaciones,
    this.medidas,
    this.estado,
    this.firma,
    this.mes,
  });
}