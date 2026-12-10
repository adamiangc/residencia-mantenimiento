import 'syncable_entity.dart';

class PuntoMuestreo extends SyncableEntity {
  final String nombre;

  PuntoMuestreo({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.nombre,
  });
}