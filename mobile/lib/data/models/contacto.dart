import 'syncable_entity.dart';

class Contacto extends SyncableEntity {
  final String nombre;
  final String? empresa;
  final String? telefono;
  final String? email;
  final String? notas;

  Contacto({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.nombre,
    this.empresa,
    this.telefono,
    this.email,
    this.notas,
  });
}