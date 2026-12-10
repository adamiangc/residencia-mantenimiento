import '../syncable_entity.dart';

class PpclCloroPh extends SyncableEntity {
  final String puntoMuestreoUuid;
  final String fecha;
  final double? cloro;
  final double? ph;
  final String? medidas;
  final String? puntoRevisado;
  final String? estado;
  final String? firma;
  final String? mes;

  PpclCloroPh({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.puntoMuestreoUuid,
    required this.fecha,
    this.cloro,
    this.ph,
    this.medidas,
    this.puntoRevisado,
    this.estado,
    this.firma,
    this.mes,
  });
}