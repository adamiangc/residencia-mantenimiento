import 'syncable_entity.dart';

class Ubicacion extends SyncableEntity {
  final String nombre;
  final String? planta;
  final String? tipo;
  final String? semaforo;

  Ubicacion({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.nombre,
    this.planta,
    this.tipo,
    this.semaforo,
  });
}