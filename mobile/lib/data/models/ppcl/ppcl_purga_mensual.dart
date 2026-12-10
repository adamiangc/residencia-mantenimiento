import '../syncable_entity.dart';

class PpclPurgaMensual extends SyncableEntity {
  final String puntoMuestreoUuid;
  final String fecha;
  final String? observaciones;
  final String? medidas;
  final String? estado;
  final String? firma;
  final String? mes;

  PpclPurgaMensual({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.puntoMuestreoUuid,
    required this.fecha,
    this.observaciones,
    this.medidas,
    this.estado,
    this.firma,
    this.mes,
  });
}