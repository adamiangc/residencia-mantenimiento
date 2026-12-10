import '../syncable_entity.dart';

class PpclPuntoTerminal extends SyncableEntity {
  final String puntoMuestreoUuid;
  final String fecha;
  final double? tFria;
  final double? tCal;
  final double? cloro;
  final String? estado;
  final String? observaciones;
  final String? firma;
  final String? mes;

  PpclPuntoTerminal({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.puntoMuestreoUuid,
    required this.fecha,
    this.tFria,
    this.tCal,
    this.cloro,
    this.estado,
    this.observaciones,
    this.firma,
    this.mes,
  });
}