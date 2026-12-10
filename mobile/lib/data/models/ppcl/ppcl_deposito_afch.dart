import '../syncable_entity.dart';

class PpclDepositoAfch extends SyncableEntity {
  final String puntoMuestreoUuid;
  final int? semana;
  final String fecha;
  final double? temperatura;
  final String? deposito;
  final String? medidas;
  final String? estado;
  final String? firma;
  final String? mes;

  PpclDepositoAfch({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.puntoMuestreoUuid,
    this.semana,
    required this.fecha,
    this.temperatura,
    this.deposito,
    this.medidas,
    this.estado,
    this.firma,
    this.mes,
  });
}