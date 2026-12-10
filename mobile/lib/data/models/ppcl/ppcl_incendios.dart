import '../syncable_entity.dart';

class PpclIncendios extends SyncableEntity {
  final String puntoMuestreoUuid;
  final String fecha;
  final double? temperatura;
  final double? cloro;
  final double? ph;
  final String? medidas;
  final String? estado;
  final String? firma;
  final String? mes;

  PpclIncendios({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.puntoMuestreoUuid,
    required this.fecha,
    this.temperatura,
    this.cloro,
    this.ph,
    this.medidas,
    this.estado,
    this.firma,
    this.mes,
  });
}