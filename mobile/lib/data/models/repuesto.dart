import 'syncable_entity.dart';

class Repuesto extends SyncableEntity {
  final String codigo;
  final String nombre;
  final int stock;
  final int minimo;

  Repuesto({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.codigo,
    required this.nombre,
    this.stock = 0,
    this.minimo = 0,
  });
}