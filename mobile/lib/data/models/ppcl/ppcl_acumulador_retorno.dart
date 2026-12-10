import '../syncable_entity.dart';

class PpclAcumuladorRetorno extends SyncableEntity {
  final String puntoMuestreoUuid;
  final String fecha;
  final double? acumulador;
  final double? retorno;
  final String? medidas;
  final String? estado;
  final String? firma;
  final String? mes;

  PpclAcumuladorRetorno({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.puntoMuestreoUuid,
    required this.fecha,
    this.acumulador,
    this.retorno,
    this.medidas,
    this.estado,
    this.firma,
    this.mes,
  });
}