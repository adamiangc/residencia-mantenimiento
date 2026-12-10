import '../syncable_entity.dart';

class PpclTurbidez extends SyncableEntity {
  final String puntoMuestreoUuid;
  final int? semana;
  final String fecha;
  final double? turbidezFria;
  final double? turbidezCal;
  final String? medidas;
  final String? puntoRevisado;
  final String? estado;
  final String? firma;
  final String? mes;

  PpclTurbidez({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.puntoMuestreoUuid,
    this.semana,
    required this.fecha,
    this.turbidezFria,
    this.turbidezCal,
    this.medidas,
    this.puntoRevisado,
    this.estado,
    this.firma,
    this.mes,
  });
}