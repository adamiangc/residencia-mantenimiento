import 'syncable_entity.dart';

class Usuario extends SyncableEntity {
  final String username;
  final String passwordHash;
  final String rol;
  final bool activo;
  final bool debeCambiarPassword;

  Usuario({
    super.id,
    required super.uuid,
    required super.fechaCreacion,
    required super.fechaModificacion,
    super.isDeleted,
    super.serverSeq,
    required this.username,
    required this.passwordHash,
    required this.rol,
    this.activo = true,
    this.debeCambiarPassword = false,
  });
}