import 'syncable_entity.dart';

class Producto extends SyncableEntity {
  final String codigo;
  final String descripcion;
  final int stock;
  final int minimo;

  Producto({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.codigo,
    required this.descripcion,
    this.stock = 0,
    this.minimo = 0,
  });
}