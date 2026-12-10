/// Base de toda entidad sincronizable (equivalente a SyncableEntity en C#).
abstract class SyncableEntity {
  final int? id;
  final String uuid;
  final DateTime fechaCreacion;
  final DateTime fechaModificacion;
  final String? creadoPor;
  final String? modificadoPor;
  final bool isDeleted;
  final DateTime? deletedAt;
  final int serverSeq;

  SyncableEntity({
    this.id,
    required this.uuid,
    required this.fechaCreacion,
    required this.fechaModificacion,
    this.creadoPor,
    this.modificadoPor,
    this.isDeleted = false,
    this.deletedAt,
    this.serverSeq = 0,
  });
}